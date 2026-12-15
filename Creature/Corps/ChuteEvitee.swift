import CoreGraphics
import Foundation

/// Certaines espèces ne tombent jamais : quand on les lâche, qu'on les lance ou que leur sol disparaît,
/// c'est un objet qui tombe à leur place (lunettes du Lecteur, manette de la gameuse), et elles vont
/// le récupérer là où il arrive. Swift pur : le chemin de l'objet vient d'une copie de la physique.
struct ChuteEvitee: Sendable {
    /// Comment elle va chercher l'objet.
    enum Style: Sendable {
        /// Deux doigts sur le front, elle disparaît et réapparaît pour le rattraper au vol.
        case teleportation
        /// Elle se désintègre en pixels, un compte à rebours « CONTINUE? » passe, elle réapparaît
        /// en clignotant à côté de l'objet posé et le ramasse.
        case respawn
    }

    enum Etape: Equatable, Sendable {
        case concentration, absent, rattrape, finie
    }

    let style: Style
    /// Le bas de l'objet (coordonnées globales), un point tous les `pas`, du départ à l'arrivée au sol.
    let chemin: [CGPoint]
    let pas: TimeInterval
    /// Là où elle réapparaît : la plateforme où l'objet se pose.
    let arrivee: Plateforme
    let xArrivee: CGFloat
    /// Moments depuis le début de la chute.
    let disparition: TimeInterval
    /// Début du compte à rebours (respawn ; sinon égal à `reapparition`).
    let debutCompte: TimeInterval
    let reapparition: TimeInterval
    let rattrapage: TimeInterval
    let fin: TimeInterval

    /// nil si l'objet ne se pose nulle part assez vite : elle tombe alors normalement.
    static func prevoir(style: Style, depart: CGPoint, vitesse: CGVector, carte: CarteMonde) -> ChuteEvitee? {
        let pas = 1.0 / 60
        var objet = MoteurPhysique(position: depart)
        objet.lancer(vitesse: vitesse)
        var chemin = [depart]
        while !objet.estAuSol {
            guard Double(chemin.count) * pas < Reglages.dureeMaxChuteLunettes else { return nil }
            _ = objet.avancer(dt: pas, carte: carte)
            chemin.append(objet.position)
        }
        guard let arrivee = objet.support else { return nil }
        let atterrissage = Double(chemin.count - 1) * pas

        switch style {
        case .teleportation:
            // Il les attrape quand elles passent à hauteur de sa main, ou au sol si elles y sont déjà.
            let aHauteurDeMain = Double(chemin.firstIndex { $0.y <= arrivee.y + Reglages.hauteurMainRattrape } ?? chemin.count - 1) * pas
            let disparition = Reglages.dureeConcentration
            let reapparition = max(disparition + Reglages.ecartTeleportation, aHauteurDeMain - Reglages.avanceRattrapage)
            let rattrapage = max(reapparition, aHauteurDeMain)
            return ChuteEvitee(style: style, chemin: chemin, pas: pas, arrivee: arrivee, xArrivee: objet.position.x,
                               disparition: disparition, debutCompte: reapparition, reapparition: reapparition,
                               rattrapage: rattrapage, fin: rattrapage + Reglages.dureeRattrape)
        case .respawn:
            let debutCompte = max(atterrissage, Reglages.dureeDesintegration)
            let reapparition = debutCompte + Reglages.dureeCompteARebours
            return ChuteEvitee(style: style, chemin: chemin, pas: pas, arrivee: arrivee, xArrivee: objet.position.x,
                               disparition: 0, debutCompte: debutCompte, reapparition: reapparition,
                               rattrapage: reapparition, fin: reapparition + Reglages.dureeRespawn)
        }
    }

    func etape(a temps: TimeInterval) -> Etape {
        if temps >= fin { return .finie }
        if temps >= reapparition { return .rattrape }
        if temps >= disparition { return .absent }
        return .concentration
    }

    /// Où est l'objet ; nil une fois dans ses mains.
    func objet(a temps: TimeInterval) -> CGPoint? {
        guard temps < rattrapage else { return nil }
        return chemin[min(max(Int(temps / pas), 0), chemin.count - 1)]
    }

    /// Le chiffre du compte à rebours (3, 2, 1) ; nil en dehors.
    func compte(a temps: TimeInterval) -> Int? {
        guard temps >= debutCompte, temps < reapparition else { return nil }
        let fraction = (temps - debutCompte) / Reglages.dureeCompteARebours
        return 3 - min(Int(fraction * 3), 2)
    }
}
