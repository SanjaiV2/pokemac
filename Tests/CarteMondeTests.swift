import CoreGraphics
import Foundation
import Testing

@Suite("Carte du monde")
struct CarteMondeTests {
    let ecran = EcranMonde(
        index: 0,
        cadre: CGRect(x: 0, y: 0, width: 1000, height: 800),
        zoneUtile: CGRect(x: 0, y: 70, width: 1000, height: 700),
        encoche: nil
    )

    @Test func leSolEstLeHautDuDock() {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [])
        #expect(carte.sol(ecran: 0)?.y == 70)
        #expect(carte.plateformes.count == 1)
    }

    @Test func leHautDUneFenetreEstUnePlateforme() {
        let fenetre = FenetreMonde(id: 1, pid: 10, cadre: CGRect(x: 100, y: 200, width: 400, height: 300))
        let carte = CarteMonde(ecrans: [ecran], fenetres: [fenetre])
        let p = carte.plateforme(genre: .fenetre(id: 1), x: 300)
        #expect(p?.y == 500)
        #expect(p?.xMin == 100)
        #expect(p?.xMax == 500)
        #expect(p?.finZoneInterdite == 180)
    }

    @Test func uneFenetreDevantCacheLaPartieRecouverte() {
        let devant = FenetreMonde(id: 2, pid: 11, cadre: CGRect(x: 250, y: 400, width: 100, height: 300))
        let derriere = FenetreMonde(id: 1, pid: 10, cadre: CGRect(x: 100, y: 200, width: 400, height: 300))
        let carte = CarteMonde(ecrans: [ecran], fenetres: [devant, derriere])
        let morceaux = carte.plateformes.filter { $0.genre == .fenetre(id: 1) }
        #expect(morceaux.map(\.xMin) == [100, 350])
        #expect(morceaux.map(\.xMax) == [250, 500])
        // La zone interdite ne concerne que le morceau de gauche.
        #expect(morceaux[1].finZoneInterdite == nil)
    }

    @Test func uneFenetreDerriereNeCachePasCelleDevant() {
        let devant = FenetreMonde(id: 2, pid: 11, cadre: CGRect(x: 100, y: 200, width: 400, height: 300))
        let derriere = FenetreMonde(id: 1, pid: 10, cadre: CGRect(x: 250, y: 100, width: 100, height: 600))
        let carte = CarteMonde(ecrans: [ecran], fenetres: [devant, derriere])
        #expect(carte.plateformes.filter { $0.genre == .fenetre(id: 2) }.count == 1)
    }

    @Test func plateformeSousPrendLaPlusHaute() {
        let haute = FenetreMonde(id: 1, pid: 10, cadre: CGRect(x: 100, y: 400, width: 300, height: 200))
        let basse = FenetreMonde(id: 2, pid: 10, cadre: CGRect(x: 100, y: 100, width: 300, height: 200))
        let carte = CarteMonde(ecrans: [ecran], fenetres: [haute, basse])
        #expect(carte.plateformeSous(x: 200, y: 800)?.y == 600)
        #expect(carte.plateformeSous(x: 200, y: 550)?.y == 300)
        #expect(carte.plateformeSous(x: 800, y: 800)?.y == 70)
    }

    @Test func plateformesAtteignablesRespectentLaPortee() {
        let proche = FenetreMonde(id: 1, pid: 10, cadre: CGRect(x: 100, y: 70, width: 300, height: 150))
        let loin = FenetreMonde(id: 2, pid: 10, cadre: CGRect(x: 100, y: 70, width: 300, height: 600))
        let carte = CarteMonde(ecrans: [ecran], fenetres: [proche, loin])
        let atteignables = carte.plateformesAtteignables(
            depuis: CGPoint(x: 200, y: 70), portee: 200, sauf: carte.sol(ecran: 0)
        )
        #expect(atteignables.map(\.genre) == [.fenetre(id: 1)])
    }

    @Test func soustraireDesTrous() {
        let morceaux = CarteMonde.soustraire([(10, 20), (40, 60)], de: (0, 50))
        #expect(morceaux.map(\.0) == [0, 20])
        #expect(morceaux.map(\.1) == [10, 40])
    }
}

@Suite("Coins secrets")
struct CoinsSecretsTests {
    let ecran = EcranMonde(index: 0, cadre: CGRect(x: 0, y: 0, width: 1600, height: 1000),
                           zoneUtile: CGRect(x: 0, y: 70, width: 1600, height: 900),
                           encoche: CGRect(x: 700, y: 970, width: 200, height: 30))

    @Test func barreDeMenuEtEncoche() {
        let coins = CoinsSecrets.possibles(carte: CarteMonde(ecrans: [ecran], fenetres: []), ecran: 0).map(\.coin)
        #expect(coins.contains(.barreDeMenu))
        #expect(coins.contains(.encoche))
    }

    @Test func derriereUneFenetrePoseeDevant() {
        // La fenêtre 1 (devant) coupe le haut de la fenêtre 2 (derrière) à x = 600.
        let devant = FenetreMonde(id: 1, pid: 10, cadre: CGRect(x: 600, y: 100, width: 400, height: 600))
        let derriere = FenetreMonde(id: 2, pid: 11, cadre: CGRect(x: 200, y: 300, width: 600, height: 200))
        let coins = CoinsSecrets.possibles(carte: CarteMonde(ecrans: [ecran], fenetres: [devant, derriere]), ecran: 0)
        let cachette = coins.first { $0.coin == .derriereFenetre(id: 1) }
        #expect(cachette?.pieds == CGPoint(x: 600, y: 500))
        #expect(cachette?.visibleXMax == 600)
    }
}
