import Foundation

/// Les demandes d'amis auxquelles on n'a pas répondu. Elle pose la question quand on peut la voir,
/// et la repose plus tard : une demande arrivée pendant une réunion n'est jamais perdue.
struct DemandesSansReponse: Sendable {
    struct Demande: Equatable, Sendable {
        let id: UUID
        let pseudo: String
    }
    private var attente: [(demande: Demande, des: TimeInterval)] = []

    var estVide: Bool { attente.isEmpty }

    mutating func ajouter(_ demande: Demande) {
        guard !attente.contains(where: { $0.demande.id == demande.id }) else { return }
        attente.append((demande, 0))
    }

    /// Répondue, retirée, ou « Plus tard » : elle n'en parle plus (la fiche la garde).
    mutating func retirer(_ id: UUID) { attente.removeAll { $0.demande.id == id } }

    /// Elle s'est cachée avant qu'on réponde : elle la reposera en revenant.
    mutating func reposer(_ ids: Set<UUID>) {
        for rang in attente.indices where ids.contains(attente[rang].demande.id) { attente[rang].des = 0 }
    }

    /// Les questions à poser maintenant ; chacune revient ensuite au prochain rappel.
    mutating func aPoser(a t: TimeInterval) -> [Demande] {
        var demandes: [Demande] = []
        for rang in attente.indices where attente[rang].des <= t {
            attente[rang].des = t + ReglagesVisites.rappelDemandeAmi
            demandes.append(attente[rang].demande)
        }
        return demandes
    }
}
