import Foundation
import Testing

@Suite("Cerveau")
struct CerveauTests {
    @Test func lActiviteSuitLAppActive() {
        var c = Cerveau(maintenant: 0)
        _ = c.recevoir(.appActive(categorie: .code), a: 1)
        #expect(c.activite == .taperClavier)
    }

    @Test func pasPlusDUnChangementDActiviteToutesLes20Secondes() {
        var c = Cerveau(maintenant: 0)
        _ = c.recevoir(.appActive(categorie: .code), a: 1)
        _ = c.recevoir(.appActive(categorie: .musique), a: 5)
        #expect(c.activite == .taperClavier)
        _ = c.actualiser(a: 20)
        #expect(c.activite == .taperClavier)
        _ = c.actualiser(a: 21.5)
        #expect(c.activite == .danser)
    }

    @Test func inactiviteAssisePuisAllongeePuisEndormie() {
        var c = Cerveau(maintenant: 0)
        _ = c.recevoir(.inactivite(secondes: 120), a: 120)
        #expect(c.sommeil == .assise)
        #expect(c.recevoir(.inactivite(secondes: 300), a: 300) == .baille)
        #expect(c.sommeil == .allongee)
        _ = c.recevoir(.inactivite(secondes: 600), a: 600)
        #expect(c.sommeil == .dort)
        #expect(c.recevoir(.retourUtilisateur(apresLongueAbsence: false), a: 700) == .reveilSursaut)
        #expect(c.sommeil == .eveillee)
    }

    @Test func retourApresLongueAbsenceCestLaFeteEtElleEstExcitee() {
        var c = Cerveau(maintenant: 0)
        #expect(c.recevoir(.retourUtilisateur(apresLongueAbsence: true), a: 10) == .feteRetour)
        #expect(c.humeur == .excitee)
        _ = c.actualiser(a: 200)
        #expect(c.humeur == .normale)
    }

    @Test func batterieFaibleElleEstFatigueeEtLente() {
        var c = Cerveau(maintenant: 0)
        #expect(c.recevoir(.batterie(niveau: 18, branche: false), a: 1) == .essuieFront)
        #expect(c.humeur == .fatiguee)
        #expect(c.facteurVitesse < 1)
        _ = c.recevoir(.batterie(niveau: 9, branche: false), a: 2)
        #expect(c.affalee)
        #expect(c.interaction(.clic, a: 3) == .panique)
        #expect(c.recevoir(.batterie(niveau: 4, branche: false), a: 4) == .montrePrise)
        #expect(c.recevoir(.batterie(niveau: 4, branche: true), a: 5) == .joieChargeur)
        #expect(!c.affalee)
        #expect(c.humeur == .normale)
    }

    @Test func uneSeuleReactionForteToutesLes5Minutes() {
        var c = Cerveau(maintenant: 0)
        #expect(c.recevoir(.microReaction(.capture), a: 10) == .micro(.capture))
        #expect(c.recevoir(.microReaction(.cleUSB), a: 20) == nil)
        #expect(c.recevoir(.microReaction(.cleUSB), a: 320) == .micro(.cleUSB))
    }

    @Test func chaqueMicroReactionASonTempsDeRepos() {
        var c = Cerveau(maintenant: 0)
        #expect(c.recevoir(.microReaction(.airpods), a: 0) == .micro(.airpods))
        // 5 min plus tard le repos global est fini, mais AirPods se repose 10 min.
        #expect(c.recevoir(.microReaction(.airpods), a: 310) == nil)
        #expect(c.recevoir(.microReaction(.airpods), a: 610) == .micro(.airpods))
    }

    @Test func sortirDuPleinEcranPendantUneReunionLaLaisseCachee() {
        var c = Cerveau(maintenant: 0)
        _ = c.recevoir(.reunion(actif: true), a: 0)
        _ = c.recevoir(.pleinEcran(actif: true), a: 1)
        _ = c.recevoir(.pleinEcran(actif: false), a: 2)
        #expect(c.cachee)
        #expect(c.recevoir(.microReaction(.capture), a: 3) == nil)
        _ = c.recevoir(.reunion(actif: false), a: 4)
        #expect(!c.cachee)
        #expect(c.recevoir(.microReaction(.capture), a: 5) == .micro(.capture))
    }

    @Test func aucuneReactionQuandElleEstCacheeOuEnNePasDeranger() {
        var c = Cerveau(maintenant: 0)
        _ = c.recevoir(.pleinEcran(actif: true), a: 0)
        #expect(c.recevoir(.microReaction(.capture), a: 1) == nil)
        _ = c.recevoir(.pleinEcran(actif: false), a: 2)
        #expect(c.recevoir(.nePasDeranger(actif: true), a: 3) == .panneauChut)
        #expect(c.recevoir(.microReaction(.capture), a: 4) == nil)
    }

    @Test func cinqClicsRapidesElleBoudePuisUneCaresseLaConsole() {
        var c = Cerveau(maintenant: 0)
        _ = c.interaction(.clicsRapides, a: 1)
        #expect(c.humeur == .boudeuse)
        #expect(c.boude(a: 10))
        _ = c.interaction(.caresse, a: 12)
        #expect(!c.boude(a: 13))
        #expect(c.humeur == .contente)
        _ = c.actualiser(a: 12 + 601)
        #expect(c.humeur == .normale)
    }

    @Test func concentreeApres15MinutesDeCode() {
        var c = Cerveau(maintenant: 0)
        _ = c.recevoir(.appActive(categorie: .code), a: 0)
        _ = c.actualiser(a: 800)
        #expect(c.humeur == .normale)
        _ = c.actualiser(a: 901)
        #expect(c.humeur == .concentree)
    }

    @Test func ennuyeeApres2HeuresElleJoueALaBalle() {
        var c = Cerveau(maintenant: 0)
        _ = c.actualiser(a: 7201)
        #expect(c.humeur == .ennuyee)
        #expect(c.activite == .jouerBalle)
        _ = c.interaction(.clic, a: 7202)
        #expect(c.humeur == .normale)
        #expect(c.activite == .flanerie)
    }

    @Test func apresMinuitAuLitAuPlusUneFoisParHeure() {
        var c = Cerveau(maintenant: 0)
        #expect(c.recevoir(.creneauHoraire(.nuit), a: 0) == .bonnetDeNuit)
        #expect(c.humeur == .fatiguee)
        #expect(c.actualiser(a: 1) == .auLit)
        #expect(c.actualiser(a: 1800) == nil)
        #expect(c.actualiser(a: 3602) == .auLit)
    }

    @Test func apres2hElleDortEtSeRendortSiOnLaReveille() {
        var c = Cerveau(maintenant: 0)
        _ = c.recevoir(.creneauHoraire(.tardNuit), a: 0)
        #expect(c.sommeil == .dort)
        #expect(c.interaction(.clic, a: 10) == .decue)
        #expect(c.sommeil == .dort)
    }

    @Test func pasDeChangementDeCreneauSansNouveauCreneau() {
        var c = Cerveau(maintenant: 0)
        #expect(c.recevoir(.creneauHoraire(.matin), a: 0) == .cafe)
        #expect(c.recevoir(.creneauHoraire(.matin), a: 400) == nil)
    }
}
