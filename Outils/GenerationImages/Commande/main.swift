import Foundation
import GenerationImages

// Génère une planche avec Gemini, à partir de l'image de référence de l'espèce.
// swift run generer-images <Espece> <planche> "<prompt>" [--modele pro|rapide] [--format 16:9] [--ref chemin]...
//                           [--sans-reference] [--remplacer]
// Pour une image qui doit rester identique à une pose existante (seule la tête bouge…), mieux vaut
// joindre cette pose avec --ref et --sans-reference, et demander de la modifier : Gemini la retouche
// au lieu de redessiner le personnage.
// La planche est écrite dans Ressources/Brut/<Espece>/<planche>.png, prête pour `nettoyer-images`.

struct ErreurCommande: Error, CustomStringConvertible { let description: String }

func executer() async throws {
    var arguments = Array(CommandLine.arguments.dropFirst())
    var modele = Modele.pro
    var format = "16:9"
    var references: [String] = []
    var remplacer = false
    var avecReference = true
    var positionnels: [String] = []
    while !arguments.isEmpty {
        let argument = arguments.removeFirst()
        switch argument {
        case "--modele":
            guard let valeur = arguments.first, let choix = Modele(nom: valeur) else { throw ErreurCommande(description: "--modele pro ou rapide") }
            arguments.removeFirst()
            modele = choix
        case "--format":
            guard !arguments.isEmpty else { throw ErreurCommande(description: "--format, par exemple 16:9 ou 1:1") }
            format = arguments.removeFirst()
        case "--ref":
            guard !arguments.isEmpty else { throw ErreurCommande(description: "--ref chemin/vers/image") }
            references.append(arguments.removeFirst())
        case "--remplacer":
            remplacer = true
        case "--sans-reference":
            avecReference = false
        default:
            positionnels.append(argument)
        }
    }
    guard positionnels.count == 3 else {
        throw ErreurCommande(description: "Usage : generer-images <Espece> <planche> \"<prompt>\" [--modele pro|rapide] [--format 16:9] [--ref image]... [--sans-reference] [--remplacer]")
    }
    let (espece, planche, prompt) = (positionnels[0], positionnels[1], positionnels[2])
    let dossier = URL(fileURLWithPath: "Ressources/Brut/\(espece)")
    let sortie = dossier.appendingPathComponent("\(planche).png")
    if FileManager.default.fileExists(atPath: sortie.path), !remplacer {
        throw ErreurCommande(description: "\(sortie.path) existe déjà (ajoute --remplacer).")
    }

    // La référence de l'espèce est jointe (sauf pour la référence elle-même ou avec --sans-reference).
    if avecReference, planche != "reference", let reference = ["png", "jpeg", "jpg", "webp"]
        .map({ dossier.appendingPathComponent("reference.\($0)").path })
        .first(where: { FileManager.default.fileExists(atPath: $0) }) {
        references.insert(reference, at: 0)
    }
    let images = try references.map { chemin -> ImageJointe in
        let url = URL(fileURLWithPath: chemin)
        guard let type = ImageJointe.typeMime(extension: url.pathExtension) else {
            throw ErreurCommande(description: "\(chemin) : format non pris en charge (png, jpeg, webp)")
        }
        return ImageJointe(typeMime: type, octets: try Data(contentsOf: url))
    }

    let contenuEnv = try? String(contentsOfFile: ".env", encoding: .utf8)
    guard let cle = lireCle(environnement: ProcessInfo.processInfo.environment, contenuEnv: contenuEnv) else {
        throw ErreurGeneration.cleAbsente
    }
    var requete = URLRequest(url: URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(modele.rawValue):generateContent")!)
    requete.httpMethod = "POST"
    requete.timeoutInterval = 300
    requete.setValue("application/json", forHTTPHeaderField: "Content-Type")
    requete.setValue(cle, forHTTPHeaderField: "x-goog-api-key")
    // La planche « reference » d'une espèce qui n'en a pas encore : un nouveau perso, dans le style des images jointes.
    let nouveau = planche == "reference" && !references.isEmpty
    requete.httpBody = try corpsRequete(prompt: prompt, images: images, format: format, nouveauPersonnage: nouveau)

    print("\(espece)/\(planche) : génération avec \(modele.rawValue), \(images.count) image(s) jointe(s)…")
    let (donnees, _) = try await URLSession.shared.data(for: requete)
    let image = try extraireImage(reponse: donnees)
    try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
    let finale = image.typeMime == "image/png" ? sortie : sortie.deletingPathExtension().appendingPathExtension(image.typeMime == "image/webp" ? "webp" : "jpeg")
    try image.octets.write(to: finale)
    print("Écrit : \(finale.path) (\(image.octets.count / 1024) Ko)")
}

extension Modele {
    init?(nom: String) {
        switch nom {
        case "pro": self = .pro
        case "rapide": self = .rapide
        default: return nil
        }
    }
}

do {
    try await executer()
} catch {
    FileHandle.standardError.write(Data("Erreur : \(error)\n".utf8))
    exit(1)
}
