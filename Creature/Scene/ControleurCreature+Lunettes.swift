import AppKit
import QuartzCore

/// Le Lecteur ne tombe jamais : ses lunettes tombent à sa place, il se concentre, disparaît et
/// réapparaît là où elles arrivent pour les rattraper (le plan vient de `ChuteEvitee`).
extension ControleurCreature {
    /// Lâché, lancé ou privé de sol : vrai si ce sont ses lunettes qui tombent (il faut des lunettes
    /// dessinées et un endroit où elles se posent), faux s'il doit tomber lui-même.
    func eviterLaChute(vitesse: CGVector) -> Bool {
        guard let image = imageLunettes.flatMap(rogneeAuDessin), chuteEvitee == nil else { return false }
        let pieds = physique.position
        let depart = CGPoint(x: pieds.x, y: pieds.y + Reglages.hauteurLunettes)
        guard let plan = ChuteEvitee.prevoir(depart: depart, vitesse: vitesse, carte: monde.carte) else { return false }
        // Il reste suspendu là où il est, le temps de se concentrer.
        physique.tomber()
        physique.percher(a: pieds)
        comportement.destinationX = nil
        chuteEvitee = plan
        debutChuteEvitee = maintenant
        etapeChuteEvitee = .concentration
        let echelle = Reglages.pointsParPixelDessin * Reglages.echelleLunettes
        calqueLunettes.contents = image
        calqueLunettes.magnificationFilter = .nearest
        calqueLunettes.minificationFilter = .nearest
        calqueLunettes.bounds = CGRect(x: 0, y: 0, width: CGFloat(image.width) * echelle, height: CGFloat(image.height) * echelle)
        calqueLunettes.isHidden = false
        fenetres.calque.addSublayer(calqueLunettes)
        Son.pop.jouer()
        return true
    }

    /// À chaque image : passe d'une étape à l'autre. Faux s'il n'y a pas de chute évitée en cours.
    func suivreChuteEvitee(t: TimeInterval) -> Bool {
        guard let plan = chuteEvitee else { return false }
        let etape = plan.etape(a: t - debutChuteEvitee)
        guard etape != etapeChuteEvitee else { return true }
        etapeChuteEvitee = etape
        switch etape {
        case .concentration:
            break
        case .absent:
            let eclair = Apparence.transmission(dans: fenetres.calque, a: apparence.position, couleur: apparence.teinte, versLeHaut: false)
            eclairDepart = (eclair, physique.position)
            apparence.racine.isHidden = true
            Son.fumee.jouer()
        case .rattrape:
            physique.teleporter(sur: plan.arrivee, x: plan.xArrivee)
            placer()
            apparence.racine.isHidden = false
            Apparence.transmission(dans: fenetres.calque, a: apparence.position, couleur: apparence.teinte, versLeHaut: false)
        case .finie:
            finirChuteEvitee()
            Son.tink.jouer()
            return false
        }
        return true
    }

    /// Pendant qu'il a disparu, la zone de jeu suit les lunettes ; sinon elle le suit, lui.
    func placerPendantChuteEvitee(t: TimeInterval) {
        guard let plan = chuteEvitee else { return }
        let temps = t - debutChuteEvitee
        let lunettes = plan.lunettes(a: temps)
        if etapeChuteEvitee == .absent, let lunettes {
            _ = fenetres.placer(pieds: lunettes)
            apparence.position = fenetres.localement(physique.position) ?? apparence.position
            if let eclair = eclairDepart {
                let zone = fenetres.fenetre.frame.origin
                eclair.calque.position = CGPoint(x: eclair.pieds.x - zone.x, y: eclair.pieds.y - zone.y)
            }
        } else {
            placer()
        }
        guard let lunettes, let local = fenetres.localement(lunettes) else {
            calqueLunettes.isHidden = true
            return
        }
        calqueLunettes.isHidden = false
        calqueLunettes.position = CGPoint(x: local.x, y: local.y + calqueLunettes.bounds.height / 2)
        // Posées au sol, elles ne tournent plus.
        let auSol = lunettes == plan.chemin.last
        let angle = auSol ? 0 : -temps * 2 * .pi * Reglages.toursLunettesParSeconde
        calqueLunettes.transform = CATransform3DMakeRotation(angle, 0, 0, 1)
    }

    /// La pose imposée pendant la chute évitée (nil = la pose habituelle).
    var poseChuteEvitee: Pose? {
        guard chuteEvitee != nil else { return nil }
        switch etapeChuteEvitee {
        case .concentration: return .teleporte
        case .rattrape: return .rattrape
        case .absent, .finie: return nil
        }
    }

    /// Fin (ou abandon, si on l'attrape entre-temps) : il redevient visible, les lunettes sur le nez.
    func finirChuteEvitee() {
        guard chuteEvitee != nil else { return }
        chuteEvitee = nil
        etapeChuteEvitee = .finie
        eclairDepart = nil
        calqueLunettes.removeFromSuperlayer()
        apparence.racine.isHidden = false
    }

    /// L'image réduite à son dessin (sans le vide de la grille autour), pour tourner autour de son centre.
    private func rogneeAuDessin(_ image: CGImage) -> CGImage? {
        let largeur = image.width
        let hauteur = image.height
        var octets = [UInt8](repeating: 0, count: largeur * hauteur * 4)
        guard let contexte = CGContext(data: &octets, width: largeur, height: hauteur, bitsPerComponent: 8,
                                       bytesPerRow: largeur * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        contexte.draw(image, in: CGRect(x: 0, y: 0, width: largeur, height: hauteur))
        var (xMin, xMax, yMin, yMax) = (largeur, -1, hauteur, -1)
        for y in 0..<hauteur {
            for x in 0..<largeur where octets[(y * largeur + x) * 4 + 3] > 0 {
                xMin = min(xMin, x); xMax = max(xMax, x); yMin = min(yMin, y); yMax = max(yMax, y)
            }
        }
        guard xMax >= xMin else { return nil }
        return image.cropping(to: CGRect(x: xMin, y: yMin, width: xMax - xMin + 1, height: yMax - yMin + 1))
    }
}
