import Foundation
import Testing

/// B1 : capteurs de base (logique pure, sans écran ni matériel).
@Suite("Capteurs de base (B1)")
struct CapteursTests {
    @Test func seuilsDeBatterie() {
        #expect(SuiviBatterie.seuil(pour: 25) == nil)
        #expect(SuiviBatterie.seuil(pour: 19) == 20)
        #expect(SuiviBatterie.seuil(pour: 9) == 10)
        #expect(SuiviBatterie.seuil(pour: 4) == 5)
    }

    @Test func laBatterieNEmetQuAuPassageDUnSeuilOuDuChargeur() {
        var b = SuiviBatterie()
        #expect(b.observer(niveau: 50, branche: false) == .batterie(niveau: 50, branche: false))
        #expect(b.observer(niveau: 30, branche: false) == nil)
        #expect(b.observer(niveau: 19, branche: false) == .batterie(niveau: 19, branche: false))
        #expect(b.observer(niveau: 15, branche: false) == nil)
        #expect(b.observer(niveau: 9, branche: false) != nil)
        #expect(b.observer(niveau: 9, branche: true) == .batterie(niveau: 9, branche: true))
        #expect(b.observer(niveau: 12, branche: true) == nil)
        #expect(b.observer(niveau: 12, branche: false) != nil)
        #expect(b.observer(niveau: 11, branche: false) == nil)
    }

    @Test func creneauxHoraires() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Paris")!
        func h(_ hh: Int, _ mm: Int) -> Date {
            cal.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: hh, minute: mm))!
        }
        let attendus: [(Int, Int, Creneau?)] = [
            (5, 59, .tardNuit), (6, 0, .matin), (8, 59, .matin), (9, 0, nil), (12, 0, .midi),
            (13, 29, .midi), (13, 30, nil), (22, 59, nil), (23, 0, .soir), (0, 0, .nuit),
            (1, 59, .nuit), (2, 0, .tardNuit),
        ]
        for (hh, mm, c) in attendus {
            #expect(CapteurHeure.creneau(pour: h(hh, mm), calendrier: cal) == c, "\(hh) h \(mm)")
        }
    }

    @Test func paliersDInactiviteEtRetour() {
        var i = SuiviInactivite()
        let t0 = Date()
        #expect(i.observer(secondes: 5, maintenant: t0).isEmpty)
        #expect(i.observer(secondes: 125, maintenant: t0 + 120) == [.inactivite(secondes: 120)])
        #expect(i.observer(secondes: 200, maintenant: t0 + 195).isEmpty)
        #expect(i.observer(secondes: 301, maintenant: t0 + 296) == [.inactivite(secondes: 300)])
        #expect(i.observer(secondes: 601, maintenant: t0 + 596) == [.inactivite(secondes: 600)])
        #expect(i.observer(secondes: 0.5, maintenant: t0 + 700) == [.retourUtilisateur(apresLongueAbsence: false)])
        #expect(i.observer(secondes: 0.5, maintenant: t0 + 701).isEmpty)
    }

    @Test func longueAbsencePuisRetour() {
        var i = SuiviInactivite()
        let t0 = Date()
        _ = i.observer(secondes: 1, maintenant: t0)
        #expect(i.observer(secondes: 18000, maintenant: t0 + 20000) == [.inactivite(secondes: 600)])
        #expect(i.observer(secondes: 1, maintenant: t0 + 20001) == [.retourUtilisateur(apresLongueAbsence: true)])
    }
}
