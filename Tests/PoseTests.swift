import Foundation
import Testing

/// Choix de la pose à dessiner selon l'état de la créature.
@Suite("Pose")
struct PoseTests {
    func choisir(mode: ModeCorps = .auSol, enMarche: Bool = false, sommeil: NiveauSommeil = .eveillee,
                 suspendue: Bool = false, pas: Int = 0) -> Pose {
        Pose.choisir(mode: mode, enMarche: enMarche, sommeil: sommeil, suspendue: suspendue, pas: pas)
    }

    @Test func tenueAuCurseur() {
        #expect(choisir(mode: .tenue) == .tenue)
    }

    @Test func enLAirTombe() {
        #expect(choisir(mode: .enLAir) == .tombe)
    }

    @Test func grimpeMontreLeDos() {
        #expect(choisir(mode: .grimpe(xMur: 0, yCible: 0, cible: .fenetre(id: 1))) == .dos)
    }

    @Test func suspendueTombe() {
        #expect(choisir(suspendue: true) == .tombe)
    }

    @Test func marcheAlterneLesPas() {
        #expect(choisir(enMarche: true, pas: 0) == .marche1)
        #expect(choisir(enMarche: true, pas: 1) == .marche2)
        #expect(choisir(enMarche: true, pas: 2) == .marche1)
    }

    @Test func arreteeSelonLeSommeil() {
        #expect(choisir(sommeil: .dort) == .dort)
        #expect(choisir(sommeil: .allongee) == .dort)
        #expect(choisir(sommeil: .assise) == .assise)
        #expect(choisir(sommeil: .eveillee) == .face)
    }

    @Test func prioriteDesEtats() {
        #expect(choisir(mode: .tenue, suspendue: true) == .tenue)
        #expect(choisir(mode: .enLAir, suspendue: true) == .tombe)
        #expect(choisir(mode: .enLAir, enMarche: true) == .tombe)
        #expect(choisir(mode: .grimpe(xMur: 0, yCible: 0, cible: .fenetre(id: 1)), enMarche: true) == .dos)
        #expect(choisir(enMarche: true, sommeil: .dort) == .marche1)
    }

    @Test func repliSurLaMarche() {
        #expect(Pose.marche2.repli(disponibles: [.marche1, .face]) == .marche1)
        #expect(Pose.marche2.repli(disponibles: [.profil, .face]) == .profil)
        #expect(Pose.marche1.repli(disponibles: [.profil]) == .profil)
    }

    @Test func repliDeLaTenueSurFace() {
        #expect(Pose.tenue.repli(disponibles: [.face, .profil]) == .face)
    }

    @Test func poseDisponibleResteElleMeme() {
        #expect(Pose.dort.repli(disponibles: [.dort, .face]) == .dort)
    }

    @Test func aucuneImageDonneNil() {
        #expect(Pose.face.repli(disponibles: []) == nil)
    }

    @Test func deProfilSeulementPourLesPosesDeCote() {
        let deCote = Pose.allCases.filter(\.deProfil)
        #expect(Set(deCote) == [.profil, .marche1, .marche2])
    }

    @Test func infosPlancheDecodeLeJSONDeLOutil() throws {
        let json = #"{"yeux":{"face":[[11,19],[21,19]],"profil":[[20,19]]}}"#
        let infos = try JSONDecoder().decode(InfosPlanche.self, from: Data(json.utf8))
        #expect(infos.yeux["face"] == [[11, 19], [21, 19]])
        #expect(infos.yeux["profil"] == [[20, 19]])
    }
}
