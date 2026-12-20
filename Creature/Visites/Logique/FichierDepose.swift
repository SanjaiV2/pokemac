import Foundation
import UniformTypeIdentifiers

/// Ce qu'elle sait d'un fichier glissé sur elle : son type et sa taille, rien d'autre.
struct FichierDepose: Equatable, Sendable {
    enum Reaction: Equatable, Sendable { case ecrasee, danse, admire, curieuse }

    var type: UTType?
    var taille: Int

    init(type: UTType?, taille: Int) {
        (self.type, self.taille) = (type, taille)
    }

    init(_ url: URL) {
        let valeurs = try? url.resourceValues(forKeys: [.contentTypeKey, .fileSizeKey])
        self.init(type: valeurs?.contentType, taille: valeurs?.fileSize ?? 0)
    }

    var reaction: Reaction {
        if taille >= ReglagesVisites.tailleFichierLourd { return .ecrasee }
        if type?.conforms(to: .audio) == true { return .danse }
        if type?.conforms(to: .image) == true { return .admire }
        return .curieuse
    }
}
