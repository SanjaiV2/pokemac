import Foundation
import ServiceManagement
import Testing

/// Ouverture au démarrage simulée.
final class LanceurFactice: LanceurSession {
    var etat: EtatLancement = .inactif
    var etatApresActivation: EtatLancement = .actif
    var erreur: Error?
    func activer() throws {
        if let erreur { throw erreur }
        etat = etatApresActivation
    }
    func desactiver() throws {
        if let erreur { throw erreur }
        etat = .inactif
    }
    func ouvrirReglagesSysteme() {}
}

@Suite("Réglages (B7)")
struct ReglagesTests {
    /// Des préférences vides, propres à chaque test.
    func stockageNeuf() -> StockagePreferences {
        let defaults = UserDefaults(suiteName: "pokemac-tests-\(UUID().uuidString)")!
        return StockagePreferences(defaults: defaults)
    }

    func modele(_ stockage: StockagePreferences, lanceur: LanceurSession = LanceurFactice()) -> ModeleReglages {
        ModeleReglages(stockage: stockage, lanceur: lanceur, appliquer: { _ in })
    }

    func date(_ heure: Int, _ minute: Int = 0) -> Date {
        var c = DateComponents()
        (c.year, c.month, c.day, c.hour, c.minute) = (2026, 12, 12, heure, minute)
        return Calendar.current.date(from: c)!
    }

    // MARK: - Sauvegarde

    @Test func reglagesParDefautSansSauvegarde() {
        let p = stockageNeuf().charger()
        #expect(p == PreferencesUtilisateur())
        #expect(p.famillesCoupees.isEmpty)
        #expect(p.volume == 0.4)
        #expect(p.frequence == .normale)
        #expect(p.heureCoucher == 23)
    }

    @Test func reglagesSauvegardesEtRechargesAuLancementSuivant() {
        let stockage = stockageNeuf()
        let premier = modele(stockage)
        premier.activer(.musique, false)
        premier.activer(.microReactions, false)
        premier.preferences.volume = 0.7
        premier.preferences.frequence = .calme
        premier.preferences.heureCoucher = 0

        // « Relance » : un nouveau modèle sur les mêmes préférences.
        let second = modele(StockagePreferences(defaults: stockage.defaults))
        #expect(second.preferences.famillesCoupees == [.musique, .microReactions])
        #expect(second.preferences.volume == 0.7)
        #expect(second.preferences.frequence == .calme)
        #expect(second.preferences.heureCoucher == 0)
    }

    @Test func lesOptionsDeLaV2SontEteintesPuisGardees() {
        let stockage = stockageNeuf()
        let neuf = stockage.charger()
        #expect(neuf.rappels.isEmpty && neuf.ville == nil && !neuf.telechargements && !neuf.clavier && !neuf.notifications)

        let m = modele(stockage)
        var recues: [PreferencesUtilisateur] = []
        m.surPreferences = { recues.append($0) }
        m.preferences.rappels = [.eau, .yeux]
        m.preferences.ville = VilleMeteo(nom: "Grenoble", latitude: 45.19, longitude: 5.72)
        m.preferences.clavier = true
        m.preferences.raccourci = .aucun
        #expect(recues.count == 4)
        #expect(stockage.charger() == m.preferences)
    }

    @Test func sauvegardeIlliseableOuValeursInconnuesGardentLesDefauts() throws {
        let stockage = stockageNeuf()
        stockage.defaults.set(Data("pas du json".utf8), forKey: StockagePreferences.cle)
        #expect(stockage.charger() == PreferencesUtilisateur())

        let json = #"{"famillesCoupees":["video","inconnue"],"volume":3,"frequence":"hurlante","heureCoucher":15}"#
        stockage.defaults.set(Data(json.utf8), forKey: StockagePreferences.cle)
        let p = stockage.charger()
        #expect(p.famillesCoupees == [.video])
        #expect(p.volume == 1)
        #expect(p.frequence == .normale)
        #expect(p.heureCoucher == 23)
    }

    @Test func reinitialiserRemetLesDefautsEtLesGarde() {
        let stockage = stockageNeuf()
        let m = modele(stockage)
        m.activer(.batterie, false)
        m.preferences.volume = 0.1
        m.reinitialiser()
        #expect(m.preferences == PreferencesUtilisateur())
        #expect(stockage.charger() == PreferencesUtilisateur())
    }

    // MARK: - Familles coupées

