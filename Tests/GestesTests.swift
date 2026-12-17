import CoreGraphics
import Foundation
import Testing

@Suite("Gestes souris")
struct GestesTests {
    let creature = CGRect(x: 100, y: 100, width: 48, height: 48)
    let dessus = CGPoint(x: 124, y: 124)
    let loin = CGPoint(x: 600, y: 600)

    @Test func leClicNEstCapteQuApres300msDeSurvol() {
        var d = DetecteurGestes()
        _ = d.observer(souris: loin, boutonAppuye: false, creature: creature, temps: 0)
        _ = d.observer(souris: dessus, boutonAppuye: false, creature: creature, temps: 1)
        #expect(!d.capte)
        _ = d.observer(souris: dessus, boutonAppuye: false, creature: creature, temps: 1.2)
        #expect(!d.capte)
        _ = d.observer(souris: dessus, boutonAppuye: false, creature: creature, temps: 1.31)
        #expect(d.capte)
        _ = d.observer(souris: loin, boutonAppuye: false, creature: creature, temps: 1.4)
        #expect(!d.capte)
    }

    @Test func invisibleElleNeSAttrapePas() {
        var d = DetecteurGestes()
        for i in 0...10 {
            let gestes = d.observer(souris: dessus, boutonAppuye: i > 5, creature: .null, enLAir: true, temps: 1 + Double(i) * 0.1)
            #expect(gestes.isEmpty)
        }
        #expect(!d.capte)
    }

    @Test func enLAirElleSAttrapeVite() {
        var d = DetecteurGestes()
        _ = d.observer(souris: dessus, boutonAppuye: false, creature: creature, enLAir: true, temps: 1)
        _ = d.observer(souris: dessus, boutonAppuye: false, creature: creature, enLAir: true, temps: 1 + Reglages.delaiAvantCaptureEnLAir + 0.01)
        #expect(d.capte)
    }

    @Test func enLAirLaZoneDePriseEstPlusLarge() {
        var d = DetecteurGestes()
        let aCote = CGPoint(x: creature.maxX + Reglages.margeCaptureEnLAir - 1, y: creature.midY)
        _ = d.observer(souris: aCote, boutonAppuye: false, creature: creature, enLAir: true, temps: 1)
        _ = d.observer(souris: aCote, boutonAppuye: false, creature: creature, enLAir: true, temps: 1.5)
        #expect(d.capte)
        var auSol = DetecteurGestes()
        _ = auSol.observer(souris: aCote, boutonAppuye: false, creature: creature, temps: 1)
        _ = auSol.observer(souris: aCote, boutonAppuye: false, creature: creature, temps: 1.5)
        #expect(!auSol.capte)
    }

    @Test func unClicDejaPresseNEstJamaisVole() {
        var d = DetecteurGestes()
        _ = d.observer(souris: dessus, boutonAppuye: true, creature: creature, temps: 0)
        _ = d.observer(souris: dessus, boutonAppuye: true, creature: creature, temps: 1)
        #expect(!d.capte)
        _ = d.observer(souris: dessus, boutonAppuye: false, creature: creature, temps: 1.1)
        _ = d.observer(souris: dessus, boutonAppuye: false, creature: creature, temps: 1.5)
        #expect(d.capte)
    }

    @Test func cinqClicsRapidesElleBoude() {
        var d = DetecteurGestes()
        var gestes: [Geste] = []
        for i in 0..<5 {
            let t = Double(i) * 0.3
            gestes += d.appuyer(nombreDeClics: 1, point: dessus, temps: t)
            gestes += d.relacher(point: dessus, temps: t + 0.05)
        }
        #expect(gestes.filter { $0 == .clic }.count == 5)
        #expect(gestes.last == .clicsRapides)
    }

    @Test func doubleClicOuvreLaFiche() {
        var d = DetecteurGestes()
        #expect(d.appuyer(nombreDeClics: 2, point: dessus, temps: 0) == [.doubleClic])
    }

