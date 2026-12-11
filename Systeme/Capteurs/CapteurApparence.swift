// Thème sombre activé → `microReaction(.themeSombre)`.
// On suit l'apparence du système (clair / sombre) ; on n'émet qu'au passage en sombre,
// y compris quand macOS bascule tout seul le soir (mode « Automatique »).

import AppKit

final class CapteurApparence: Capteur {
    private let emettre: Emetteur
    private var observation: NSKeyValueObservation?
    private var etaitSombre = false

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        etaitSombre = Self.estSombre(NSApplication.shared.effectiveAppearance)
        observation = NSApplication.shared.observe(\.effectiveAppearance) { [weak self] app, _ in
            MainActor.assumeIsolated {
                let sombre = Self.estSombre(app.effectiveAppearance)
                self?.changer(sombre: sombre)
            }
        }
    }

    func arreter() {
        observation?.invalidate()
        observation = nil
    }

    private func changer(sombre: Bool) {
        defer { etaitSombre = sombre }
        guard sombre, !etaitSombre else { return }
        emettre(.microReaction(.themeSombre))
    }

    private static func estSombre(_ apparence: NSAppearance) -> Bool {
        apparence.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    }
}
