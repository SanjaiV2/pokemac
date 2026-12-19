// Ce que la V2 garde sur ce Mac : les mots gardés, l'étagère des voyages et les compteurs de la semaine.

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

/// Tout ce que la V2 garde, et ses trois fichiers.
final class Conservation {
    private let fichierMots: FichierGarde<[MessageEchange]>
    private let fichierVoyages: FichierGarde<[VoyageGarde]>
    private let fichierCompteurs: FichierGarde<Compteurs>

    private(set) var mots: [Message]
    private(set) var voyages: [Voyage]
    var compteurs: Compteurs { didSet { if compteurs != oldValue { fichierCompteurs.ecrire(compteurs) } } }

    /// `dossier` : où ranger les fichiers ; nil = rien n'est gardé (tests).
    init(fichier: @MainActor (String) -> URL? = { Dossier.fichier($0) }) {
        fichierMots = FichierGarde(url: fichier("mots-gardes.json"))
        fichierVoyages = FichierGarde(url: fichier("voyages.json"))
        fichierCompteurs = FichierGarde(url: fichier("compteurs.json"))
        mots = fichierMots.lire(sinon: []).map(\.message)
        voyages = fichierVoyages.lire(sinon: []).compactMap(\.voyage)
        compteurs = fichierCompteurs.lire(sinon: Compteurs())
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
