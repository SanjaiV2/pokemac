// Le strict nécessaire pour parler à Supabase, sans paquet à installer : ouvrir un compte anonyme,
// garder la session, appeler une fonction du serveur.

import Foundation

enum ErreurReseau: Error, Equatable {
    /// Refus du serveur : un mot-clé de la migration (« code_inconnu »…).
    case refus(String)
    case horsConnexion
    case nonConnecte
    case inattendue

    /// Ce qu'on montre à l'utilisateur : ce qui s'est passé et quoi faire.
    var phrase: String {
        switch self {
        case .horsConnexion: "Pas de connexion. Réessaie quand Internet est revenu."
        case .nonConnecte: "Ce Mac n'est plus relié à ton compte. Utilise ton code de secours pour le retrouver."
        case .inattendue: "Le serveur ne répond pas comme prévu. Réessaie dans un moment."
        case .refus(let mot):
            switch mot {
            case "code_inconnu": "Ce code ne correspond à personne. Vérifie-le avec ton ami."
            case "cest_toi": "C'est ton propre code : envoie-le plutôt à un ami."
            case "deja_ami": "Vous êtes déjà amis."
            case "trop_amis": "L'un de vous a déjà 50 amis, c'est le maximum."
            case "invitation_invalide": "Ce lien n'est plus valable. Demande un nouveau lien à ton ami."
            case "demande_inconnue": "Cette demande n'existe plus."
            case "pas_ami": "Vous n'êtes plus amis : le mot ne peut pas partir."
            case "trop_vite": "Doucement ! Attends un peu avant de recommencer."
            case "ami_absent": "Ton ami vient de partir."
            case "mot_invalide": "Écris un mot de 280 caractères au plus, ou choisis un emoji."
            case "pseudo_invalide": "Choisis un pseudo de 1 à 20 caractères."
            case "statut_trop_long": "Le panneau est trop petit : 40 caractères au plus."
            case "deja_un_compte": "Ce Mac a déjà un compte."
            case "pas_dispo": "Tu dois être en ligne (ni absent, ni en mode fantôme) pour partir en visite."
            case "deja_en_visite": "Tu es déjà en visite."
            case "ami_occupe": "Ton ami a déjà de la visite."
            case "visite_inconnue": "Cette visite est terminée."
            case "message_efface": "Ce mot est déjà effacé du serveur, on ne peut plus le signaler."
            case "sans_profil": ErreurReseau.nonConnecte.phrase
            default: ErreurReseau.inattendue.phrase
            }
        }
    }
}

struct SessionReseau: Codable, Equatable {
    var jeton: String
    var renouvellement: String
    var expireLe: Date
}

/// Où la session est gardée : un fichier du conteneur de l'app, lisible par elle seule.
/// (Pas le trousseau : l'app n'est pas signée par un compte payant, macOS redemanderait le mot de
/// passe de l'utilisateur à chaque mise à jour.)
final class StockageSession {
    private let fichier: URL?
    private var enMemoire: SessionReseau?

    init(fichier: URL?) { self.fichier = fichier }

    static var parDefaut: StockageSession { StockageSession(fichier: Dossier.fichier("session.json")) }

    func charger() -> SessionReseau? {
        guard let fichier else { return enMemoire }
        return (try? Data(contentsOf: fichier)).flatMap { try? JSONDecoder().decode(SessionReseau.self, from: $0) }
    }

    func enregistrer(_ session: SessionReseau?) {
        enMemoire = session
        guard let fichier else { return }
        guard let session, let donnees = try? JSONEncoder().encode(session) else {
            try? FileManager.default.removeItem(at: fichier)
            return
        }
        try? donnees.write(to: fichier, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fichier.path)
    }
}

/// Les petits fichiers de la V2, dans le conteneur de l'app.
enum Dossier {
    static func fichier(_ nom: String) -> URL? {
        guard let base = try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                      appropriateFor: nil, create: true) else { return nil }
        let dossier = base.appending(path: "PokeMac")
        try? FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        return dossier.appending(path: nom)
    }
}

final class ClientSupabase {
    private let url: URL
    private let cle: String
    private let stockage: StockageSession
    private let reseau: URLSession
    private var session: SessionReseau?
    private var renouvellementEnCours: Task<SessionReseau, Error>?

    /// `configuration` : ni cache ni cookie sur le disque (les tests y mettent un faux serveur).
    init(url: URL, cle: String, stockage: StockageSession = .parDefaut, configuration: URLSessionConfiguration = .ephemeral) {
        self.url = url
        self.cle = cle
        self.stockage = stockage
        configuration.timeoutIntervalForRequest = ReglagesReseau.delaiReponse
        configuration.waitsForConnectivity = false
        reseau = URLSession(configuration: configuration)
        session = stockage.charger()
    }

    var aUneSession: Bool { session != nil }

    // MARK: - Session

    /// Crée un compte sans e-mail ni mot de passe (seulement quand l'utilisateur le demande).
    func ouvrirCompte() async throws {
        garder(try await demanderSession("signup", corps: [:]))
    }

    func oublierSession() {
        garder(nil)
    }

