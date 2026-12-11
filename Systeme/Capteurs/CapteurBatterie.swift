// Batterie (IOKit) → `batterie(niveau:branche:)`.
// Pas de relevé régulier : macOS nous prévient lui-même quand la batterie change.
// Émis : au démarrage, quand on branche/débranche, et quand on passe SOUS 20, 10 ou 5 %
// sur batterie. Mac sans batterie (iMac, mini…) : rien n'est émis.

import Foundation
import IOKit.ps

final class CapteurBatterie: Capteur {
    private let emettre: Emetteur
    private var source: CFRunLoopSource?
    private var suivi = SuiviBatterie()

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        let contexte = Unmanaged.passUnretained(self).toOpaque()
        source = IOPSNotificationCreateRunLoopSource({ contexte in
            guard let contexte else { return }
            let capteur = Unmanaged<CapteurBatterie>.fromOpaque(contexte).takeUnretainedValue()
            MainActor.assumeIsolated { capteur.relever() }
        }, contexte)?.takeRetainedValue()
        if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode) }
        relever()
    }

    func arreter() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .defaultMode) }
        source = nil
    }

    private func relever() {
        guard let (niveau, branche) = Self.lireBatterie(),
              let evenement = suivi.observer(niveau: niveau, branche: branche) else { return }
        emettre(evenement)
    }

    /// Niveau (0-100) et état du chargeur de la batterie interne, ou nil s'il n'y en a pas.
    private static func lireBatterie() -> (Int, Bool)? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return nil }
        for source in sources {
            guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let actuelle = d[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = d[kIOPSMaxCapacityKey] as? Int, maximum > 0
            else { continue }
            let branche = d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
            return (actuelle * 100 / maximum, branche)
        }
        return nil
    }
}

/// Décide quand émettre (logique pure, testable sans batterie).
struct SuiviBatterie {
    private var dernierBranche: Bool?
    private var dernierSeuil: Int?

    /// Le plus bas seuil sous lequel on est (ex. 8 % → 10), ou nil au-dessus de 20 %.
    static func seuil(pour niveau: Int) -> Int? {
        ReglagesCapteurs.seuilsBatterie.last { niveau < $0 }
    }

    mutating func observer(niveau: Int, branche: Bool) -> EvenementSysteme? {
        let seuil = Self.seuil(pour: niveau)
        let premierRelevé = dernierBranche == nil
        let changeBranche = dernierBranche != branche
        // On descend sous un nouveau seuil (seulement sur batterie).
        let descend = !branche && seuil != nil && (dernierSeuil == nil || seuil! < dernierSeuil!)
        dernierBranche = branche
        dernierSeuil = seuil
        guard premierRelevé || changeBranche || descend else { return nil }
        return .batterie(niveau: niveau, branche: branche)
    }
}
