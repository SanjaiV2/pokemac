// AirPods (ou autre casque Bluetooth) → `microReaction(.airpods)`.
// macOS prévient quand la sortie audio par défaut change ; si la nouvelle sortie est un
// appareil Bluetooth, la créature met son casque. Aucune permission.

import CoreAudio
import Foundation

final class CapteurSortieAudio: Capteur {
    private let emettre: Emetteur
    private var ecouteur: AudioObjectPropertyListenerBlock?
    private var adresse = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDefaultOutputDevice,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
    )

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        let bloc: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.sortieChangee() }
        }
        if AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &adresse, .main, bloc) == noErr {
            ecouteur = bloc
        }
    }

    func arreter() {
        guard let ecouteur else { return }
        AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &adresse, .main, ecouteur)
        self.ecouteur = nil
    }

    private func sortieChangee() {
        guard let transport = Self.transportSortieParDefaut(), Self.estBluetooth(transport) else { return }
        emettre(.microReaction(.airpods))
    }

    static func estBluetooth(_ transport: UInt32) -> Bool {
        transport == kAudioDeviceTransportTypeBluetooth || transport == kAudioDeviceTransportTypeBluetoothLE
    }

    /// Type de liaison (intégrée, USB, Bluetooth…) de la sortie audio par défaut.
    static func transportSortieParDefaut() -> UInt32? {
        var adresse = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var sortie = AudioDeviceID(0)
        var taille = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &adresse, 0, nil, &taille, &sortie) == noErr,
              sortie != kAudioObjectUnknown else { return nil }
        adresse.mSelector = kAudioDevicePropertyTransportType
        var transport: UInt32 = 0
        taille = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(sortie, &adresse, 0, nil, &taille, &transport) == noErr else { return nil }
        return transport
    }
}
