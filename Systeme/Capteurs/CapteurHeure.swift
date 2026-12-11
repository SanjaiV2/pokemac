// Heure locale → `creneauHoraire(_)`, émis à l'entrée dans un créneau.
//   matin    6 h - 9 h
//   midi     12 h - 13 h 30
//   soir     23 h - 0 h
//   nuit     0 h - 2 h
//   tardNuit 2 h - 6 h
// Hors de ces créneaux, rien n'est émis.

import AppKit

final class CapteurHeure: Capteur {
    private let emettre: Emetteur
    private var minuteur: Timer?
    private var observateurs: [(NotificationCenter, NSObjectProtocol)] = []
    private var dernier: Creneau?

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        let t = Timer.scheduledTimer(withTimeInterval: ReglagesCapteurs.releveHeure, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.relever() }
        }
        t.tolerance = 5
        minuteur = t
        // Recalcul immédiat quand l'heure saute (réveil, changement d'heure, de fuseau).
        let centres: [(NotificationCenter, Notification.Name)] = [
            (NSWorkspace.shared.notificationCenter, NSWorkspace.didWakeNotification),
            (NotificationCenter.default, .NSSystemClockDidChange),
            (NotificationCenter.default, .NSSystemTimeZoneDidChange),
        ]
        observateurs = centres.map { centre, nom in
            (centre, centre.addObserver(forName: nom, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.relever() }
            })
        }
        relever()
    }

    func arreter() {
        minuteur?.invalidate()
        minuteur = nil
        observateurs.forEach { $0.0.removeObserver($0.1) }
        observateurs = []
    }

    private func relever() {
        let creneau = Self.creneau(pour: Date())
        defer { dernier = creneau }
        guard let creneau, creneau != dernier else { return }
        emettre(.creneauHoraire(creneau))
    }

    static func creneau(pour date: Date, calendrier: Calendar = .current) -> Creneau? {
        let c = calendrier.dateComponents([.hour, .minute], from: date)
        let minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        switch minutes {
        case 0..<120: return .nuit
        case 120..<360: return .tardNuit
        case 360..<540: return .matin
        case 720..<810: return .midi
        case 1380..<1440: return .soir
        default: return nil
        }
    }
}
