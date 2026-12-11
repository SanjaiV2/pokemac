// Clé USB / disque branché → `microReaction(.cleUSB)`.
// macOS prévient à chaque volume monté. On ignore les images disque (.dmg), les
// volumes réseau et les disques internes : seul un vrai périphérique branché compte.

import AppKit
import DiskArbitration

final class CapteurVolumes: Capteur {
    private let emettre: Emetteur
    private var observateur: NSObjectProtocol?

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        observateur = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didMountNotification, object: nil, queue: .main
        ) { [weak self] note in
            let url = note.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL
            MainActor.assumeIsolated {
                guard let url, Self.estPeripheriqueBranche(url) else { return }
                self?.emettre(.microReaction(.cleUSB))
            }
        }
    }

    func arreter() {
        if let observateur { NSWorkspace.shared.notificationCenter.removeObserver(observateur) }
        observateur = nil
    }

    static func estPeripheriqueBranche(_ volume: URL) -> Bool {
        guard let session = DASessionCreate(kCFAllocatorDefault),
              let disque = DADiskCreateFromVolumePath(kCFAllocatorDefault, session, volume as CFURL),
              let description = DADiskCopyDescription(disque) as? [String: Any]
        else {
            #if DEBUG
            print("[Capteurs] volume monté ignoré : description du disque illisible")
            #endif
            return false
        }
        let branche = estPeripheriqueBranche(description: description)
        #if DEBUG
        if !branche { print("[Capteurs] volume monté ignoré : image disque, disque interne ou réseau") }
        #endif
        return branche
    }

    /// Logique pure, à partir de la description DiskArbitration du disque.
    static func estPeripheriqueBranche(description d: [String: Any]) -> Bool {
        if d[kDADiskDescriptionVolumeNetworkKey as String] as? Bool == true { return false }
        if d[kDADiskDescriptionDeviceInternalKey as String] as? Bool == true { return false }
        let modele = (d[kDADiskDescriptionDeviceModelKey as String] as? String ?? "").lowercased()
        let protocole = (d[kDADiskDescriptionDeviceProtocolKey as String] as? String ?? "").lowercased()
        if modele.contains("disk image") || protocole.contains("virtual") || protocole.contains("disk image") {
            return false
        }
        return true
    }
}
