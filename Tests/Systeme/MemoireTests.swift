import Foundation
import Testing

/// B4 : mémoire locale SwiftData, branchée sur l'accueil et la caresse.
@Suite("Mémoire (B4)")
struct MemoireTests {
    /// Une horloge qu'on fait avancer à la main.
    final class Horloge {
        var maintenant: Date
        init(_ d: Date) { maintenant = d }
    }

    static var calendrier: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Paris")!
        return c
    }

    static func date(_ jour: Int, _ heure: Int, _ minute: Int = 0) -> Date {
        calendrier.date(from: DateComponents(year: 2026, month: 12, day: jour, hour: heure, minute: minute))!
    }

    /// Un fichier de base neuf, effacé à la fin du test.
    final class Base {
        let dossier = FileManager.default.temporaryDirectory.appendingPathComponent("memoire-\(UUID().uuidString)")
        var fichier: URL { dossier.appendingPathComponent("test.store") }
        init() { try? FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true) }
        deinit { try? FileManager.default.removeItem(at: dossier) }
    }

    static func ouvrir(_ base: Base, _ h: Horloge, aleatoire: @escaping () -> Double = { 0.5 }) throws -> Memoire {
        try Memoire(url: base.fichier, horloge: { h.maintenant }, calendrier: calendrier, aleatoire: aleatoire)
    }

    static func avancer(minutes: Int, _ m: Memoire, _ h: Horloge) {
        for _ in 0..<minutes {
            h.maintenant += 60
            m.compter(enregistrer: true)
        }
    }

    // MARK: Création

    @Test func creationAvecLesCurseursDeLEspece() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        let m = try Self.ouvrir(base, h)
        #expect(m.profil == nil)
        let p = m.creerProfil(espece: .gamer, teinte: .violet, nom: "Pépin")
        #expect(p.curseurs == Personnalite(energie: 80, calin: 40, sociabilite: 60))
        #expect(p.curseurs != Personnalite(energie: 50, calin: 50, sociabilite: 50))
        #expect(p.anniversaire == h.maintenant && p.stade == .bebe && p.joursActifs == 0)
        #expect(p.objetsGagnes.isEmpty && p.souvenirs.isEmpty)
        #expect(m.profil == p)
    }

    // MARK: Rechargement après relance

    @Test func toutSeRelitApresRelance() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        do {
            let m = try Self.ouvrir(base, h)
            m.creerProfil(espece: .reveur, teinte: .bleu, nom: "Moka", brillante: true)
            var q = try #require(m.profil)
            q.objetsGagnes = [.bonnetDeNuit, .echarpe]
            q.objetsPortes = [.bonnetDeNuit]
            q.stade = .jeune
            m.enregistrer(q)
            for i in 1...12 { m.ajouterSouvenir("souvenir \(i)") }
        }
        let relu = try #require(try Self.ouvrir(base, h).profil)   // nouvelle ouverture du fichier
        #expect(relu.nom == "Moka" && relu.espece == .reveur)
        #expect(relu.couleur == Couleur(teinte: .bleu, brillante: true))
        #expect(relu.curseurs == EvolutionPersonnalite.initiale(pour: .reveur))
        #expect(relu.objetsGagnes == [.bonnetDeNuit, .echarpe] && relu.objetsPortes == [.bonnetDeNuit])
        #expect(relu.stade == .jeune)
        #expect(relu.souvenirs.count == 10)
        #expect(relu.souvenirs.first?.texte == "souvenir 3" && relu.souvenirs.last?.texte == "souvenir 12")
        #expect(relu.anniversaire == Self.date(10, 9))
    }

    @Test func effacerLeProfilRameneLAccueil() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        do {
            let m = try Self.ouvrir(base, h)
            m.creerProfil(espece: .lecteur, teinte: .vert, nom: "Plume")
            m.effacerProfil()
        }
        #expect(try Self.ouvrir(base, h).profil == nil)
    }

    @Test func uneCreatureDuStockageProvisoireEstReprise() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        let ancien = Naissance.profil(espece: .bavard, nom: "Bulle", teinte: .rose, brillante: true,
                                      le: Self.date(3, 14))
        do {
            let m = try Self.ouvrir(base, h, aleatoire: { Issue.record("aucun tirage attendu"); return 0 })
            m.reprendre(ancien)
        }
        let p = try #require(try Self.ouvrir(base, h).profil)
        #expect(p.espece == .bavard && p.nom == "Bulle" && p.couleur == Couleur(teinte: .rose, brillante: true))
        #expect(p.anniversaire == Self.date(3, 14))
        #expect(p.curseurs == EvolutionPersonnalite.initiale(pour: .bavard))
    }

    // MARK: Un seul tirage de brillante

    @Test func unSeulTirageDeBrillanteParNaissance() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        var tirages = 0
        let m = try Self.ouvrir(base, h, aleatoire: { tirages += 1; return 0.5 })
        m.creerProfil(espece: .codeur, teinte: .orange, nom: "Bit")
        #expect(tirages == 1)
        m.creerProfil(espece: .codeur, teinte: .orange, nom: "Bit", brillante: false)
        #expect(tirages == 1)   // choix imposé (reprise) : pas de tirage
    }

    @Test func laBrillanteSuitReglagesChanceBrillante() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        var valeur = 0.0
        let m = try Self.ouvrir(base, h, aleatoire: { valeur })
        valeur = Reglages.chanceBrillante - 0.0001
        #expect(m.creerProfil(espece: .gamer, teinte: .jaune, nom: "A").couleur.brillante)
        valeur = Reglages.chanceBrillante
        #expect(!m.creerProfil(espece: .gamer, teinte: .jaune, nom: "B").couleur.brillante)
    }

    @Test func brillanteEnvironUneFoisSur50AvecLeVraiHasard() throws {
        let m = try Memoire(enMemoire: true)
        let n = (0..<5000).filter { _ in m.creerProfil(espece: .bavard, teinte: .rose, nom: "x").couleur.brillante }.count
        #expect((40...170).contains(n))
    }

    // MARK: Caresse

    @Test func lesCaressesFontMonterLeCurseurCalin() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        let m = try Self.ouvrir(base, h)
        m.creerProfil(espece: .codeur, teinte: .bleu, nom: "Bit")
        let depart = try #require(m.profil).curseurs.calin
        m.recevoir(.appActive(categorie: .code))
        Self.avancer(minutes: 30, m, h)                     // jour actif
        for _ in 0..<10 { m.noterCaresse() }
        #expect(m.usage(le: h.maintenant).caresses == 10)
        h.maintenant = Self.date(11, 9)                      // le lendemain
        m.compter(enregistrer: true)
        #expect(m.profil?.curseurs.calin == depart + 2)
        // Relu après relance, et appliqué une seule fois.
        let m2 = try Self.ouvrir(base, h)
        m2.compter(enregistrer: true)
        #expect(m2.profil?.curseurs.calin == depart + 2)
    }

    @Test func sansCaresseUnJourActifLeCalinBaisse() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        let m = try Self.ouvrir(base, h)
        m.creerProfil(espece: .codeur, teinte: .bleu, nom: "Bit")
        let depart = try #require(m.profil).curseurs.calin
        m.recevoir(.appActive(categorie: .code))
        Self.avancer(minutes: 30, m, h)
        m.noterCaresse()
        h.maintenant = Self.date(11, 9)
        m.compter(enregistrer: true)
        #expect(m.profil?.curseurs.calin == depart)          // 1 caresse : ni +1 (dès 3) ni −1 (à 0)
    }

    // MARK: Jours actifs et curseurs

    @Test func unJourActifA30MinutesUneSeuleFois() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        let m = try Self.ouvrir(base, h)
        m.creerProfil(espece: .gamer, teinte: .violet, nom: "Pépin")
        m.recevoir(.appActive(categorie: .jeu))
        Self.avancer(minutes: 29, m, h)
        #expect(m.profil?.joursActifs == 0)
        Self.avancer(minutes: 1, m, h)
        #expect(m.profil?.joursActifs == 1)
        Self.avancer(minutes: 150, m, h)
        #expect(m.profil?.joursActifs == 1)
    }

    @Test func verrouillageEtVeilleNeComptentPas() throws {
        let base = Base(), h = Horloge(Self.date(10, 9))
        let m = try Self.ouvrir(base, h)
        m.recevoir(.appActive(categorie: .jeu))
        Self.avancer(minutes: 10, m, h)
        m.recevoir(.verrouillage); Self.avancer(minutes: 60, m, h); m.recevoir(.deverrouillage)
        m.recevoir(.inactivite(secondes: 120)); Self.avancer(minutes: 20, m, h)
        m.recevoir(.retourUtilisateur(apresLongueAbsence: false))
        m.recevoir(.veille); h.maintenant += 8 * 3600; m.recevoir(.reveil)
        let u = m.usage(le: Self.date(10, 12))
        #expect(u.secondesEveille == 30 * 60)
        #expect(u.secondesParCategorie == [.jeu: 10 * 60])
    }

    @Test func lesCurseursBougentDe2PointsAuPlus() {
        let fort = UsageJournee(secondesEveille: 36000, secondesParCategorie: [.jeu: 20000, .messages: 20000], caresses: 50)
        #expect(EvolutionPersonnalite.evoluer(Personnalite(energie: 99, calin: 50, sociabilite: 0), apres: fort)
                == Personnalite(energie: 100, calin: 52, sociabilite: 2))
        let vide = UsageJournee(secondesEveille: 1800, secondesParCategorie: [.code: 1800], caresses: 0)
        #expect(EvolutionPersonnalite.evoluer(Personnalite(energie: 0, calin: 1, sociabilite: 50), apres: vide)
                == Personnalite(energie: 0, calin: 0, sociabilite: 50))
    }
}