    @Test func attraperPuisLancer() {
        var d = DetecteurGestes()
        _ = d.appuyer(nombreDeClics: 1, point: dessus, temps: 0)
        #expect(d.glisser(point: CGPoint(x: 140, y: 124), temps: 0.05) == [.attrape])
        var t = 0.05
        var x: CGFloat = 140
        for _ in 0..<10 {
            t += 1.0 / 60
            x += 15
            _ = d.observer(souris: CGPoint(x: x, y: 124), boutonAppuye: true, creature: creature, temps: t)
        }
        let gestes = d.relacher(point: CGPoint(x: x, y: 124), temps: t)
        guard case .lance(let vitesse)? = gestes.first else {
            Issue.record("pas de lancer : \(gestes)")
            return
        }
        #expect(abs(vitesse.dx - 900) < 1)
        #expect(!d.tenue)
    }

    /// macOS ne transmet pas toujours le « bouton relâché » (la zone de jeu bouge pendant qu'on la tient) :
    /// le bouton vu relâché à l'image suivante suffit pour la lancer.
    @Test func boutonRelacheSansEvenementLanceQuandMeme() {
        var d = DetecteurGestes()
        _ = d.appuyer(nombreDeClics: 1, point: dessus, temps: 0)
        #expect(d.glisser(point: CGPoint(x: 140, y: 124), temps: 0.05) == [.attrape])
        var t = 0.05
        var x: CGFloat = 140
        for _ in 0..<10 {
            t += 1.0 / 60
            x += 15
            _ = d.observer(souris: CGPoint(x: x, y: 124), boutonAppuye: true, creature: creature, temps: t)
        }
        let gestes = d.observer(souris: CGPoint(x: x + 15, y: 124), boutonAppuye: false, creature: creature, temps: t + 1.0 / 60)
        guard case .lance? = gestes.first else {
            Issue.record("pas de lancer : \(gestes)")
            return
        }
        #expect(!d.tenue)
        #expect(d.relacher(point: CGPoint(x: x + 15, y: 124), temps: t + 0.03).isEmpty)
    }

    @Test func boutonRelacheSansBougerLacheQuandMeme() {
        var d = DetecteurGestes()
        _ = d.appuyer(nombreDeClics: 1, point: dessus, temps: 0)
        _ = d.glisser(point: CGPoint(x: 140, y: 124), temps: 0.05)
        _ = d.observer(souris: CGPoint(x: 140, y: 124), boutonAppuye: true, creature: creature, temps: 0.5)
        #expect(d.observer(souris: CGPoint(x: 140, y: 124), boutonAppuye: false, creature: creature, temps: 0.6) == [.lache])
        #expect(!d.tenue)
    }

    @Test func troisPassagesDeGaucheADroiteCestUneCaresse() {
        var d = DetecteurGestes()
        var gestes: [Geste] = []
        var t = 0.0
        for _ in 0..<3 {
            for x in stride(from: 90.0, through: 160.0, by: 10) {
                t += 0.02
                gestes += d.observer(souris: CGPoint(x: x, y: 124), boutonAppuye: false, creature: creature, temps: t)
            }
            for x in stride(from: 160.0, through: 90.0, by: -10) {
                t += 0.02
                gestes += d.observer(souris: CGPoint(x: x, y: 124), boutonAppuye: false, creature: creature, temps: t)
            }
        }
        #expect(gestes.contains(.caresse))
    }

    @Test func desPetitsCerclesLancentLaChasse() {
        var d = DetecteurGestes()
        var gestes: [Geste] = []
        for i in 0..<60 {
            let angle = Double(i) * 0.35
            let point = CGPoint(x: 124 + 40 * cos(angle), y: 220 + 40 * sin(angle))
            gestes += d.observer(souris: point, boutonAppuye: false, creature: creature, temps: Double(i) / 60)
        }
        #expect(gestes.contains(.chasse))
        #expect(d.enChasse)
    }

    @Test func elleSEcarteQuandOnGlisseUneFenetrePresDElle() {
        var d = DetecteurGestes()
        var gestes: [Geste] = []
        for i in 0..<20 {
            let point = CGPoint(x: 300 - Double(i) * 8, y: 130)
            gestes += d.observer(souris: point, boutonAppuye: true, creature: creature, temps: Double(i) / 60)
        }
        #expect(gestes.contains(.sEcarter(direction: -1)))
    }
}
