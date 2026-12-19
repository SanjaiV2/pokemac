import Foundation

/// Elle est partie porter un mot : quand revient-elle, et avec quelle nouvelle ?
/// Elle reste dehors quelques secondes au moins, et n'attend pas une réponse du serveur sans fin.
struct SuiviLivraison: Equatable, Sendable {
    let brouillon: Brouillon
    let pseudo: String
    let partieA: TimeInterval
    private(set) var etat: SuiviEnvoi?

    init(brouillon: Brouillon, pseudo: String, partieA: TimeInterval) {
        (self.brouillon, self.pseudo, self.partieA) = (brouillon, pseudo, partieA)
    }

    mutating func recevoir(_ nouvel: SuiviEnvoi) { etat = nouvel }

    func doitRevenir(a t: TimeInterval) -> Bool {
        let absence = t - partieA
        if absence >= ReglagesVisites.absenceLivraisonMax { return true }
        guard absence >= ReglagesVisites.absenceLivraisonMin else { return false }
        return switch etat {
        case nil, .enRoute: false   // l'ami est là : « livré » arrive dans quelques secondes
        case .deposeDansSaBoite, .attendLeReseau, .livre, .lu, .echec: true
        }
    }

    /// Ce qu'elle raconte en rentrant.
    var nouvelle: String {
        switch etat {
        case .livre, .lu: "Donné à \(pseudo) !"
        case .deposeDansSaBoite, .enRoute: "Déposé dans la boîte de \(pseudo)"
        case .attendLeReseau: "Pas de réseau. Je garde ton mot et je repars dès qu'il revient"
        case .echec(let raison): raison
        case nil: "Le réseau est lent : ton mot est peut-être en route"
        }
    }

    var ratee: Bool { if case .echec = etat { true } else { false } }
}