    @Test func microReactionsCoupeesNeDeclenchentPlusRien() {
        let m = modele(stockageNeuf())
        var cerveau = Cerveau(maintenant: 0)
        let capture = EvenementSysteme.microReaction(.capture)

        m.activer(.microReactions, false)
        #expect(m.filtrer(capture) == nil)
        #expect(m.filtrer(.frappeRapide) == nil)
        #expect(m.filtrer(.rageClavier) == nil)

        // Rétablie : la même capture fait réagir le cerveau.
        m.activer(.microReactions, true)
        let evenement = m.filtrer(capture)
        #expect(evenement == capture)
        #expect(evenement.flatMap { cerveau.recevoir($0, a: 1000) } == .micro(.capture))
    }

    @Test(arguments: [
        (FamilleReactions.batterie, EvenementSysteme.batterie(niveau: 4, branche: false)),
        (.heure, .creneauHoraire(.matin)),
        (.reunion, .reunion(actif: true)),
    ])
    func familleCoupeeBloqueSesEvenements(famille: FamilleReactions, evenement: EvenementSysteme) {
        let m = modele(stockageNeuf())
        #expect(m.filtrer(evenement) == evenement)
        m.activer(famille, false)
        #expect(m.filtrer(evenement) == nil)
    }

    @Test func videoEtMusiqueCoupeesElleFlane() {
        let m = modele(stockageNeuf())
        m.activer(.video, false)
        m.activer(.musique, false)
        #expect(m.filtrer(.appActive(categorie: .video)) == .appActive(categorie: .inconnue))
        #expect(m.filtrer(.appActive(categorie: .musique)) == .appActive(categorie: .inconnue))
        // Les autres catégories ne changent pas.
        #expect(m.filtrer(.appActive(categorie: .code)) == .appActive(categorie: .code))

        var cerveau = Cerveau(maintenant: 0)
        if let e = m.filtrer(.appActive(categorie: .video)) { _ = cerveau.recevoir(e, a: 0) }
        _ = cerveau.actualiser(a: 1)
        #expect(cerveau.activite == ActiviteFond(categorie: .inconnue))
    }

    @Test func leSommeilEtLePleinEcranNeSontJamaisCoupes() {
        let m = modele(stockageNeuf())
        FamilleReactions.allCases.forEach { m.activer($0, false) }
        for e: EvenementSysteme in [.inactivite(secondes: 600), .pleinEcran(actif: true), .veille, .reveil,
                                    .verrouillage, .deverrouillage, .retourUtilisateur(apresLongueAbsence: false)] {
            #expect(m.filtrer(e) == e)
        }
    }

    // MARK: - Pris en compte tout de suite

    @Test func changerUnReglageRattrapeLeCerveauSansAttendre() {
        let m = modele(stockageNeuf())
        var recus: [EvenementSysteme] = []
        var oublis = 0
        m.versCreature = { recus.append($0) }
        m.oublierCreneau = { oublis += 1 }
        m.horloge = { date(23, 30) }

        _ = m.filtrer(.appActive(categorie: .musique))
        _ = m.filtrer(.reunion(actif: true))
        _ = m.filtrer(.batterie(niveau: 8, branche: false))

        m.activer(.musique, false)
        #expect(recus.last == .appActive(categorie: .inconnue))
        m.activer(.reunion, false)
        #expect(recus.last == .reunion(actif: false))  // elle réapparaît tout de suite
        m.activer(.batterie, false)
        #expect(recus.last == .batterie(niveau: 100, branche: false))
        m.activer(.batterie, true)
        #expect(recus.last == .batterie(niveau: 8, branche: false))

        m.activer(.heure, false)
        #expect(oublis == 1)
        m.activer(.heure, true)
        #expect(recus.last == .creneauHoraire(.soir))  // 23 h 30, coucher à 23 h
        m.preferences.heureCoucher = 1  // à 23 h 30, plus aucun créneau
        #expect(oublis == 2)
    }

    @Test func cerveauOublieLeCreneauEtNeDemandePlusAuLit() {
        var cerveau = Cerveau(maintenant: 0)
        _ = cerveau.recevoir(.creneauHoraire(.nuit), a: 0)
        #expect(cerveau.actualiser(a: 10_000) == .auLit)
        cerveau.oublierCreneau()
        #expect(cerveau.creneau == nil)
        #expect(cerveau.actualiser(a: 20_000) == nil)
        #expect(cerveau.humeur != .fatiguee)
    }

