import Foundation
import Testing

/// Deux apps et un vrai serveur (Serveur/local/demarrer.sh). Sauté si le serveur local n'est pas lancé :
///     POKEMAC_SERVEUR=http://127.0.0.1:54321 swift test --filter DeuxComptes
@Suite("Deux comptes, de bout en bout", .serialized,
       .enabled(if: ProcessInfo.processInfo.environment["POKEMAC_SERVEUR"] != nil))
struct DeuxComptesTests {
    /// Le serveur local accepte n'importe quelle clé ; pour viser le vrai : POKEMAC_CLE (la clé publique de Serveur.json).
    nonisolated static let cle = ProcessInfo.processInfo.environment["POKEMAC_CLE"] ?? "local"

    final class App {
        let service: ServiceSocial
        let client: ClientSupabase
        var recus: [EvenementSocial] = []
        var demandesRecap = 0

        init(_ creature: String) {
            let url = URL(string: ProcessInfo.processInfo.environment["POKEMAC_SERVEUR"]!)!
            client = ClientSupabase(url: url, cle: DeuxComptesTests.cle, stockage: StockageSession(fichier: nil))
            service = ServiceSocial(client: client, conservation: Conservation(fichier: { _ in nil }))
            service.versCreature = { [weak self] in self?.recus.append($0) }
            service.recevoir(LogiqueReseauTests.profil(creature))
        }

        /// Attend un événement (les signaux de vie tournent tout seuls).
        func attendre(_ quoi: String, _ secondes: Double = 8, _ condition: (EvenementSocial) -> Bool) async throws {
            let fin = Date().addingTimeInterval(secondes)
            while Date() < fin {
                if recus.contains(where: condition) { return }
                await service.battre()
                try await Task.sleep(for: .milliseconds(100))
            }
            Issue.record("\(quoi) n'est jamais arrivé ; reçus : \(recus)")
        }

        /// Attend que la liste d'amis soit à jour : si un battement est déjà parti, `battre()` rend la main avant le suivant.
        func attendreAmis(_ nombre: Int) async throws {
            let fin = Date().addingTimeInterval(8)
            while service.amis.count != nombre, Date() < fin {
                await service.battre()
                try await Task.sleep(for: .milliseconds(100))
            }
            #expect(service.amis.count == nombre)
        }
    }

