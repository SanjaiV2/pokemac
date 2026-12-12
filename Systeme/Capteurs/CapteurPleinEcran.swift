// Plein écran → `pleinEcran(actif:)` et réunion → `reunion(actif:)`.
// Règle d'or 6 : le plein écran est sacré. Dans le doute, on préfère dire « oui ».
//
// Plein écran : une fenêtre de l'app au premier plan couvre exactement un écran entier
// (barre des menus comprise), ou tout ce qui est sous l'encoche (voir `DetectionPleinEcran`).
// On lit seulement la TAILLE et le niveau des fenêtres, jamais leur titre ni leur contenu :
// aucune permission (pas d'enregistrement d'écran).
//
// Réunion : le micro est utilisé par une app (Zoom, Meet dans le navigateur, FaceTime…),
// ou une app de visio est au premier plan. Lire « le micro est-il occupé ? » ne l'ouvre
// pas et ne demande aucune permission.

import AppKit
import CoreAudio
import CoreGraphics

final class CapteurPleinEcran: Capteur {
    private let emettre: Emetteur
    private var minuteur: Timer?
    private var observateurs: [NSObjectProtocol] = []
    private var dernierPleinEcran: Bool?
    private var derniereReunion: Bool?

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        // Relevé régulier (une présentation ne change pas toujours d'espace)…
        let t = Timer.scheduledTimer(withTimeInterval: ReglagesCapteurs.relevePleinEcran, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.relever() }
        }
        t.tolerance = 0.5
        minuteur = t
        // … et immédiat quand on change d'app ou d'espace.
        let centre = NSWorkspace.shared.notificationCenter
        observateurs = [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification].map {
            centre.addObserver(forName: $0, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.relever() }
            }
        }
        relever()
    }

    func arreter() {
        minuteur?.invalidate()
        minuteur = nil
        observateurs.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        observateurs = []
    }

    private func relever() {
        let front = NSWorkspace.shared.frontmostApplication

        let pleinEcran = front.map { Self.aUneFenetrePleinEcran(pid: $0.processIdentifier) } ?? false
        if pleinEcran != dernierPleinEcran {
            dernierPleinEcran = pleinEcran
            emettre(.pleinEcran(actif: pleinEcran))
        }

        let visioDevant = ClassificateurApp.categorie(de: front?.bundleIdentifier, urlApp: front?.bundleURL) == .reunion
        let reunion = visioDevant || Self.microUtilise()
        if reunion != derniereReunion {
            derniereReunion = reunion
            emettre(.reunion(actif: reunion))
        }
    }

    // MARK: Plein écran

    private static func aUneFenetrePleinEcran(pid: pid_t) -> Bool {
        guard let fenetres = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return false }
        let siennes = fenetres.compactMap { f -> DetectionPleinEcran.Fenetre? in
            guard f[kCGWindowOwnerPID as String] as? pid_t == pid,
                  let d = f[kCGWindowBounds as String] as? NSDictionary,
                  let cadre = CGRect(dictionaryRepresentation: d)
            else { return nil }
            return .init(cadre: cadre,
                         niveau: f[kCGWindowLayer as String] as? Int ?? 0,
                         visible: (f[kCGWindowAlpha as String] as? Double ?? 1) > 0)
        }
        return DetectionPleinEcran.estPleinEcran(fenetres: siennes, ecrans: cadresEcransCG())
    }

    /// Cadres des écrans en coordonnées CoreGraphics (origine en haut à gauche de l'écran principal).
    private static func cadresEcransCG() -> [CGRect] {
        guard let hauteurPrincipal = NSScreen.screens.first?.frame.height else { return [] }
        return NSScreen.screens.map { e in
            CGRect(x: e.frame.minX, y: hauteurPrincipal - e.frame.maxY, width: e.frame.width, height: e.frame.height)
        }
    }

    // MARK: Micro

    /// Vrai si le micro par défaut est en cours d'utilisation par n'importe quelle app.
    private static func microUtilise() -> Bool {
        var adresse = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var micro = AudioDeviceID(0)
        var taille = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &adresse, 0, nil, &taille, &micro) == noErr,
              micro != kAudioObjectUnknown else { return false }
        adresse.mSelector = kAudioDevicePropertyDeviceIsRunningSomewhere
        var enCours: UInt32 = 0
        taille = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(micro, &adresse, 0, nil, &taille, &enCours) == noErr else { return false }
        return enCours != 0
    }
}
