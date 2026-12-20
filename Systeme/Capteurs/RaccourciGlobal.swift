// « Écrire un mot » depuis n'importe quelle app (⌥⌘M par défaut). Passe par l'API des raccourcis
// globaux de macOS : elle ne demande aucune permission et ne voit que cette combinaison-là.

import Carbon.HIToolbox
import Foundation

enum RaccourciMot: String, CaseIterable, Codable, Sendable {
    case optionCommandeM, controleOptionM, controleOptionE, aucun

    var titre: String {
        switch self {
        case .optionCommandeM: "⌥⌘M"
        case .controleOptionM: "⌃⌥M"
        case .controleOptionE: "⌃⌥E"
        case .aucun: "Aucun"
        }
    }
}

final class RaccourciGlobal {
    private var action: (() -> Void)?
    private var raccourci: EventHotKeyRef?
    private var gestionnaire: EventHandlerRef?

    func installer(_ choix: RaccourciMot, action: @escaping () -> Void) {
        if let raccourci { UnregisterEventHotKey(raccourci) }
        raccourci = nil
        self.action = action
        guard let lettre = choix.lettre else { return }
        if gestionnaire == nil {
            var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, _, contexte in
                MainActor.assumeIsolated {
                    Unmanaged<RaccourciGlobal>.fromOpaque(contexte!).takeUnretainedValue().action?()
                }
                return noErr
            }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &gestionnaire)
        }
        let identifiant = EventHotKeyID(signature: 0x504B4D43, id: 1)   // « PKMC »
        RegisterEventHotKey(UInt32(ClavierActuel.code(de: lettre.caractere) ?? lettre.secours), UInt32(lettre.modificateurs),
                            identifiant, GetApplicationEventTarget(), 0, &raccourci)
    }
}

extension RaccourciMot {
    /// La lettre voulue, la place à défaut (clavier américain) et les touches à tenir.
    fileprivate var lettre: (caractere: Character, secours: Int, modificateurs: Int)? {
        switch self {
        case .optionCommandeM: ("m", kVK_ANSI_M, optionKey | cmdKey)
        case .controleOptionM: ("m", kVK_ANSI_M, controlKey | optionKey)
        case .controleOptionE: ("e", kVK_ANSI_E, controlKey | optionKey)
        case .aucun: nil
        }
    }
}

/// Le M n'est pas à la même place en AZERTY et en QWERTY : on le cherche sur le clavier de l'utilisateur.
private enum ClavierActuel {
    static func code(de lettre: Character) -> Int? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let propriete = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let donnees = Unmanaged<CFData>.fromOpaque(propriete).takeUnretainedValue() as Data
        return donnees.withUnsafeBytes { tampon in
            guard let disposition = tampon.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return nil }
            return (0..<50).first { touche in
                var etat: UInt32 = 0, longueur = 0
                var signes = [UniChar](repeating: 0, count: 4)
                let resultat = UCKeyTranslate(disposition, UInt16(touche), UInt16(kUCKeyActionDown), 0, UInt32(LMGetKbdType()),
                                              OptionBits(kUCKeyTranslateNoDeadKeysMask), &etat, 4, &longueur, &signes)
                return resultat == noErr && longueur == 1 && Character(UnicodeScalar(signes[0]) ?? " ") == lettre
            }
        }
    }
}
