import AppKit

/// Les petits sons de la créature (sons système de macOS pour l'instant).
/// Chaque son va avec une animation : un son ne porte jamais une information seul.
@MainActor
enum Son: String, CaseIterable {
    case cri = "Bottle"
    case pop = "Pop"
    case ronron = "Purr"
    case boude = "Funk"
    case joie = "Hero"
    case tink = "Tink"
    case fumee = "Blow"
    case rebond = "Morse"

    private static var cache: [Son: NSSound] = [:]

    /// Joue tout de suite (le son est préchargé, donc bien sous les 100 ms).
    func jouer() {
        guard let son = Self.cache[self] ?? NSSound(named: rawValue) else { return }
        Self.cache[self] = son
        son.volume = Float(Reglages.volumeSons)
        son.stop()
        son.play()
    }

    static func precharger() {
        allCases.forEach { cache[$0] = NSSound(named: $0.rawValue) }
    }
}