    @Test func toutLeParcours() async throws {
        let (a, b) = (App("Bit"), App("Braise"))
        #expect(!a.service.aUnCompte)
        try await a.service.creerCompte(pseudo: "Hariz")
        try await b.service.creerCompte(pseudo: "Sanjai")
        let codeB = try #require(b.service.compte?.code)

        // Amis
        await #expect(throws: ErreurReseau.refus("code_inconnu")) { _ = try await a.service.demanderAmi(code: "ZZZ-ZZ9") }
        #expect(try await a.service.demanderAmi(code: codeB) == false)
        try await b.attendre("la demande") { if case .demandeAmi(_, "Hariz") = $0 { true } else { false } }
        let demande = try #require(b.service.demandes.first)
        try await b.service.repondreDemande(demande.id, accepter: true)
        try await a.attendre("le nouvel ami") { if case .nouvelAmi(let ami) = $0 { ami.pseudo == "Sanjai" } else { false } }
        await b.service.battre()
        let idB = try #require(a.service.amis.first?.id), idA = try #require(b.service.amis.first?.id)
        #expect(a.service.amis.first?.creature.nom == "Braise")
        #expect(a.service.conservation.compteurs.aEuUnAmi)

        // Un mot en direct : envoyé, livré, lu, réaction
        let mot = Brouillon(id: UUID(), destinataire: idB, texte: "Coucou 👋 « ça marche »", papier: .bouteille, emoji: "🎉")
        a.service.recevoir(.envoyer(mot))
        try await a.attendre("en route") { $0 == .envoi(id: mot.id, .enRoute) }
        try await b.attendre("le mot") { if case .message(let m) = $0 { m.id == mot.id && m.texte == mot.texte && m.papier == .bouteille && m.emoji == "🎉" } else { false } }
        try await a.attendre("livré") { if case .envoi(mot.id, .livre, let chez) = $0 { chez?.id == idB } else { false } }
        b.service.recevoir(.lu(message: mot.id))
        try await a.attendre("lu") { if case .envoi(mot.id, .lu, let chez) = $0 { chez?.id == idB } else { false } }
        b.service.recevoir(.reagir(.coeur, a: idA, message: mot.id))
        try await a.attendre("la réaction") { if case .reaction(.coeur, let ami) = $0 { ami.id == idB } else { false } }
        #expect(b.recus.filter { if case .message = $0 { true } else { false } }.count == 1)

        // Écran verrouillé : il part tout de suite, le mot attend dans la boîte
        b.service.recevoir(.verrouillage)
        try await Task.sleep(for: .milliseconds(600))
        await a.service.battre()
        #expect(a.service.amis.first?.presence == .horsLigne)
        let deux = Brouillon(id: UUID(), destinataire: idB, texte: "Pour plus tard", papier: .lettre, emoji: nil)
        a.service.recevoir(.envoyer(deux))
        try await a.attendre("déposé") { $0 == .envoi(id: deux.id, .deposeDansSaBoite) }
        #expect(!b.recus.contains { if case .boiteAuxLettres = $0 { true } else { false } })
        b.service.recevoir(.deverrouillage)
        try await b.attendre("la boîte") { if case .boiteAuxLettres(let m) = $0 { m.map(\.id) == [deux.id] } else { false } }

        // Toc-toc, statut, stade
        await a.service.battre()
        try await a.service.tocToc(idB)
        #expect(a.recus.contains { if case .tocTocParti(let ami) = $0 { ami.id == idB } else { false } })
        try await b.attendre("toc-toc") { if case .tocToc = $0 { true } else { false } }
        await #expect(throws: ErreurReseau.refus("trop_vite")) { try await a.service.tocToc(idB) }
        try await a.service.changer { $0.statut = "en exam" }
        a.service.recevoir(LogiqueReseauTests.profil("Bit", stade: .adulte))
        try await b.attendre("le stade", 10) { if case .amiGrandit(let ami) = $0 { ami.creature.stade == .adulte } else { false } }
        #expect(b.service.amis.first?.statut == "en exam")

        // Lien d'invitation
        let c = App("Zest")
        try await c.service.creerCompte(pseudo: "Léa")
        let jeton = try #require(ServiceSocial.jeton(depuis: try await a.service.lienInvitation()))
        #expect(try await c.service.accepterInvitation(jeton) == "Hariz")

        // Nouveau Mac
        let code = try await a.service.codeDeSecours()
        let neuf = App("Vide")
        await #expect(throws: ErreurReseau.refus("code_inconnu")) { _ = try await neuf.service.recuperer(code: "AAAAA-AAAAA-AAAAA-AAAAA") }
        #expect(!neuf.client.aUneSession)
        let retrouve = try await neuf.service.recuperer(code: code)
        #expect((retrouve.nom, retrouve.stade, retrouve.joursActifs) == ("Bit", .adulte, 12))
        try await neuf.attendreAmis(2)
        await a.service.battre()
        #expect(!a.service.aUnCompte && a.service.aDemenage)

        // Suppression
        try await neuf.service.supprimerCompte()
        #expect(!neuf.service.aUnCompte)
        try await b.attendreAmis(0)
        // Rien ne reste sur le serveur après l'essai.
        try await b.service.supprimerCompte()
        try await c.service.supprimerCompte()
    }

    @Test func sessionRenouveleeUneSeuleFois() async throws {
        let url = URL(string: ProcessInfo.processInfo.environment["POKEMAC_SERVEUR"]!)!
        let stockage = StockageSession(fichier: nil)
        let premier = ClientSupabase(url: url, cle: DeuxComptesTests.cle, stockage: stockage)
        try await premier.ouvrirCompte()
        var perimee = try #require(stockage.charger())
        perimee.expireLe = .distantPast
        stockage.enregistrer(perimee)
        let client = ClientSupabase(url: url, cle: DeuxComptesTests.cle, stockage: stockage)
        // Deux demandes en même temps avec un jeton périmé : les deux passent.
        async let un: () = client.executer("supprimer_compte")
        async let deux: () = client.executer("supprimer_compte")
        _ = try await (un, deux)
        #expect(stockage.charger()?.renouvellement != perimee.renouvellement)
    }
}
