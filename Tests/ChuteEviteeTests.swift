import CoreGraphics
import Foundation
import Testing

@Suite("Chute évitée (lunettes du Lecteur)")
struct ChuteEviteeTests {
    let ecran = EcranMonde(
        index: 0,
        cadre: CGRect(x: 0, y: 0, width: 1600, height: 1000),
        zoneUtile: CGRect(x: 0, y: 70, width: 1600, height: 900),
        encoche: nil
    )
    let fenetre = FenetreMonde(id: 1, pid: 10, cadre: CGRect(x: 200, y: 300, width: 600, height: 300))

    var carte: CarteMonde { CarteMonde(ecrans: [ecran], fenetres: [fenetre]) }

    @Test func lesLunettesTombentSurLaFenetreEnDessous() throws {
        let plan = try #require(ChuteEvitee.prevoir(depart: CGPoint(x: 500, y: 850), vitesse: .zero, carte: carte))
        #expect(plan.arrivee.genre == .fenetre(id: 1))
        #expect(abs(plan.xArrivee - 500) < 0.001)
        #expect(plan.chemin.first == CGPoint(x: 500, y: 850))
        #expect(plan.chemin.last?.y == 600)
    }

    @Test func lanceesLesLunettesSuiventLaVitesse() throws {
        let plan = try #require(ChuteEvitee.prevoir(depart: CGPoint(x: 300, y: 850), vitesse: CGVector(dx: 300, dy: 200), carte: carte))
        #expect(plan.xArrivee > 300)
    }

    @Test func ilSeConcentreDisparaitPuisReapparaitAvantDeLesAttraper() throws {
        let plan = try #require(ChuteEvitee.prevoir(depart: CGPoint(x: 500, y: 900), vitesse: .zero, carte: carte))
        #expect(plan.disparition == Reglages.dureeConcentration)
        #expect(plan.reapparition >= plan.disparition + Reglages.ecartTeleportation)
        #expect(plan.rattrapage >= plan.reapparition)
        #expect(plan.fin == plan.rattrapage + Reglages.dureeRattrape)
        #expect(plan.etape(a: 0) == .concentration)
        #expect(plan.etape(a: plan.disparition) == .absent)
        #expect(plan.etape(a: plan.reapparition) == .rattrape)
        #expect(plan.etape(a: plan.fin) == .finie)
    }

    @Test func ilLesAttrapeAHauteurDeMainAvantQuEllesTouchentLeSol() throws {
        // Une longue chute : il a le temps d'arriver avant elles et les attrape en l'air.
        let plan = try #require(ChuteEvitee.prevoir(depart: CGPoint(x: 1000, y: 950), vitesse: .zero, carte: carte))
        let auRattrapage = try #require(plan.lunettes(a: plan.rattrapage - 0.001))
        #expect(auRattrapage.y <= plan.arrivee.y + Reglages.hauteurMainRattrape + 30)
        #expect(auRattrapage.y > plan.arrivee.y)
        #expect(plan.lunettes(a: plan.rattrapage) == nil)
    }

    @Test func surUneCourteChuteLesLunettesAttendentAuSol() throws {
        let plan = try #require(ChuteEvitee.prevoir(depart: CGPoint(x: 500, y: 610), vitesse: .zero, carte: carte))
        #expect(plan.reapparition == plan.disparition + Reglages.ecartTeleportation)
        #expect(plan.lunettes(a: plan.reapparition - 0.001) == plan.chemin.last)
    }

    @Test func sansRienOuAtterrirRienNEstPrevu() {
        #expect(ChuteEvitee.prevoir(depart: CGPoint(x: 500, y: 850), vitesse: .zero, carte: CarteMonde(ecrans: [], fenetres: [])) == nil)
    }
}
