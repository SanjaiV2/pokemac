// Heure locale → `creneauHoraire(_)`, émis à l'entrée dans un créneau.
//   matin    6 h - 9 h
//   midi     12 h - 13 h 30
//   soir     23 h - 0 h
//   nuit     0 h - 2 h
//   tardNuit 2 h - 6 h
// Hors de ces créneaux, rien n'est émis.
// L'heure de coucher (réglages, 23 h par défaut) décale le soir, la nuit et le tard dans la nuit :
// avec un coucher à 1 h → soir 1 h - 2 h, nuit 2 h - 4 h, tardNuit 4 h - 6 h.

import AppKit

final class CapteurHeure: Capteur {
    private let emettre: Emetteur
    private var minuteur: Timer?
    private var observateurs: [(NotificationCenter, NSObjectProtocol)] = []
    private var dernier: Creneau?
    /// Heure de coucher choisie dans les réglages (B7), lue à chaque relevé.
    static var heureCoucher = ReglagesPreferences.heureCoucherDefaut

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
        let creneau = Self.creneau(pour: Date(), coucher: Self.heureCoucher)
        defer { dernier = creneau }
        guard let creneau, creneau != dernier else { return }
        emettre(.creneauHoraire(creneau))
    }

    static func creneau(pour date: Date, coucher: Int = ReglagesPreferences.heureCoucherDefaut,
                        calendrier: Calendar = .current) -> Creneau? {
        let c = calendrier.dateComponents([.hour, .minute], from: date)
        let minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        let debutSoir = ((coucher % 24) + 24) % 24 * 60
        let depuisSoir = (minutes - debutSoir + 1440) % 1440
        let finNuit = (360 - debutSoir + 1440) % 1440  // 6 h du matin, compté depuis le soir
        if depuisSoir < 60 { return .soir }
        if depuisSoir < 180 { return .nuit }
        if depuisSoir < finNuit { return .tardNuit }
        switch minutes {
        case 360..<540: return .matin
        case 720..<810: return .midi
        default: return nil
        }
    }
}
