import Foundation

/// Ce qui est posé sur le Dock et attend un clic : des mots, la carte postale d'un voyage, le petit journal.
struct PileDeCourrier: Equatable, Sendable {
    private(set) var mots: [Message] = []
    var voyage: Voyage?
    var journal = false

    var estVide: Bool { mots.isEmpty && voyage == nil && !journal }

    mutating func poser(_ message: Message) {
        guard !mots.contains(where: { $0.id == message.id }) else { return }
        mots.append(message)
    }

    /// Le reste de ce qu'elle apportait : à lire avant ce qui attendait déjà.
    mutating func poserDevant(_ nouveaux: [Message]) {
        mots = nouveaux.filter { nouveau in !mots.contains { $0.id == nouveau.id } } + mots
    }

    mutating func retirer(_ id: UUID) { mots.removeAll { $0.id == id } }

    /// Les mots d'un ami qu'on vient de bloquer disparaissent avec lui.
    mutating func retirer(de ami: UUID) { mots.removeAll { $0.expediteur.id == ami } }

    /// Le plus ancien d'abord.
    var suivant: Message? { mots.first }

    /// « Un mot de Sanjai », « 3 mots de Sanjai et Lina », « 5 mots de 3 amis ».
    static func titre(_ mots: [Message]) -> String {
        var noms: [String] = []
        for mot in mots where !noms.contains(mot.expediteur.pseudo) { noms.append(mot.expediteur.pseudo) }
        let nombre = mots.count == 1 ? "Un mot" : "\(mots.count) mots"
        return switch noms.count {
        case 0: "Rien pour l'instant"
        case 1, 2: "\(nombre) de \(noms.joined(separator: " et "))"
        default: "\(nombre) de \(noms.count) amis"
        }
    }
}
