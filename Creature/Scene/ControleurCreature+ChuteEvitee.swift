import AppKit
import QuartzCore

/// Le Lecteur et la gameuse ne tombent jamais : leur objet (lunettes, manette) tombe à leur place et ils
/// vont le chercher là où il arrive (le plan vient de `ChuteEvitee`). Et le phénix sème des plumes en tombant.
extension ControleurCreature {
    /// Lâchée, lancée ou privée de sol : vrai si c'est son objet qui tombe (il faut un objet dessiné
    /// et un endroit où il se pose), faux si elle doit tomber elle-même.
    func eviterLaChute(vitesse: CGVector) -> Bool {
        guard let objet = objetQuiTombe, chuteEvitee == nil else { return false }
        let pieds = physique.position
        let depart = CGPoint(x: pieds.x, y: pieds.y + objet.hauteur)
        guard let plan = ChuteEvitee.prevoir(style: objet.style, depart: depart, vitesse: vitesse, carte: monde.carte)
        else { return false }
        // Elle reste là où elle est, le temps de se concentrer (ou de se désintégrer).
        physique.tomber()
        physique.percher(a: pieds)
        comportement.destinationX = nil
        chuteEvitee = plan
        debutChuteEvitee = maintenant
        etapeChuteEvitee = .concentration
        let echelle = Reglages.pointsParPixelDessin * Reglages.echelleObjetQuiTombe
        calqueObjet.contents = objet.image
        calqueObjet.magnificationFilter = .nearest
        calqueObjet.minificationFilter = .nearest
        calqueObjet.bounds = CGRect(x: 0, y: 0, width: CGFloat(objet.image.width) * echelle,
                                    height: CGFloat(objet.image.height) * echelle)
        calqueObjet.isHidden = false
        fenetres.calque.addSublayer(calqueObjet)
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
            let effet = switch plan.style {
            case .teleportation:
                Apparence.transmission(dans: fenetres.calque, a: apparence.position, couleur: apparence.teinte, versLeHaut: false)
            case .respawn:
                apparence.desintegrer(dans: fenetres.calque, a: apparence.position)
            }
            fixer(effet, a: physique.position)
            apparence.racine.isHidden = true
            Son.fumee.jouer()
        case .rattrape:
            physique.teleporter(sur: plan.arrivee, x: plan.xArrivee)
            placer()
            apparence.racine.isHidden = false
            calqueCompte.removeFromSuperlayer()
            switch plan.style {
            case .teleportation:
                Apparence.transmission(dans: fenetres.calque, a: apparence.position, couleur: apparence.teinte, versLeHaut: false)
            case .respawn:
                apparence.clignoterRespawn()
                Son.joie.jouer()
            }
        case .finie:
            finirChuteEvitee()
            Son.tink.jouer()
            return false
        }
        return true
    }

    /// Pendant qu'elle a disparu, la zone de jeu suit l'objet ; sinon elle la suit, elle.
    func placerPendantChuteEvitee(t: TimeInterval) {
        guard let plan = chuteEvitee else { return }
        let temps = t - debutChuteEvitee
        let objet = plan.objet(a: temps)
        if etapeChuteEvitee == .absent, let objet {
            _ = fenetres.placer(pieds: objet)
            apparence.position = fenetres.localement(physique.position) ?? apparence.position
            replacerEffetsFixes()
        } else {
            placer()
        }
        montrerCompte(plan.compte(a: temps), au: CGPoint(x: plan.xArrivee, y: plan.arrivee.y))
        guard let objet, let local = fenetres.localement(objet) else {
            calqueObjet.isHidden = true
            return
        }
        calqueObjet.isHidden = false
        calqueObjet.position = CGPoint(x: local.x, y: local.y + calqueObjet.bounds.height / 2)
        // Posé au sol, il ne tourne plus.
        let auSol = objet == plan.chemin.last
        let angle = auSol ? 0 : -temps * 2 * .pi * Reglages.toursLunettesParSeconde
        calqueObjet.transform = CATransform3DMakeRotation(angle, 0, 0, 1)
    }

    /// La pose imposée pendant la chute évitée (nil = la pose habituelle).
    var poseChuteEvitee: Pose? {
        guard let plan = chuteEvitee else { return nil }
        switch (etapeChuteEvitee, plan.style) {
        case (.concentration, _): return .teleporte
        case (.rattrape, .teleportation): return .rattrape
        case (.rattrape, .respawn): return .ramasse
        case (.absent, _), (.finie, _): return nil
        }
    }

    /// Fin (ou abandon, si on l'attrape entre-temps) : elle redevient visible, son objet avec elle.
    func finirChuteEvitee() {
        guard chuteEvitee != nil else { return }
        chuteEvitee = nil
        etapeChuteEvitee = .finie
        calqueObjet.removeFromSuperlayer()
        calqueCompte.removeFromSuperlayer()
        apparence.racine.isHidden = false
    }

    /// Le phénix qui tombe laisse des plumes derrière lui.
    func semerPlumes(t: TimeInterval) {
        let tenu = physique.mode == .tenue
        guard let plume = imagePlume, physique.mode == .enLAir || tenu,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        else { return }
        // Tenu dans la main : des braises montent et une plume se détache de temps en temps.
        if tenu { semerSymboles(["✦", "✧", "·", "•"], intervalle: Reglages.intervalleBraises, hauteur: 0.7, taille: 8) }
        guard t >= prochainePlume else { return }
        prochainePlume = t + (tenu ? Reglages.intervallePlumesTenu : Reglages.intervallePlumes)
        let ici = CGPoint(x: physique.position.x + CGFloat.random(in: -8...8),
                          y: physique.position.y + Reglages.tailleCreature * CGFloat.random(in: 0.3...0.7))
        guard let local = fenetres.localement(ici) else { return }
        let effet = Apparence.plume(dans: fenetres.calque, a: local, image: plume, sens: Bool.random() ? 1 : -1)
        fixer(effet, a: ici)
    }

    /// Respawn : « CONTINUE? 3 », « 2 », « 1 » au-dessus de l'endroit où elle va réapparaître.
    private func montrerCompte(_ chiffre: Int?, au point: CGPoint) {
        guard let chiffre, let local = fenetres.localement(point) else {
            calqueCompte.removeFromSuperlayer()
            return
        }
        let texte = "CONTINUE? \(chiffre)"
        if calqueCompte.superlayer == nil {
            calqueCompte.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .heavy)
            calqueCompte.fontSize = 12
            calqueCompte.alignmentMode = .center
            calqueCompte.foregroundColor = NSColor.white.cgColor
            calqueCompte.backgroundColor = NSColor(red: 0.157, green: 0.165, blue: 0.314, alpha: 0.97).cgColor
            calqueCompte.borderColor = apparence.teinte.cgColor
            calqueCompte.borderWidth = 1.5
            calqueCompte.cornerRadius = 10
            calqueCompte.contentsScale = fenetres.fenetre.backingScaleFactor
            calqueCompte.bounds = CGRect(x: 0, y: 0, width: 104, height: 20)
            calqueCompte.actions = ["contents": NSNull(), "position": NSNull(), "string": NSNull()]
            fenetres.calque.addSublayer(calqueCompte)
        }
        if calqueCompte.string as? String != texte { calqueCompte.string = texte }
        calqueCompte.position = CGPoint(x: local.x, y: local.y + Reglages.tailleCreature * 0.9)
    }
}
