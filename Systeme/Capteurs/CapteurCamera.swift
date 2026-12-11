// Caméra allumée → `microReaction(.camera)`.
// On demande seulement « une caméra est-elle en marche quelque part ? » (CoreMediaIO).
// On n'ouvre jamais la caméra : aucune image, aucune demande de permission.
// Nécessite le droit sandbox « Camera » dans le projet (sinon les caméras sont
// invisibles pour l'app) ; ce droit ne déclenche aucune fenêtre d'autorisation.

import CoreMediaIO
import Foundation

final class CapteurCamera: Capteur {
    private let emettre: Emetteur
    private var minuteur: Timer?
    private var etaitAllumee = false

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        etaitAllumee = Self.uneCameraEnMarche()
        let t = Timer.scheduledTimer(withTimeInterval: ReglagesCapteurs.releveCamera, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.relever() }
        }
        t.tolerance = 0.5
        minuteur = t
    }

    func arreter() {
        minuteur?.invalidate()
        minuteur = nil
    }

    private func relever() {
        let allumee = Self.uneCameraEnMarche()
        defer { etaitAllumee = allumee }
        guard allumee, !etaitAllumee else { return }
        emettre(.microReaction(.camera))
    }

    static func uneCameraEnMarche() -> Bool {
        cameras().contains { enMarche($0) }
    }

    static func cameras() -> [CMIOObjectID] {
        var adresse = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
        let systeme = CMIOObjectID(kCMIOObjectSystemObject)
        var taille: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(systeme, &adresse, 0, nil, &taille) == noErr, taille > 0 else { return [] }
        var ids = [CMIOObjectID](repeating: 0, count: Int(taille) / MemoryLayout<CMIOObjectID>.size)
        var utilise: UInt32 = 0
        guard CMIOObjectGetPropertyData(systeme, &adresse, 0, nil, taille, &utilise, &ids) == noErr else { return [] }
        return ids
    }

    private static func enMarche(_ camera: CMIOObjectID) -> Bool {
        var adresse = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeWildcard),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementWildcard)
        )
        var valeur: UInt32 = 0
        var utilise: UInt32 = 0
        let taille = UInt32(MemoryLayout<UInt32>.size)
        guard CMIOObjectGetPropertyData(camera, &adresse, 0, nil, taille, &utilise, &valeur) == noErr else { return false }
        return valeur != 0
    }
}
