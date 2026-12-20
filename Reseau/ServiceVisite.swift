// Les visites en direct (V3) : demander, répondre, et pendant la visite donner la position de sa créature
// et lire celle de l'ami, 2 à 3 fois par seconde. Rien ne part en dehors d'une visite : hors visite,
// le serveur n'entend parler de nous qu'au signal de vie habituel.

import Foundation

final class ServiceVisite {
    var versCreature: ((EvenementSocial) -> Void)?

    private let client: ClientSupabase
    private var suivi = SuiviVisite()
    private var monEtat: EtatVisite?
    private var etatEnvoye: EtatVisite?
    private var boucle: Task<Void, Never>?
    private var echecs = 0
    private var nettoye = false

    init(client: ClientSupabase) { self.client = client }

    var enVisite: Bool { suivi.active }

    /// Au premier signal de vie après le lancement : une visite oubliée (l'app s'est fermée) est terminée.
    func nettoyerAuLancement() async {
        guard !nettoye else { return }
        nettoye = true
        guard let restante = try? await client.appeler("ma_visite") as VueVisiteEchange?, !restante.finie else { return }
        try? await client.executer("terminer_visite", ["visite": restante.id.uuidString])
    }

    /// « Aller voir » : le serveur prévient l'ami. La réponse (acceptée, refusée, restée sans réponse) arrive par `versCreature`.
    func allerVoir(_ ami: Ami) async throws {
        guard !suivi.active else { throw ErreurReseau.refus("deja_en_visite") }
        let id: UUID = try await client.appeler("demander_visite", ["ami": ami.id.uuidString])
        guard !suivi.active else { return }
        suivi.suivre(Visite(id: id, ami: ami, role: .visiteur))
        lancer()
    }

    func repondre(_ id: UUID, accepter: Bool) async throws {
        let vue: VueVisiteEchange = try await client.appeler("repondre_visite", ["visite": id.uuidString, "accepter": accepter])
        traiter(vue)
    }

    /// « Rentrer » : la visite finit pour les deux.
    func rentrer() async {
        guard let id = suivi.identifiant else { return }
        envoyer(suivi.terminer(.rentre))
        arreter()
        try? await client.executer("terminer_visite", ["visite": id.uuidString])
    }

    /// La position de ma créature : elle part au prochain tour, seulement si elle a changé.
    func etat(_ etat: EtatVisite) { monEtat = etat }

    /// L'app se ferme : la visite aussi.
    func quitter() async {
        guard suivi.active else { return }
        await rentrer()
    }

    // MARK: - Le va-et-vient

    private func lancer() {
        guard boucle == nil else { return }
        echecs = 0
        etatEnvoye = nil
        boucle = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.suivi.active else { return }
                await self.tour()
                try? await Task.sleep(for: .seconds(ReglagesReseau.intervalleVisite))
            }
        }
    }

    private func arreter() {
        boucle?.cancel()
        boucle = nil
        monEtat = nil
        etatEnvoye = nil
    }

    private func tour() async {
        guard let id = suivi.identifiant else { return }
        var parametres: [String: Any] = ["visite": id.uuidString]
        let aEnvoyer = suivi.enCours ? monEtat : nil
        if let e = aEnvoyer, e != etatEnvoye { parametres["etat"] = ["x": e.x, "sens": e.sens, "anim": e.anim] as [String: Any] }
        do {
            let vue: VueVisiteEchange = try await client.appeler("etat_visite", parametres)
            echecs = 0
            if aEnvoyer != nil { etatEnvoye = aEnvoyer }
            guard suivi.identifiant == id else { return }   // elle a fini pendant l'appel
            traiter(vue)
        } catch ErreurReseau.refus {
            finir(.horsLigne)   // « visite_inconnue » : le serveur ne la connaît plus
        } catch {
            echecs += 1
            if echecs >= ReglagesReseau.echecsVisiteMax { finir(.horsLigne) }
        }
    }

    private func traiter(_ vue: VueVisiteEchange) {
        envoyer(suivi.lire(vue))
        if suivi.active { lancer() } else { arreter() }
    }

    private func finir(_ fin: FinVisite) {
        envoyer(suivi.terminer(fin))
        arreter()
    }

    private func envoyer(_ evenements: [EvenementSocial]) {
        evenements.forEach { versCreature?($0) }
    }
}
