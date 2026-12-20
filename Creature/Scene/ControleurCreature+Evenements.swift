import Foundation

/// B → A : les événements du système (Contrat). C'est la seule porte d'entrée de B vers la créature.
extension ControleurCreature {
    func recevoir(_ evenement: EvenementSysteme) {
        let reaction = cerveau.recevoir(evenement, a: maintenant)
        switch evenement {
        case .pleinEcran(let actif):
            actif ? cacher(.pleinEcran) : reapparaitre(.pleinEcran)
        case .reunion(let actif):
            guard Reglages.seCacherEnReunion else { return }
            actif ? cacher(.reunion) : reapparaitre(.reunion)
        case .veille:
            cacher(.veille)
        case .reveil:
            reapparaitre(.veille)
        case .verrouillage:
            cacher(.verrouillage)
        case .deverrouillage:
            reapparaitre(.verrouillage)
        case .nePasDeranger(let actif):
            facteur.nePasDeranger = actif
        default:
            break
        }
        if let reaction { jouer(reaction) }
        penser(t: maintenant)
    }
}
