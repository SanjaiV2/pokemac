import Foundation
import Testing

/// Choix de la pose à dessiner selon l'état de la créature.
@Suite("Pose")
struct PoseTests {
    func choisir(mode: ModeCorps = .auSol, enMarche: Bool = false, sommeil: NiveauSommeil = .eveillee,
                 suspendue: Bool = false, image: Int = 0) -> Pose {
        Pose.choisir(mode: mode, enMarche: enMarche, sommeil: sommeil, suspendue: suspendue, image: image)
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

    @Test func marcheEnQuatreTemps() {
        #expect((0..<5).map { choisir(enMarche: true, image: $0) } == [.marche1, .marche3, .marche2, .marche4, .marche1])
    }

    @Test func elleGigoteEnTombantEnGrimpantEtQuandOnLaTient() {
        let pas = Reglages.imagesParPoseAgitee
        #expect(choisir(mode: .enLAir, image: 0) == .tombe)
        #expect(choisir(mode: .enLAir, image: pas) == .tombe2)
        #expect(choisir(suspendue: true, image: pas) == .tombe2)
        #expect(choisir(mode: .grimpe(xMur: 0, yCible: 0, cible: .fenetre(id: 1)), image: pas) == .dos2)
        #expect(choisir(mode: .tenue, image: Reglages.imagesParPoseTenue) == .tenue2)
    }

    @Test func assiseElleTourneLaTeteDeTempsEnTemps() {
        let cycle = Reglages.imagesCycleAssise
        #expect(choisir(sommeil: .assise, image: 0) == .assise)
        #expect(choisir(sommeil: .assise, image: cycle - 1) == .assise2)
        #expect(choisir(sommeil: .assise, image: cycle) == .assise)
        let poses = (0..<cycle).map { choisir(sommeil: .assise, image: $0) }
        #expect(poses.filter { $0 == .assise2 }.count == Reglages.imagesRegardAssise)
    }

    @Test func chaqueEspeceTapeASaFacon() {
        #expect(Pose.frappe(disponibles: [.face, .frappe1, .frappe2, .code1, .code2]) == [.frappe1, .frappe2])
        #expect(Pose.frappe(disponibles: [.face, .code1, .code2]) == [.code1, .code2])
        #expect(Pose.frappe(disponibles: [.face, .frappe1]) == nil)
        #expect(Pose.frappe2.base == .frappe1)
    }

    @Test func sansImageIntermediaireLaPoseDeBaseReste() {
        let base: Set<Pose> = [.face, .marche1, .marche2, .dos, .tombe, .tenue]
        #expect(Pose.marche3.repli(disponibles: base) == .marche1)
        #expect(Pose.marche4.repli(disponibles: base) == .marche2)
        #expect(Pose.dos2.repli(disponibles: base) == .dos)
        #expect(Pose.tombe2.repli(disponibles: base) == .tombe)
        #expect(Pose.tenue2.repli(disponibles: base) == .tenue)
        #expect(Pose.marche4.repli(disponibles: [.face]) == .face)
        #expect(Pose.assise2.repli(disponibles: base.union([.assise])) == .assise)
        #expect(Pose.content.repli(disponibles: base) == .face)
        #expect(Pose.etourdie.repli(disponibles: base) == .face)
        #expect(Pose.tenue2.base == .tenue && Pose.marche4.base == .marche1 && Pose.assise2.base == .assise)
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
        #expect(Set(deCote) == [.profil, .marche1, .marche2, .marche3, .marche4])
    }

    @Test func infosPlancheDecodeLeJSONDeLOutil() throws {
        let json = #"{"yeux":{"face":[[11,19],[21,19]],"profil":[[20,19]]}}"#
        let infos = try JSONDecoder().decode(InfosPlanche.self, from: Data(json.utf8))
        #expect(infos.yeux["face"] == [[11, 19], [21, 19]])
        #expect(infos.yeux["profil"] == [[20, 19]])
    }
}
