import CoreGraphics
import Foundation

/// Le Lecteur ne tombe jamais : quand on le lâche, qu'on le lance ou que son sol disparaît, ses
/// lunettes tombent à sa place. Il se concentre (deux doigts sur le front), disparaît, réapparaît là
/// où elles arrivent et les rattrape. Swift pur : le chemin des lunettes vient d'une copie de la physique.
struct ChuteEvitee: Sendable {
    enum Etape: Equatable, Sendable {
        case concentration, absent, rattrape, finie
    }

    /// Le bas des lunettes (coordonnées globales), un point tous les `pas`, du départ à l'arrivée au sol.
    let chemin: [CGPoint]
    let pas: TimeInterval
    /// Là où il réapparaît : la plateforme où les lunettes se posent.
    let arrivee: Plateforme
    let xArrivee: CGFloat
    /// Moments depuis le début de la chute.
    let disparition: TimeInterval
    let reapparition: TimeInterval
    let rattrapage: TimeInterval
    let fin: TimeInterval

    /// nil si les lunettes ne se posent nulle part assez vite : il tombe alors normalement.
    static func prevoir(depart: CGPoint, vitesse: CGVector, carte: CarteMonde) -> ChuteEvitee? {
        let pas = 1.0 / 60
        var lunettes = MoteurPhysique(position: depart)
        lunettes.lancer(vitesse: vitesse)
        var chemin = [depart]
        while !lunettes.estAuSol {
            guard Double(chemin.count) * pas < Reglages.dureeMaxChuteLunettes else { return nil }
            _ = lunettes.avancer(dt: pas, carte: carte)
            chemin.append(lunettes.position)
        }
        guard let arrivee = lunettes.support else { return nil }

        // Il les attrape quand elles passent à hauteur de sa main, ou au sol si elles y sont déjà.
        let aHauteurDeMain = chemin.firstIndex { $0.y <= arrivee.y + Reglages.hauteurMainRattrape } ?? chemin.count - 1
        let disparition = Reglages.dureeConcentration
        let reapparition = max(disparition + Reglages.ecartTeleportation,
                               Double(aHauteurDeMain) * pas - Reglages.avanceRattrapage)
        let rattrapage = max(reapparition, Double(aHauteurDeMain) * pas)
        return ChuteEvitee(chemin: chemin, pas: pas, arrivee: arrivee, xArrivee: lunettes.position.x,
                           disparition: disparition, reapparition: reapparition,
                           rattrapage: rattrapage, fin: rattrapage + Reglages.dureeRattrape)
    }

    func etape(a temps: TimeInterval) -> Etape {
        if temps >= fin { return .finie }
        if temps >= reapparition { return .rattrape }
        if temps >= disparition { return .absent }
        return .concentration
    }

    /// Où sont les lunettes ; nil une fois dans sa main.
    func lunettes(a temps: TimeInterval) -> CGPoint? {
        guard temps < rattrapage else { return nil }
        return chemin[min(max(Int(temps / pas), 0), chemin.count - 1)]
    }
}
