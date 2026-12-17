import Foundation

/// Génération des planches avec l'API Gemini : construire la requête, relire l'image de la réponse,
/// lire la clé. Sans réseau ici (la commande envoie la requête), donc testable.

/// Les règles de style ajoutées à chaque prompt, pour que toutes les planches se ressemblent
/// et que `nettoyer-images` sache les lire (fond vert, lueur cyan, pixels nets).
public let reglesDeStyle = """
Same character as the attached reference image: same design, proportions, size and pixel scale. \
Use only the colors of the reference image, add no new color and no new shading (no pink, purple or magenta \
unless the reference has them). Keep every part the reference has (tail, wings, accessories) at the same length. \
Pixel art, every pixel a clean visible square, sharp edges, no anti-aliasing, no gradients, no blur. \
1-pixel dark outline. Its glowing parts stay flat bright cyan (#00E5FF), the only cyan. \
Several frames: side by side in one row, same size, well separated, feet on the same line. \
Flat pure green background (#00FF00), no shadow, no ground, no text, no frame numbers. No green on the character.
"""

/// Les règles pour dessiner un nouveau personnage (sa référence) : le style des autres, pas leur dessin.
public let reglesNouveauPersonnage = """
A new original character, NOT the character of the attached image: only use the same pixel art style, \
outline, shading and pixel size as the attached image. \
Pixel art, every pixel a clean visible square, sharp edges, no anti-aliasing, no gradients, no blur. \
1-pixel dark outline. Its glowing parts stay flat bright cyan (#00E5FF), the only cyan. \
Several frames: side by side in one row, same size, well separated, feet on the same line. \
Flat pure green background (#00FF00), no shadow, no ground, no text, no frame numbers. No green on the character.
"""

public enum Modele: String, CaseIterable, Sendable {
    /// Le plus fidèle au personnage de référence (par défaut).
    case pro = "gemini-3-pro-image"
    /// Plus rapide et moins cher, pour les essais.
    case rapide = "gemini-3.1-flash-image"
}

public struct ImageJointe: Sendable {
    public let typeMime: String
    public let octets: Data

    public init(typeMime: String, octets: Data) {
        self.typeMime = typeMime
        self.octets = octets
    }

    /// Le type d'après l'extension du fichier (png, jpeg, webp).
    public static func typeMime(extension ext: String) -> String? {
        switch ext.lowercased() {
        case "png": "image/png"
        case "jpg", "jpeg": "image/jpeg"
        case "webp": "image/webp"
        default: nil
        }
    }
}

public enum ErreurGeneration: Error, Equatable, CustomStringConvertible {
    case cleAbsente
    case api(String)
    case pasDImage(texte: String?)

    public var description: String {
        switch self {
        case .cleAbsente: "Pas de GEMINI_API_KEY (ni dans l'environnement, ni dans .env)."
        case .api(let message): "L'API Gemini refuse : \(message)"
        case .pasDImage(let texte): "Gemini n'a pas renvoyé d'image" + (texte.map { " ; il dit : \($0)" } ?? ".")
        }
    }
}

/// La clé : variable d'environnement d'abord, sinon la ligne `GEMINI_API_KEY=` du fichier .env.
public func lireCle(environnement: [String: String], contenuEnv: String?) -> String? {
    if let cle = environnement["GEMINI_API_KEY"], !cle.isEmpty { return cle }
    for ligne in (contenuEnv ?? "").split(whereSeparator: \.isNewline) {
        let morceaux = ligne.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
        guard morceaux.count == 2, morceaux[0] == "GEMINI_API_KEY" else { continue }
        let cle = morceaux[1].trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
        if !cle.isEmpty { return cle }
    }
    return nil
}

/// Le corps JSON de `generateContent` : le prompt suivi des règles de style, puis les images jointes.
/// `nouveauPersonnage` : la référence d'un nouveau perso (les images jointes ne donnent que le style).
public func corpsRequete(prompt: String, images: [ImageJointe], format: String, nouveauPersonnage: Bool = false) throws -> Data {
    let regles = nouveauPersonnage ? reglesNouveauPersonnage : reglesDeStyle
    var parties: [[String: Any]] = [["text": prompt + "\n\n" + regles]]
    for image in images {
        parties.append(["inlineData": ["mimeType": image.typeMime, "data": image.octets.base64EncodedString()]])
    }
    let corps: [String: Any] = [
        "contents": [["role": "user", "parts": parties]],
        "generationConfig": ["responseModalities": ["IMAGE", "TEXT"], "imageConfig": ["aspectRatio": format]],
    ]
    return try JSONSerialization.data(withJSONObject: corps, options: [.sortedKeys])
}

/// La première image de la réponse (ou l'erreur de l'API, ou le texte s'il n'y a pas d'image).
public func extraireImage(reponse: Data) throws -> ImageJointe {
    let json = try JSONSerialization.jsonObject(with: reponse) as? [String: Any] ?? [:]
    if let erreur = json["error"] as? [String: Any] {
        throw ErreurGeneration.api(erreur["message"] as? String ?? "erreur inconnue")
    }
    let candidats = json["candidates"] as? [[String: Any]] ?? []
    let parties = candidats.compactMap { ($0["content"] as? [String: Any])?["parts"] as? [[String: Any]] }.flatMap { $0 }
    for partie in parties {
        guard let donnees = (partie["inlineData"] ?? partie["inline_data"]) as? [String: Any],
              let base64 = donnees["data"] as? String, let octets = Data(base64Encoded: base64)
        else { continue }
        let type = (donnees["mimeType"] ?? donnees["mime_type"]) as? String ?? "image/png"
        return ImageJointe(typeMime: type, octets: octets)
    }
    let texte = parties.compactMap { $0["text"] as? String }.joined(separator: " ")
    throw ErreurGeneration.pasDImage(texte: texte.isEmpty ? nil : String(texte.prefix(300)))
}
