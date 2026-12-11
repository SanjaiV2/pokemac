import CoreAudio
import DiskArbitration
import Foundation
import Testing

/// B3 : micro-réactions sans permission (temps de repos, filtres, corbeille).
@Suite("Micro-réactions (B3)")
struct MicroReactionsTests {
    @Test func tempsDeReposDuCahier() {
        let r = ReglagesCapteurs.reposMicroReactions
        #expect(r[.telechargement] == 120 && r[.capture] == 60 && r[.cleUSB] == 300)
        #expect(r[.airpods] == 600 && r[.camera] == 600 && r[.copierColler] == 180)
        #expect(r[.corbeilleVidee] == 600)
        #expect(r[.themeSombre] == nil && r[.reveilSysteme] == nil)
    }

    @Test func chaqueTypeASonPropreRepos() {
        var repos = ReposMicroReactions()
        let t0 = Date()
        func ok(_ type: MicroReaction, _ apres: TimeInterval) -> Bool { repos.autoriser(type, maintenant: t0 + apres) }
        #expect(ok(.capture, 0))
        #expect(!ok(.capture, 30))
        #expect(ok(.copierColler, 30))
        #expect(ok(.capture, 61))
        #expect(!ok(.copierColler, 200))
        #expect(ok(.copierColler, 211))
        #expect(ok(.corbeilleVidee, 0))
        #expect(!ok(.corbeilleVidee, 599))
        #expect(ok(.corbeilleVidee, 600))
        #expect(ok(.reveilSysteme, 0) && ok(.reveilSysteme, 1))
        #expect(ok(.themeSombre, 0) && ok(.themeSombre, 1))
    }

    @Test func seulsLesVraisPeripheriquesComptent() {
        let usb: [String: Any] = [kDADiskDescriptionDeviceInternalKey as String: false,
                                  kDADiskDescriptionDeviceProtocolKey as String: "USB"]
        let dmg: [String: Any] = [kDADiskDescriptionDeviceInternalKey as String: false,
                                  kDADiskDescriptionDeviceProtocolKey as String: "Virtual Interface",
                                  kDADiskDescriptionDeviceModelKey as String: "Disk Image"]
        let interne: [String: Any] = [kDADiskDescriptionDeviceInternalKey as String: true]
        let reseau: [String: Any] = [kDADiskDescriptionVolumeNetworkKey as String: true]
        #expect(CapteurVolumes.estPeripheriqueBranche(description: usb))
        #expect(!CapteurVolumes.estPeripheriqueBranche(description: dmg))
        #expect(!CapteurVolumes.estPeripheriqueBranche(description: interne))
        #expect(!CapteurVolumes.estPeripheriqueBranche(description: reseau))
        #expect(!CapteurVolumes.estPeripheriqueBranche(URL(fileURLWithPath: "/")))
    }

    @Test func sortieAudioBluetooth() {
        #expect(CapteurSortieAudio.estBluetooth(kAudioDeviceTransportTypeBluetooth))
        #expect(CapteurSortieAudio.estBluetooth(kAudioDeviceTransportTypeBluetoothLE))
        #expect(!CapteurSortieAudio.estBluetooth(kAudioDeviceTransportTypeBuiltIn))
    }

    @Test func corbeilleVideeQuandLeNombreRetombeAVide() {
        var s = SuiviCorbeille()
        func videe(_ n: Int) -> Bool { s.observer(elements: n) }
        #expect(!videe(3))   // premier relevé : rien
        #expect(!videe(4))   // on jette un fichier
        #expect(!videe(3))   // un fichier remis en place : pas vide
        #expect(videe(1))    // vidée (reste le .DS_Store)
        #expect(!videe(1))   // pas de doublon
        #expect(!videe(2))
        #expect(videe(0))    // vidée complètement
        #expect(!videe(0))
    }

    @Test func corbeilleVideDejaVideAuDemarrage() {
        var s = SuiviCorbeille()
        func videe(_ n: Int) -> Bool { s.observer(elements: n) }
        #expect(!videe(0))
        #expect(!videe(0))
        var t = SuiviCorbeille()
        func videeBis(_ n: Int) -> Bool { t.observer(elements: n) }
        _ = videeBis(1)
        #expect(!videeBis(1))    // .DS_Store seul, rien ne change
    }

    @Test func nombreDElementsLuDansLesMetadonnees() throws {
        let dossier = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dossier) }
        #expect(CapteurCorbeille.nombreElements(dossier.path) == 0)
        try Data().write(to: dossier.appendingPathComponent("a"))
        try Data().write(to: dossier.appendingPathComponent("b"))
        #expect(CapteurCorbeille.nombreElements(dossier.path) == 2)
        try FileManager.default.removeItem(at: dossier.appendingPathComponent("a"))
        #expect(CapteurCorbeille.nombreElements(dossier.path) == 1)
        #expect(CapteurCorbeille.nombreElements(dossier.path + "/absent") == nil)
    }
}
