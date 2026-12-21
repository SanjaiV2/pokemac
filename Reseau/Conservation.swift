// Ce que la V2 garde sur ce Mac : les mots gardés, l'étagère des voyages, les compteurs de la semaine,
// la liste d'amis (pour la montrer sans Internet) et ce qui attend que le réseau revienne.

import Foundation

/// Un petit fichier JSON. Illisible ou absent : on repart de la valeur par défaut.
struct FichierGarde<Valeur: Codable> {
    let url: URL?

    func lire(sinon defaut: Valeur) -> Valeur {
        guard let url, let donnees = try? Data(contentsOf: url) else { return defaut }
        return (try? JSONDecoder().decode(Valeur.self, from: donnees)) ?? defaut
    }

    func ecrire(_ valeur: Valeur) {
        guard let url, let donnees = try? JSONEncoder().encode(valeur) else { return }
        do { try donnees.write(to: url, options: .atomic) } catch { print("[V2] \(url.lastPathComponent) : \(error)") }
    }
}

struct VoyageGarde: Codable, Equatable {
    var destination: String
    var retourLe: Date
    var ami: CreatureEchangee?

    init(_ v: Voyage) {
        destination = v.destination.rawValue
        retourLe = v.retourLe
        ami = v.amiCroise.map(CreatureEchangee.init)
    }

    var voyage: Voyage? {
        Destination(rawValue: destination).map { Voyage(destination: $0, retourLe: retourLe, amiCroise: ami?.creature) }
    }
}

/// Les compteurs de la semaine en cours et de celle du dernier récap ; les totaux servent aux objets.
struct Compteurs: Codable, Equatable {
    struct Semaine: Codable, Equatable {
        var motsEnvoyes = 0
        var motsRecus = 0
        var tocTocs = 0
        var voyages = 0
    }
    var semaine = Semaine()
    var derniere: Semaine?
    var totalMotsRecus = 0
    var aEuUnAmi = false
    var dernierRecap: Date?
    var dernierSigne: Date?

    mutating func nouvelleSemaine(le date: Date) {
        derniere = semaine
        semaine = Semaine()
        dernierRecap = date
    }
}

struct BrouillonGarde: Codable, Equatable {
    var id: UUID
    var a: UUID
    var texte: String
    var papier: String
    var emoji: String?

    init(_ b: Brouillon) {
        (id, a, texte, papier, emoji) = (b.id, b.destinataire, b.texte, b.papier.rawValue, b.emoji)
    }

    var brouillon: Brouillon {
        Brouillon(id: id, destinataire: a, texte: texte, papier: Papier(rawValue: papier) ?? .lettre, emoji: emoji)
    }
}

/// Écrit ou lu sans réseau : partira au prochain signal de vie, même après un redémarrage.
struct Attente: Codable, Equatable {
    var brouillons: [BrouillonGarde] = []
    var lus: [UUID] = []

    var estVide: Bool { brouillons.isEmpty && lus.isEmpty }

    /// Un seul exemplaire de chaque mot : le serveur aussi le reconnaît à son numéro.
    mutating func garder(_ b: Brouillon) {
        brouillons.removeAll { $0.id == b.id }
        brouillons.append(BrouillonGarde(b))
    }
}

/// Le compte et les amis tels qu'on les a vus la dernière fois.
struct Carnet: Codable, Equatable {
    var moi: MonCompte
    var amis: [AmiEchange]

    init(moi: MonCompte, amis: [Ami]) {
        self.moi = moi
        self.amis = amis.map {
            var ami = $0
            ami.presence = .horsLigne   // sans nouvelle du serveur, on ne sait pas s'il est là
            return AmiEchange(ami)
        }
    }
}

/// Tout ce que la V2 garde, et ses fichiers.
final class Conservation {
    private let fichierMots: FichierGarde<[MessageEchange]>
    private let fichierVoyages: FichierGarde<[VoyageGarde]>
    private let fichierCompteurs: FichierGarde<Compteurs>
    private let fichierAttente: FichierGarde<Attente>
    private let fichierCarnet: FichierGarde<Carnet?>
    private let fichierLiens: FichierGarde<[String: LienAmi]>
    private let fichierProgrammes: FichierGarde<[MotProgramme]>

    private(set) var mots: [Message]
    private(set) var voyages: [Voyage]
    var compteurs: Compteurs { didSet { if compteurs != oldValue { fichierCompteurs.ecrire(compteurs) } } }

    var attente: Attente { didSet { if attente != oldValue { fichierAttente.ecrire(attente) } } }
    var carnet: Carnet? { didSet { if carnet != oldValue { fichierCarnet.ecrire(carnet) } } }
    /// Ce qui lie chaque ami à toi (V3), par identifiant d'ami.
    var liens: [String: LienAmi] { didSet { if liens != oldValue { fichierLiens.ecrire(liens) } } }
    /// Les mots qui partiront à leur heure (V3).
    var programmes: [MotProgramme] { didSet { if programmes != oldValue { fichierProgrammes.ecrire(programmes) } } }

    /// `fichier` : où ranger chaque fichier ; nil = rien n'est gardé (tests).
    init(fichier: @MainActor (String) -> URL? = { Dossier.fichier($0) }) {
        fichierMots = FichierGarde(url: fichier("mots-gardes.json"))
        fichierVoyages = FichierGarde(url: fichier("voyages.json"))
        fichierCompteurs = FichierGarde(url: fichier("compteurs.json"))
        mots = fichierMots.lire(sinon: []).map(\.message)
        voyages = fichierVoyages.lire(sinon: []).compactMap(\.voyage)
        compteurs = fichierCompteurs.lire(sinon: Compteurs())
        fichierAttente = FichierGarde(url: fichier("a-envoyer.json"))
        attente = fichierAttente.lire(sinon: Attente())
        fichierCarnet = FichierGarde(url: fichier("carnet.json"))
        carnet = fichierCarnet.lire(sinon: nil)
        fichierLiens = FichierGarde(url: fichier("liens-amis.json"))
        liens = fichierLiens.lire(sinon: [:])
        fichierProgrammes = FichierGarde(url: fichier("mots-programmes.json"))
        programmes = fichierProgrammes.lire(sinon: [])
    }

    func garder(_ message: Message) {
        guard !mots.contains(where: { $0.id == message.id }) else { return }
        mots.insert(message, at: 0)
        fichierMots.ecrire(mots.map(MessageEchange.init))
    }

    func jeter(_ id: UUID) {
        mots.removeAll { $0.id == id }
        fichierMots.ecrire(mots.map(MessageEchange.init))
    }

    func noter(_ voyage: Voyage) {
        voyages.insert(voyage, at: 0)
        fichierVoyages.ecrire(voyages.map(VoyageGarde.init))
    }
}
