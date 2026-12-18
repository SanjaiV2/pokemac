import CoreGraphics
import Foundation
import ImageIO
import NettoyageImages

// Usage : swift run nettoyer-images <dossier brut> <dossier sortie> <Espece>
// Lit les planches Gemini du dossier brut et écrit, pour chaque vue, <Espece>-<pose>.png,
// <Espece>-<pose>-lueur.png, plus <Espece>.json (centres des yeux, origine en bas à gauche).
// Facultatif, dans le dossier brut : ajustements.json, par planche, la hauteur imposée du dessin et les
// rangées à rogner en haut : {"hauteur": {"assise": 40}, "rogner": {"tenue": 6}}.

struct ErreurCommande: Error { let message: String }

/// Une planche du dossier brut et les noms des vues qu'elle contient, de gauche à droite.
let planches: [(fichier: String, vues: [String])] = [
    ("reference", ["face", "profil", "dos"]),
    ("marche", ["marche1", "marche2"]),
    ("assise", ["assise"]),
    ("dort", ["dort"]),
    ("tombe", ["tombe"]),
    ("tenue", ["tenue"]),
    // Le Lecteur : concentration avant la téléportation, rattrapage, et ses lunettes seules.
    ("teleporte", ["teleporte"]),
    ("rattrape", ["rattrape"]),
    ("lunettes", ["lunettes"]),
    // La gameuse : elle ramasse sa manette ; la manette seule.
    ("ramasse", ["ramasse"]),
    ("manette", ["manette"]),
    // Le Bavard : une plume seule, qui tombe derrière lui.
    ("plume", ["plume"]),
    // Animations d'attente propres à chaque espèce, et l'atterrissage plané du Bavard.
    ("code", ["code1", "code2"]),
    ("baille", ["baille1", "baille2"]),
    ("lit", ["lit1", "lit2"]),
    ("joue", ["joue1", "joue2"]),
    ("victoire", ["victoire"]),
    ("plane", ["plane"]),
    ("atterrit", ["atterrit"]),
    ("chante", ["chante"]),
    // Images intermédiaires faites en retouchant une pose (generer-images) : marche en 4 temps,
    // escalade, chute et prise animées.
    ("marche1", ["marche1"]),
    ("marche2", ["marche2"]),
    ("marche3", ["marche3"]),
    ("marche4", ["marche4"]),
    ("dos2", ["dos2"]),
    ("tombe2", ["tombe2"]),
    ("tenue2", ["tenue2"]),
    ("content", ["content"]),
    ("etourdie", ["etourdie"]),
    ("assise2", ["assise2"]),
    // Elle tape au clavier quand on code (le Codeur a déjà code1 / code2).
    ("frappe1", ["frappe1"]),
    ("frappe2", ["frappe2"]),
    ("bricole1", ["bricole1"]),
    ("bricole2", ["bricole2"]),
    ("danse1", ["danse1"]),
    ("danse2", ["danse2"]),
    ("peint1", ["peint1"]),
    ("peint2", ["peint2"]),
    ("livre1", ["livre1"]),
    ("livre2", ["livre2"]),
    ("jeu1", ["jeu1"]),
    ("jeu2", ["jeu2"]),
    ("mange1", ["mange1"]),
    ("mange2", ["mange2"]),
    ("ecoute1", ["ecoute1"]),
    ("ecrit1", ["ecrit1"]),
    ("ecrit2", ["ecrit2"]),
    // Les objets des activités (espèce « Objet »), dans cet ordre de gauche à droite.
    ("activites", ["loupe", "popcorn", "musique", "lettre", "palette", "crayon", "manette", "casque"]),
]
let extensions = ["png", "webp", "jpg", "jpeg"]

typealias Yeux = [String: [[Double]]]

func trouverFichier(_ nom: String, dans dossier: URL) -> URL? {
    extensions.map { dossier.appendingPathComponent("\(nom).\($0)") }
        .first { FileManager.default.fileExists(atPath: $0.path) }
}

func lireImage(_ url: URL) throws -> CGImage {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { throw ErreurCommande(message: "\(url.lastPathComponent) : image illisible") }
    return image
}

func ecrirePNG(_ image: CGImage, vers url: URL) throws {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
        throw ErreurCommande(message: "\(url.lastPathComponent) : impossible de créer le fichier")
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        throw ErreurCommande(message: "\(url.lastPathComponent) : écriture impossible")
    }
}

