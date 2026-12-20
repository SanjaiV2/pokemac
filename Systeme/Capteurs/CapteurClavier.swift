// Rythme du clavier → `frappeRapide`, `rageClavier` (bonus, éteint par défaut, demande la permission
// « Surveillance de l'entrée »). On compte les touches. Laquelle ? On regarde seulement si c'est la même
// que la précédente ou le retour arrière, puis on oublie : rien n'est écrit ni envoyé.

import AppKit
import CoreGraphics

final class CapteurClavier: Capteur {
    private let emettre: Emetteur
    private var prise: CFMachPort?
    private var source: CFRunLoopSource?
    private var rythme = RythmeClavier()
    private var derniereTouche: Int64 = -1

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    static var autorise: Bool { CGPreflightListenEventAccess() }
    /// Ouvre la demande de macOS (une seule fois ; ensuite, c'est dans Réglages Système).
    static func demander() { CGRequestListenEventAccess() }

    func demarrer() {
        guard prise == nil, Self.autorise else { return }
        let moi = Unmanaged.passUnretained(self).toOpaque()
        // `listenOnly` : on ne peut ni modifier ni retenir une touche.
        guard let p = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
                                        eventsOfInterest: 1 << CGEventType.keyDown.rawValue,
                                        callback: { _, type, evenement, contexte in
            let touche = evenement.getIntegerValueField(.keyboardEventKeycode)
            let maintenue = evenement.getIntegerValueField(.keyboardEventAutorepeat) != 0
            MainActor.assumeIsolated {
                let capteur = Unmanaged<CapteurClavier>.fromOpaque(contexte!).takeUnretainedValue()
                type == .keyDown ? capteur.frapper(touche, maintenue: maintenue) : capteur.reprendre()
            }
            return Unmanaged.passUnretained(evenement)
        }, userInfo: moi) else { return }
        prise = p
        source = CFMachPortCreateRunLoopSource(nil, p, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    func arreter() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let prise { CFMachPortInvalidate(prise) }
        (prise, source, derniereTouche) = (nil, nil, -1)
        rythme = RythmeClavier()
    }

    private static let retourArriere: Int64 = 51

    private func frapper(_ touche: Int64, maintenue: Bool) {
        guard !maintenue else { return }
        let meme = touche == derniereTouche || touche == Self.retourArriere
        derniereTouche = touche
        if let evenement = rythme.frapper(a: ProcessInfo.processInfo.systemUptime, memeTouche: meme) { emettre(evenement) }
    }

    /// macOS coupe l'écoute si l'app a été lente : on la remet.
    private func reprendre() {
        if let prise { CGEvent.tapEnable(tap: prise, enable: true) }
    }
}