    @Test func appliquerPartoutRegleVolumeFrequenceEtCoucher() {
        let avant = (Reglages.volumeSons, Reglages.reposReactionForte, CapteurHeure.heureCoucher)
        defer { (Reglages.volumeSons, Reglages.reposReactionForte, CapteurHeure.heureCoucher) = avant }
        var p = PreferencesUtilisateur()
        p.volume = 0.2
        p.frequence = .bavarde
        p.heureCoucher = 22
        ModeleReglages.appliquerPartout(p)
        #expect(Reglages.volumeSons == 0.2)
        #expect(Reglages.reposReactionForte == 150)
        #expect(CapteurHeure.heureCoucher == 22)
        p.frequence = .calme
        ModeleReglages.appliquerPartout(p)
        #expect(Reglages.reposReactionForte == 600)
    }

    // MARK: - Heure de coucher

    @Test func coucherA23HeuresNeChangeRien() {
        let attendu: [(Int, Int, Creneau?)] = [(23, 0, .soir), (0, 0, .nuit), (1, 59, .nuit), (2, 0, .tardNuit),
                                               (5, 59, .tardNuit), (6, 0, .matin), (12, 30, .midi), (15, 0, nil)]
        for (h, m, c) in attendu {
            #expect(CapteurHeure.creneau(pour: date(h, m)) == c)
            #expect(CapteurHeure.creneau(pour: date(h, m), coucher: 23) == c)
        }
    }

    @Test func coucherPlusTardOuPlusTotDecaleLaNuit() {
        // Coucher à 1 h : soir 1 h - 2 h, nuit 2 h - 4 h, tard dans la nuit 4 h - 6 h.
        #expect(CapteurHeure.creneau(pour: date(0, 30), coucher: 1) == nil)
        #expect(CapteurHeure.creneau(pour: date(1, 30), coucher: 1) == .soir)
        #expect(CapteurHeure.creneau(pour: date(3, 0), coucher: 1) == .nuit)
        #expect(CapteurHeure.creneau(pour: date(5, 0), coucher: 1) == .tardNuit)
        #expect(CapteurHeure.creneau(pour: date(6, 0), coucher: 1) == .matin)
        // Coucher à 21 h : soir 21 h - 22 h, nuit 22 h - 0 h, tard dans la nuit 0 h - 6 h.
        #expect(CapteurHeure.creneau(pour: date(21, 30), coucher: 21) == .soir)
        #expect(CapteurHeure.creneau(pour: date(23, 0), coucher: 21) == .nuit)
        #expect(CapteurHeure.creneau(pour: date(1, 0), coucher: 21) == .tardNuit)
    }

    // MARK: - Ouverture au démarrage

    @Test func ouvertureAuDemarrageAvecValidationDeMacOS() {
        let lanceur = LanceurFactice()
        lanceur.etatApresActivation = .aValider
        let m = modele(stockageNeuf(), lanceur: lanceur)
        #expect(m.lancement == .inactif)
        m.ouvrirAuDemarrage(true)
        #expect(m.lancement == .aValider)
        #expect(m.lancement.message?.contains("Ouverture") == true)
        m.ouvrirAuDemarrage(false)
        #expect(m.lancement == .inactif)
    }

    @Test func ouvertureAuDemarrageRefuseeDonneUnMessage() {
        struct Refus: Error {}
        let lanceur = LanceurFactice()
        lanceur.erreur = Refus()
        let m = modele(stockageNeuf(), lanceur: lanceur)
        m.ouvrirAuDemarrage(true)
        guard case .impossible = m.lancement else {
            Issue.record("attendu .impossible, obtenu \(m.lancement)")
            return
        }
        #expect(m.lancement.message != nil)
    }

    @Test func jamaisActiveeDansApplicationsNEstPasUneErreur() {
        let etat = { LanceurSMAppService.etat(pour: .notFound, emplacement: URL(fileURLWithPath: $0)) }
        #expect(etat("/Applications/PokeMac.app") == .inactif)
        #expect(etat("/Volumes/PokéMac/PokeMac.app") != .inactif)
        // Une app téléchargée mais pas déplacée est ouverte par macOS depuis une copie temporaire.
        #expect(etat("/private/var/folders/ab/AppTranslocation/CD/d/PokeMac.app").message?.contains("Applications") == true)
    }
}