func lireYeuxManuels(dans dossier: URL) throws -> Yeux {
    let url = dossier.appendingPathComponent("yeux.json")
    guard FileManager.default.fileExists(atPath: url.path) else { return [:] }
    do {
        let racine = try JSONDecoder().decode([String: Yeux].self, from: Data(contentsOf: url))
        return racine["yeux"] ?? [:]
    } catch {
        throw ErreurCommande(message: "yeux.json : format invalide (attendu {\"yeux\": {\"face\": [[x, y]]}})")
    }
}

func lireAjustements(dans dossier: URL) throws -> [String: Ajustement] {
    let url = dossier.appendingPathComponent("ajustements.json")
    guard FileManager.default.fileExists(atPath: url.path) else { return [:] }
    let racine: [String: [String: Int]]
    do {
        racine = try JSONDecoder().decode([String: [String: Int]].self, from: Data(contentsOf: url))
    } catch {
        throw ErreurCommande(message: "ajustements.json : format invalide (attendu {\"hauteur\": {\"assise\": 40}, \"rogner\": {\"tenue\": 6}, \"decaler\": {\"chante\": 3}})")
    }
    var ajustements: [String: Ajustement] = [:]
    for (planche, hauteur) in racine["hauteur"] ?? [:] { ajustements[planche, default: Ajustement()].hauteur = hauteur }
    for (planche, rangees) in racine["rogner"] ?? [:] { ajustements[planche, default: Ajustement()].rognerHaut = rangees }
    for (planche, colonnes) in racine["decaler"] ?? [:] { ajustements[planche, default: Ajustement()].decalage = colonnes }
    return ajustements
}

func formater(_ valeur: Double) -> String { String(format: "%.2f", valeur).replacingOccurrences(of: ".", with: ",") }

func lancer() throws {
    let arguments = CommandLine.arguments
    guard arguments.count == 4 else {
        throw ErreurCommande(message: "usage : nettoyer-images <dossier brut> <dossier sortie> <Espece>")
    }
    let brut = URL(fileURLWithPath: arguments[1], isDirectory: true)
    let sortie = URL(fileURLWithPath: arguments[2], isDirectory: true)
    let espece = arguments[3]
    try FileManager.default.createDirectory(at: sortie, withIntermediateDirectories: true)

    var yeux = Yeux()
    let manuels = try lireYeuxManuels(dans: brut)
    let ajustements = try lireAjustements(dans: brut)
    for (fichier, noms) in planches {
        guard let url = trouverFichier(fichier, dans: brut) else { continue }
        let image = try lireImage(url)
        let vues: [VueNettoyee]
        do {
            vues = try nettoyer(image, vues: noms.count, ajustement: ajustements[fichier] ?? Ajustement())
        } catch ErreurNettoyage.nombreDeVues(let trouvees, let attendues) {
            throw ErreurCommande(message: "\(url.lastPathComponent) : \(trouvees) vue(s) trouvée(s), \(attendues) attendue(s)")
        } catch ErreurNettoyage.tropGrande(let largeur, let hauteur) {
            throw ErreurCommande(message: "\(url.lastPathComponent) : une vue fait \(largeur) × \(hauteur) pixels, le maximum est \(tailleGrille) × \(tailleGrille)")
        }
        let echelle = ajustements[fichier]?.hauteur.map { "hauteur imposée de \($0) pixels" }
            ?? "pixel de \(formater(taillePixel(image))) px"
        for (nom, vue) in zip(noms, vues) {
            let (corps, lueur) = images(de: vue)
            try ecrirePNG(corps, vers: sortie.appendingPathComponent("\(espece)-\(nom).png"))
            try ecrirePNG(lueur, vers: sortie.appendingPathComponent("\(espece)-\(nom)-lueur.png"))
            let trouves = vue.yeux.map { [Double($0.x), Double($0.y)] }
            if !trouves.isEmpty { yeux[nom] = trouves }
            if let fixes = manuels[nom] { yeux[nom] = fixes }
            print("\(nom) : \(echelle), \(trouves.count) œil/yeux trouvé(s)\(manuels[nom] != nil ? ", remplacés par yeux.json" : "")")
        }
    }
    let json = try JSONSerialization.data(withJSONObject: ["yeux": yeux], options: [.prettyPrinted, .sortedKeys])
    try json.write(to: sortie.appendingPathComponent("\(espece).json"))
}

do {
    try lancer()
} catch let erreur as ErreurCommande {
    FileHandle.standardError.write(Data("Erreur : \(erreur.message)\n".utf8))
    exit(1)
} catch {
    FileHandle.standardError.write(Data("Erreur : \(error.localizedDescription)\n".utf8))
    exit(1)
}