    private struct ReponseSession: Decodable {
        var access_token: String
        var refresh_token: String
        var expires_in: Double
    }

    private func garder(_ nouvelle: SessionReseau?) {
        session = nouvelle
        stockage.enregistrer(nouvelle)
    }

    private func demanderSession(_ chemin: String, corps: [String: Any]) async throws -> SessionReseau {
        let donnees = try await envoyer("auth/v1/\(chemin)", corps: corps, jeton: nil)
        guard let r = try? JSONDecoder().decode(ReponseSession.self, from: donnees) else { throw ErreurReseau.inattendue }
        return SessionReseau(jeton: r.access_token, renouvellement: r.refresh_token,
                             expireLe: Date().addingTimeInterval(r.expires_in))
    }

    /// Les seules réponses de Supabase qui ferment la session. Un Wi-Fi d'école, d'hôtel, ou un serveur débordé n'en font pas partie.
    private static let sessionFinie: Set<String> = [
        "refresh_token_not_found", "refresh_token_already_used", "session_not_found", "session_expired", "user_not_found", "user_banned",
    ]

    /// Un jeton valable ; renouvelé une minute avant la fin. Un seul renouvellement à la fois :
    /// Supabase change la clé à chaque fois, deux demandes en même temps fermeraient la session.
    private func jetonValable(forcer: Bool = false) async throws -> String {
        guard let session else { throw ErreurReseau.nonConnecte }
        if !forcer, session.expireLe.timeIntervalSinceNow > 60 { return session.jeton }
        if let renouvellementEnCours { return try await renouvellementEnCours.value.jeton }
        let tache = Task { try await demanderSession("token?grant_type=refresh_token", corps: ["refresh_token": session.renouvellement]) }
        renouvellementEnCours = tache
        defer { renouvellementEnCours = nil }
        do {
            let nouvelle = try await tache.value
            garder(nouvelle)
            return nouvelle.jeton
        } catch ErreurReseau.refus(let mot) where Self.sessionFinie.contains(mot) {
            garder(nil)   // session fermée pour de bon (compte supprimé ou déménagé)
            throw ErreurReseau.nonConnecte
        } catch ErreurReseau.refus, ErreurReseau.nonConnecte {
            throw ErreurReseau.inattendue   // dans le doute on garde la session : sans elle, le compte serait perdu
        }
    }

    // MARK: - Fonctions du serveur

    func appeler<R: Decodable>(_ fonction: String, _ parametres: [String: Any] = [:]) async throws -> R {
        let donnees = try await appelerBrut(fonction, parametres)
        do { return try JSONDecoder().decode(R.self, from: donnees) } catch { throw ErreurReseau.inattendue }
    }

    func executer(_ fonction: String, _ parametres: [String: Any] = [:]) async throws {
        _ = try await appelerBrut(fonction, parametres)
    }

    private func appelerBrut(_ fonction: String, _ parametres: [String: Any]) async throws -> Data {
        let chemin = "rest/v1/rpc/\(fonction)"
        do {
            return try await envoyer(chemin, corps: parametres, jeton: try await jetonValable())
        } catch ErreurReseau.nonConnecte where session != nil {
            // Jeton refusé avant l'heure (horloge du Mac déréglée) : un seul nouvel essai.
            let neuf = try await jetonValable(forcer: true)
            do { return try await envoyer(chemin, corps: parametres, jeton: neuf) } catch ErreurReseau.nonConnecte { throw ErreurReseau.inattendue }
        }
    }

    private func envoyer(_ chemin: String, corps: [String: Any], jeton: String?) async throws -> Data {
        guard let adresse = URL(string: chemin, relativeTo: url.appending(path: "/")) else { throw ErreurReseau.inattendue }
        var requete = URLRequest(url: adresse)
        requete.httpMethod = "POST"
        requete.setValue("application/json", forHTTPHeaderField: "Content-Type")
        requete.setValue(cle, forHTTPHeaderField: "apikey")
        requete.setValue("Bearer \(jeton ?? cle)", forHTTPHeaderField: "Authorization")
        requete.httpBody = try JSONSerialization.data(withJSONObject: corps)
        let donnees: Data, reponse: URLResponse
        do { (donnees, reponse) = try await reseau.data(for: requete) } catch { throw ErreurReseau.horsConnexion }
        let statut = (reponse as? HTTPURLResponse)?.statusCode ?? 0
        // Une page de connexion (Wi-Fi d'école, d'hôtel) peut répondre à la place du serveur : lui ne parle que JSON.
        guard donnees.isEmpty || reponse.mimeType == "application/json" else { throw ErreurReseau.inattendue }
        if (200..<300).contains(statut) { return donnees }
        struct Refus: Decodable { var message: String?; var error_code: String? }
        let refus = try? JSONDecoder().decode(Refus.self, from: donnees)
        // 408 et 429 : le serveur est débordé, il n'a rien refusé.
        guard (400..<500).contains(statut), statut != 408, statut != 429, let mot = refus?.message ?? refus?.error_code
        else { throw ErreurReseau.inattendue }
        throw statut == 401 ? ErreurReseau.nonConnecte : .refus(mot)
    }
}
