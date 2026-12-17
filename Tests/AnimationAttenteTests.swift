import Foundation
import Testing

@Suite("Animations d'attente")
struct AnimationAttenteTests {
    let base: Set<Pose> = [.face, .profil, .marche1, .marche2]

    @Test func sansDessinsDAttenteIlNYAPasDAnimation() {
        #expect(AnimationAttente.pour(disponibles: base) == nil)
        #expect(AnimationAttente.pour(disponibles: base.union([.code1])) == nil)
    }

    @Test func leCodeurTapeEnAlternantSesDeuxImages() throws {
        let animation = try #require(AnimationAttente.pour(disponibles: base.union([.code1, .code2])))
        let pas = Reglages.imageRapideAttente
        #expect(animation.pose(a: 0) == .code1)
        #expect(animation.pose(a: pas * 1.5) == .code2)
        #expect(animation.pose(a: pas * 2.5) == .code1)
        #expect(abs(animation.duree - Reglages.dureeAnimationAttente) < 0.001)
    }

    @Test func laGameuseJoueEtFinitParUneVictoire() throws {
        let animation = try #require(AnimationAttente.pour(disponibles: base.union([.joue1, .joue2, .victoire])))
        #expect(animation.pose(a: 0) == .joue1)
        #expect(animation.pose(a: animation.duree - 0.01) == .victoire)
        #expect(abs(animation.duree - Reglages.dureeAnimationAttente - Reglages.dureeVictoire) < 0.001)
    }

    @Test func leToucheAToutBricole() throws {
        let animation = try #require(AnimationAttente.pour(disponibles: base.union([.bricole1, .bricole2])))
        #expect(animation.pose(a: 0) == .bricole1)
        #expect(animation.pose(a: Reglages.poseCourteAttente * 1.5) == .bricole2)
        #expect(abs(animation.duree - Reglages.dureeAnimationAttente) < Reglages.poseCourteAttente * 2)
        // Ses poses d'activité ne lui donnent pas l'animation d'un autre.
        #expect(AnimationAttente.pour(disponibles: base.union([.livre1, .livre2, .jeu1, .jeu2])) == nil)
    }

    @Test func leLecteurLitPuisTourneLaPage() throws {
        let animation = try #require(AnimationAttente.pour(disponibles: base.union([.lit1, .lit2])))
        #expect(animation.pose(a: 0) == .lit1)
        #expect(animation.pose(a: Reglages.poseLongueAttente + 0.01) == .lit2)
        #expect(animation.pose(a: Reglages.poseLongueAttente + Reglages.poseCourteAttente + 0.01) == .lit1)
    }

    @Test func leReveurSEtirePuisBaille() throws {
        let animation = try #require(AnimationAttente.pour(disponibles: base.union([.baille1, .baille2])))
        #expect(animation.pose(a: 0) == .baille1)
        #expect(animation.pose(a: animation.duree - 0.01) == .baille2)
    }

    @Test func leBavardChanteEnOuvrantLeBec() throws {
        #expect(AnimationAttente.pour(disponibles: [.profil, .chante]) == nil)
        let animation = try #require(AnimationAttente.pour(disponibles: base.union([.chante])))
        #expect(animation.pose(a: 0) == .face)
        #expect(animation.pose(a: Reglages.poseCourteAttente + 0.01) == .chante)
        #expect(abs(animation.duree - Reglages.dureeAnimationAttente) < 0.3)
    }

    @Test func endehorsDeSaDureeIlNYAPasDePose() throws {
        let animation = try #require(AnimationAttente.pour(disponibles: base.union([.code1, .code2])))
        #expect(animation.pose(a: -0.1) == nil)
        #expect(animation.pose(a: animation.duree) == nil)
    }
}
