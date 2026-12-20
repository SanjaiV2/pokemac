// La présence suit l'utilisateur, pas le Mac : veille ou écran verrouillé = hors ligne,
// 10 minutes sans rien toucher = absent, réunion, plein écran ou interrupteur = ne pas déranger.

import Foundation

struct SuiviPresence: Equatable {
    private var enVeille = false
    private var verrouille = false
    private var inactif = false
    private var pleinEcran = false
    private var enReunion = false
    var nePasDeranger = false

    /// Devant son Mac, session ouverte.
    var sessionOuverte: Bool { !enVeille && !verrouille }

    var presence: Presence {
        if !sessionOuverte { return .horsLigne }
        if nePasDeranger || pleinEcran || enReunion { return .nePasDeranger }
        return inactif ? .absent : .enLigne
    }

    mutating func recevoir(_ evenement: EvenementSysteme) {
        switch evenement {
        case .veille: enVeille = true
        case .reveil: enVeille = false
        case .verrouillage: verrouille = true
        case .deverrouillage: verrouille = false
        case .inactivite(let secondes): inactif = secondes >= ReglagesReseau.delaiAbsent
        case .retourUtilisateur: inactif = false
        case .pleinEcran(let actif): pleinEcran = actif
        case .reunion(let actif): enReunion = actif
        case .nePasDeranger(let actif): nePasDeranger = actif
        default: break
        }
    }
}
