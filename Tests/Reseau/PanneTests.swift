import Foundation
import Testing

/// Le réseau coupé, un Wi-Fi d'école qui s'interpose, un serveur débordé : rien ne doit se perdre.
@Suite("Réseau : pannes", .serialized)
struct PanneTests {
    /// Un faux serveur : la réponse dépend du chemin demandé. nil = pas de réseau.
    nonisolated final class FauxServeur: URLProtocol, @unchecked Sendable {
        struct Reponse { var statut = 200; var type = "application/json"; var corps = "" }
        nonisolated(unsafe) static var repondre: (_ chemin: String) -> Reponse? = { _ in nil }
        nonisolated(unsafe) static var demandes: [String] = []

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
        override func stopLoading() {}
        override func startLoading() {
            let chemin = request.url!.path()
            Self.demandes.append(chemin)
            guard let r = Self.repondre(chemin) else {
                client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
                return
            }
            let entetes = ["Content-Type": r.type]
            client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: r.statut, httpVersion: nil, headerFields: entetes)!,
                                cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(r.corps.utf8))
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    typealias Reponse = FauxServeur.Reponse
    let stockage = StockageSession(fichier: nil)

    func client(expire: Date = .distantFuture) -> ClientSupabase {
        stockage.enregistrer(SessionReseau(jeton: "j", renouvellement: "r", expireLe: expire))
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FauxServeur.self]
        return ClientSupabase(url: URL(string: "https://faux.test")!, cle: "cle", stockage: stockage, configuration: configuration)
    }

    /// Une conservation sur le disque, dans un dossier jetable : pour la relire comme après un redémarrage.
    func dossier() -> @MainActor @Sendable (String) -> URL? {
        let d = FileManager.default.temporaryDirectory.appending(path: "pokemac-\(UUID())")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return { d.appending(path: $0) }
    }

    static func battement(_ ami: UUID, messages: String = "[]") -> Reponse {
        let creature = #"{"nom":"Braise","espece":"gamer","teinte":"bleu","brillante":false,"stade":"jeune","objets":[]}"#
        return Reponse(corps: #"{"moi":{"id":"\#(UUID())","code":"PEP-4K7","pseudo":"Hariz","statut":"en cours","fantome":false,"secours":false},"#
            + #""amis":[{"id":"\#(ami)","pseudo":"Sanjai","creature":\#(creature),"presence":"enLigne","vu_le":5}],"demandes":[],"messages":\#(messages),"signaux":[]}"#)
    }

    @Test(arguments: [
        (200, "text/html", "<html>Connectez-vous au Wi-Fi</html>"), (401, "text/html", "Portail"), (403, "text/html", "Bloqué"),
        (429, "application/json", #"{"error_code":"over_request_rate_limit","msg":"…"}"#), (503, "application/json", "{}"),
        (401, "application/json", #"{"message":"Invalid API key"}"#),
    ])
    func aucuneAutreReponseNeFermeLaSession(statut: Int, type: String, corps: String) async {
        FauxServeur.repondre = { _ in Reponse(statut: statut, type: type, corps: corps) }
        // Jeton périmé : il faut d'abord le renouveler, et c'est là que le compte pouvait se perdre.
        for expire in [Date.distantPast, .distantFuture] {
            let client = client(expire: expire)
            await #expect(throws: ErreurReseau.inattendue) { try await client.executer("battement") }
            #expect(client.aUneSession && stockage.charger() != nil)
        }
    }

    @Test func unCompteVraimentFermeOublieLaSession() async {
        FauxServeur.repondre = { _ in Reponse(statut: 400, corps: #"{"code":400,"error_code":"refresh_token_not_found","msg":"…"}"#) }
        let client = client(expire: .distantPast)
        await #expect(throws: ErreurReseau.nonConnecte) { try await client.executer("battement") }
        #expect(!client.aUneSession && stockage.charger() == nil)
    }

    @Test func unMotEcritSansReseauPartToutSeulMemeApresUnRedemarrage() async throws {
        let (ami, fichiers) = (UUID(), dossier())
        FauxServeur.repondre = { _ in Self.battement(ami) }
        let avant = ServiceSocial(client: client(), conservation: Conservation(fichier: fichiers))
        await avant.battre()
        #expect(avant.amis.map(\.pseudo) == ["Sanjai"])

        // Le réseau tombe : le mot attend, la carte lue aussi.
        FauxServeur.repondre = { _ in nil }
        var recus: [EvenementSocial] = []
        avant.versCreature = { recus.append($0) }
        let mot = Brouillon(id: UUID(), destinataire: ami, texte: "Coucou", papier: .avion, emoji: nil)
        let lu = UUID()
        avant.recevoir(.envoyer(mot))
        avant.recevoir(.lu(message: lu))
        try await attendre { recus.contains(.envoi(id: mot.id, .attendLeReseau)) }
        await avant.battre()
        #expect(avant.enPanne && avant.compte?.pseudo == "Hariz")

        // L'app redémarre, toujours sans réseau : les amis sont là, hors ligne.
        let apres = ServiceSocial(client: client(), conservation: Conservation(fichier: fichiers))
        #expect(apres.amis.map(\.pseudo) == ["Sanjai"] && apres.amis.first?.presence == .horsLigne)
        #expect(apres.conservation.attente.brouillons.map(\.brouillon) == [mot] && apres.conservation.attente.lus == [lu])

        // Le réseau revient : tout part une seule fois, et la carte déjà lue n'est pas rapportée.
        var apresRecus: [EvenementSocial] = []
        apres.versCreature = { apresRecus.append($0) }
        let deja = #"[{"id":"\#(lu)","de":{"id":"\#(ami)","pseudo":"Sanjai","creature":{"nom":"B","espece":"gamer","teinte":"bleu","brillante":false,"stade":"jeune","objets":[]},"presence":"enLigne"},"texte":"x","papier":"avion","envoye_le":1}]"#
        FauxServeur.demandes = []
        FauxServeur.repondre = { chemin in
            chemin.hasSuffix("envoyer_message") ? Reponse(corps: #""direct""#)
                : chemin.hasSuffix("battement") ? Self.battement(ami, messages: deja) : Reponse(statut: 204)
        }
        await apres.battre()
        await apres.battre()
        #expect(apres.conservation.attente.estVide && !apres.enPanne)
        #expect(FauxServeur.demandes.filter { $0.hasSuffix("envoyer_message") }.count == 1)
        #expect(FauxServeur.demandes.filter { $0.hasSuffix("lire_message") }.count == 1)
        #expect(apresRecus.contains(.envoi(id: mot.id, .enRoute)))
        #expect(!apresRecus.contains { if case .statut = $0 { true } else { false } })   // rien à annoncer : il n'a pas changé
    }

    @Test func unRefusNEstPasRessaye() async throws {
        FauxServeur.repondre = { _ in Reponse(statut: 400, corps: #"{"code":"P0001","message":"pas_ami"}"#) }
        let service = ServiceSocial(client: client(), conservation: Conservation(fichier: { _ in nil }))
        var recus: [EvenementSocial] = []
        service.versCreature = { recus.append($0) }
        let mot = Brouillon(id: UUID(), destinataire: UUID(), texte: "Coucou", papier: .avion, emoji: nil)
        service.recevoir(.envoyer(mot))
        try await attendre { recus.contains(.envoi(id: mot.id, .echec(ErreurReseau.refus("pas_ami").phrase))) }
        #expect(service.conservation.attente.estVide)
        service.recevoir(.bloquer(ami: UUID()))
        try await attendre { recus.contains(.souci(ErreurReseau.refus("pas_ami").phrase)) }
    }

    @Test func uneInscriptionCoupeeSeRefaitSansTournerSansFin() async throws {
        FauxServeur.repondre = { $0.contains("/auth/") ? Reponse(corps: #"{"access_token":"j","refresh_token":"r","expires_in":3600}"#) : nil }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FauxServeur.self]
        let neuf = ClientSupabase(url: URL(string: "https://faux.test")!, cle: "cle", stockage: stockage, configuration: configuration)
        let service = ServiceSocial(client: neuf, conservation: Conservation(fichier: { _ in nil }))
        service.recevoir(LogiqueReseauTests.profil())
        await #expect(throws: ErreurReseau.horsConnexion) { try await service.creerCompte(pseudo: "Hariz") }
        #expect(service.compte == nil && !service.retrouve)   // l'écran de bienvenue reste là, on peut réessayer
        FauxServeur.repondre = { _ in Reponse(corps: #"{"id":"\#(UUID())","code":"PEP-4K7","pseudo":"Hariz"}"#) }
        try await service.creerCompte(pseudo: "Hariz")
        #expect(service.compte?.code == "PEP-4K7")
        await service.quitter()
    }

    private func attendre(_ condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() { try await Task.sleep(for: .milliseconds(20)) }
        #expect(condition())
    }
}
