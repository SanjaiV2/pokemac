import CoreGraphics
import Foundation

/// Le chemin d'une créature invitée sur le sol de l'écran : elle entre par un bord, s'arrête près de
/// la souris, et repart par le même bord.
struct Trajet: Equatable, Sendable {
    let depart: CGFloat
    let arret: CGFloat
    let vitesse: CGFloat

    /// `ecran` : les x visibles ; `demiLargeur` : de quoi être tout à fait hors de l'écran au départ ;
    /// `hote` : la créature de la maison, à qui elle laisse de la place.
    init(ecran: ClosedRange<CGFloat>, souris: CGFloat, hote: CGFloat? = nil, demiLargeur: CGFloat = 50,
         ecart: CGFloat = ReglagesVisites.distanceSouris) {
        let parLaGauche = souris - ecran.lowerBound <= ecran.upperBound - souris
        depart = parLaGauche ? ecran.lowerBound - demiLargeur : ecran.upperBound + demiLargeur
        let marge = demiLargeur * 2   // la place de son étiquette
        let bornes = (ecran.lowerBound + marge)...max(ecran.lowerBound + marge, ecran.upperBound - marge)
        let voulu = min(max(souris, ecran.lowerBound), ecran.upperBound) + (parLaGauche ? -ecart : ecart)
        // Souris trop près du bord : elle la dépasse et s'arrête de l'autre côté.
        let place = bornes.contains(voulu) ? voulu : souris + (parLaGauche ? ecart : -ecart)
        var x = min(max(place, bornes.lowerBound), bornes.upperBound)
        if let hote, abs(x - hote) < ReglagesVisites.distanceHote {
            // Du côté d'où elle arrive si ça tient, sinon de l'autre.
            let devant = hote + (parLaGauche ? -1 : 1) * ReglagesVisites.distanceHote
            x = bornes.contains(devant) ? devant : hote + (parLaGauche ? 1 : -1) * ReglagesVisites.distanceHote
        }
        arret = min(max(x, bornes.lowerBound), bornes.upperBound)
        vitesse = max(ReglagesVisites.vitesseInvitee, abs(arret - depart) / ReglagesVisites.dureeEntreeMax)
    }

    /// Le coucou : elle passe juste la moitié du corps au bord de l'écran.
    init(coucouAuBord ecran: ClosedRange<CGFloat>, souris: CGFloat, demiLargeur: CGFloat = 50) {
        let parLaGauche = souris - ecran.lowerBound <= ecran.upperBound - souris
        depart = parLaGauche ? ecran.lowerBound - demiLargeur : ecran.upperBound + demiLargeur
        arret = parLaGauche ? ecran.lowerBound + 8 : ecran.upperBound - 8
        vitesse = ReglagesVisites.vitesseInvitee
    }

    var duree: TimeInterval { abs(arret - depart) / vitesse }
    var versLaDroite: Bool { arret > depart }

    func entree(a t: TimeInterval) -> CGFloat { Self.entre(depart, arret, t / duree) }
    func sortie(a t: TimeInterval) -> CGFloat { Self.entre(arret, depart, t / duree) }

    private static func entre(_ a: CGFloat, _ b: CGFloat, _ part: Double) -> CGFloat { a + (b - a) * min(max(part, 0), 1) }
}
