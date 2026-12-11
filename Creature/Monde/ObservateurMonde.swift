import AppKit

/// Relit la position des fenêtres plusieurs fois par seconde et reconstruit la carte du monde.
/// Aucune permission macOS n'est nécessaire : on ne lit que la position et le propriétaire des fenêtres.
@MainActor
final class ObservateurMonde {
    private(set) var carte = CarteMonde.vide
    var surMiseAJour: ((CarteMonde) -> Void)?
    private var minuteur: Timer?

    /// Apps dont les fenêtres ne sont pas des plateformes (éléments système, ou apps qui
    /// mentent sur leur position : à compléter quand on en trouve).
    private static let appsIgnorees: Set<String> = [
        "Window Server", "Dock", "Control Center", "Centre de contrôle",
        "Notification Center", "Centre de notifications", "Spotlight",
        "Screenshot", "Capture d’écran", "SystemUIServer", "TextInputMenuAgent",
    ]

    func demarrer() {
        guard minuteur == nil else { return }
        lire()
        let minuteur = Timer(timeInterval: 1 / Reglages.lecturesFenetresParSeconde, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.lire() }
        }
        minuteur.tolerance = 0.02
        RunLoop.main.add(minuteur, forMode: .common)
        self.minuteur = minuteur
    }

    /// La fenêtre la plus en avant de l'app au premier plan (sans permission).
    var fenetreActive: FenetreMonde? {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier else { return nil }
        return carte.fenetres.first { $0.pid == pid }
    }

    func arreter() {
        minuteur?.invalidate()
        minuteur = nil
    }

    /// Relit les fenêtres ; la carte n'est reconstruite que si quelque chose a bougé.
    func lire(forcer: Bool = false) {
        let ecrans = Self.lireEcrans()
        let fenetres = Self.lireFenetres()
        guard forcer || ecrans != carte.ecrans || fenetres != carte.fenetres else { return }
        carte = CarteMonde(ecrans: ecrans, fenetres: fenetres)
        surMiseAJour?(carte)
    }

    static func lireEcrans() -> [EcranMonde] {
        NSScreen.screens.enumerated().map { index, ecran in
            EcranMonde(index: index, cadre: ecran.frame, zoneUtile: ecran.visibleFrame, encoche: encoche(de: ecran))
        }
    }

    private static func encoche(de ecran: NSScreen) -> CGRect? {
        guard let gauche = ecran.auxiliaryTopLeftArea, let droite = ecran.auxiliaryTopRightArea else { return nil }
        let cadre = ecran.frame
        let xMin = cadre.minX + gauche.width
        let xMax = cadre.maxX - droite.width
        guard xMax > xMin else { return nil }
        return CGRect(x: xMin, y: cadre.maxY - gauche.height, width: xMax - xMin, height: gauche.height)
    }

    static func lireFenetres() -> [FenetreMonde] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let infos = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]],
              let hauteurPrincipal = NSScreen.screens.first?.frame.height
        else { return [] }

        let monPid = ProcessInfo.processInfo.processIdentifier
        return infos.compactMap { info in
            guard (info[kCGWindowLayer as String] as? Int) == 0,
                  let id = info[kCGWindowNumber as String] as? Int,
                  let pid = info[kCGWindowOwnerPID as String] as? Int32, pid != monPid,
                  (info[kCGWindowAlpha as String] as? Double ?? 1) > 0.1,
                  !appsIgnorees.contains(info[kCGWindowOwnerName as String] as? String ?? ""),
                  let bornes = info[kCGWindowBounds as String] as? NSDictionary,
                  let cadreCG = CGRect(dictionaryRepresentation: bornes),
                  cadreCG.width >= Reglages.largeurMinFenetre, cadreCG.height >= Reglages.hauteurMinFenetre
            else { return nil }
            // CoreGraphics compte y depuis le haut de l'écran principal ; Cocoa depuis le bas.
            let cadre = CGRect(x: cadreCG.minX, y: hauteurPrincipal - cadreCG.maxY,
                               width: cadreCG.width, height: cadreCG.height)
            return FenetreMonde(id: id, pid: pid, cadre: cadre)
        }
    }
}
