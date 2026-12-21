import Foundation
import Testing

/// B5 : espèces, stades et objets.
@Suite("Espèces, stades, objets (B5)")
struct ProgressionTests {
    typealias T = MemoireTests

    /// `minutes` d'usage réel à partir de `debut` (Mac éveillé, app active, pas inactif).
    static func vivre(_ m: Memoire, _ h: T.Horloge, depuis debut: Date, minutes: Int) {
        h.maintenant = debut
        m.recevoir(.appActive(categorie: .code))
        T.avancer(minutes: minutes, m, h)
    }

    static func ouvrirAvecCreature(_ base: T.Base, _ h: T.Horloge, _ espece: Espece = .codeur) throws -> Memoire {
        let m = try T.ouvrir(base, h)
        m.creerProfil(espece: espece, teinte: .bleu, nom: "Bit")
        return m
    }

    // MARK: Espèces

    @Test func chaqueEspeceASesCurseursDeDepart() throws {
        #expect(Set(ReglagesEvolution.curseursDepart.keys) == Set(Espece.allCases))
        let m = try Memoire(enMemoire: true)
        for espece in Espece.allCases {
            let p = m.creerProfil(espece: espece, teinte: .gris, nom: "x")
            #expect(p.curseurs == ReglagesEvolution.curseursDepart[espece])
        }
        #expect(ReglagesEvolution.curseursDepart[.gamer]!.energie > ReglagesEvolution.curseursDepart[.lecteur]!.energie)
        #expect(ReglagesEvolution.curseursDepart[.bavard]!.sociabilite > ReglagesEvolution.curseursDepart[.codeur]!.sociabilite)
    }

    // MARK: Stades

    @Test func septJoursActifsDonnentLeStadeJeune() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try Self.ouvrirAvecCreature(base, h)
        for jour in 1...6 { Self.vivre(m, h, depuis: T.date(jour, 10), minutes: 31) }
        #expect(m.profil?.joursActifs == 6)
        #expect(m.profil?.stade == .bebe)
        Self.vivre(m, h, depuis: T.date(7, 10), minutes: 29)
        #expect(m.profil?.stade == .bebe)                    // 29 min : le 7ᵉ jour n'est pas encore actif
        T.avancer(minutes: 1, m, h)
        let p = try #require(m.profil)
        #expect(p.joursActifs == 7 && p.stade == .jeune)
        #expect(p.souvenirs.contains { $0.texte == "Bit est maintenant Jeune !" })
        // Relu après relance, à l'identique.
        #expect(try T.ouvrir(base, h).profil == p)
    }

    @Test func elleNeRegressePasEtNeSauteQuAuxSeuils() {
        #expect(Progression.stade(joursActifs: 0, actuel: .bebe) == .bebe)
        #expect(Progression.stade(joursActifs: 6, actuel: .bebe) == .bebe)
        #expect(Progression.stade(joursActifs: 7, actuel: .bebe) == .jeune)
        #expect(Progression.stade(joursActifs: 500, actuel: .bebe) == .ancienne)   // Ancienne : 180 jours (V3)
        #expect(Progression.stade(joursActifs: 2, actuel: .jeune) == .jeune)    // jamais en arrière
    }

    // MARK: Objets gagnés

    @Test func troisNuitsDonnentLeBonnetEnregistreEtPorte() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try Self.ouvrirAvecCreature(base, h)
        Self.vivre(m, h, depuis: T.date(2, 0, 30), minutes: 10)
        Self.vivre(m, h, depuis: T.date(3, 1, 0), minutes: 10)
        #expect(m.profil?.objetsGagnes == [])
        Self.vivre(m, h, depuis: T.date(5, 23, 50), minutes: 20)  // finit à 0 h 10 : la partie après minuit compte
        let p = try #require(m.profil)
        #expect(p.objetsGagnes == [.bonnetDeNuit])
        #expect(p.objetsPortes == [.bonnetDeNuit])
        #expect(p.souvenirs.last?.texte == "Bit a gagné un bonnet de nuit.")
        let relu = try #require(try T.ouvrir(base, h).profil)
        #expect(relu == p)
    }

    @Test func troisMatinsDonnentLesLunettes() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try Self.ouvrirAvecCreature(base, h)
        for jour in 2...4 { Self.vivre(m, h, depuis: T.date(jour, 6, 0), minutes: 6) }
        #expect(m.profil?.objetsGagnes == [.lunettesDeSoleil])
        #expect(m.profil?.objetsPortes == [.lunettesDeSoleil])
    }

    @Test func unMacInactifLaNuitNeCompteRien() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try Self.ouvrirAvecCreature(base, h)
        for jour in 2...4 {
            h.maintenant = T.date(jour, 1)
            m.recevoir(.appActive(categorie: .code))
            m.recevoir(.inactivite(secondes: 120))
            T.avancer(minutes: 60, m, h)
            m.recevoir(.retourUtilisateur(apresLongueAbsence: false))
        }
        #expect(m.profil?.objetsGagnes == [])
    }

    @Test func lesNuitsAvantLaNaissanceNeComptentPas() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try T.ouvrir(base, h)
        for jour in 1...3 { Self.vivre(m, h, depuis: T.date(jour, 1), minutes: 10) }
        h.maintenant = T.date(4, 9)
        m.creerProfil(espece: .reveur, teinte: .rose, nom: "Moka")
        m.compter(enregistrer: true)
        #expect(m.profil?.objetsGagnes == [])
    }

    @Test func septJoursDAffileeDonnentLEcharpeMaisPasAvecUnTrou() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try Self.ouvrirAvecCreature(base, h)
        for jour in [1, 2, 3, 5, 6, 7, 8] { Self.vivre(m, h, depuis: T.date(jour, 10), minutes: 30) }
        #expect(m.profil?.stade == .jeune)                     // 7 jours actifs
        #expect(m.profil?.objetsGagnes == [])                  // mais pas d'affilée
        for jour in 9...11 { Self.vivre(m, h, depuis: T.date(jour, 10), minutes: 30) }
        let p = try #require(m.profil)                         // du 5 au 11 : 7 jours d'affilée
        #expect(p.objetsGagnes == [.echarpe])
        #expect(p.objetsPortes == [.echarpe])
        #expect(try T.ouvrir(base, h).profil == p)
    }

    @Test func badgeEtBallonAttendentLaV2() {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = .gmt
        let annee = (0..<400).map { JourVecu(jour: Date(timeIntervalSince1970: Double($0) * 86400), actif: true,
                                             secondesNuit: 3600, secondesMatinTot: 3600) }
        let merites = Progression.objetsMerites(annee, calendrier: cal)
        #expect(merites == [.bonnetDeNuit, .lunettesDeSoleil, .echarpe])
    }

    // MARK: Objets portés

    @Test func unObjetDeTeteEtUnAccessoireAuStadeJeune() {
        var p = Naissance.profil(espece: .codeur, nom: "Bit", teinte: .bleu, brillante: false, le: Date())
        p.stade = .jeune
        p.objetsGagnes = [.bonnetDeNuit, .lunettesDeSoleil, .echarpe]
        Progression.enfilerSiPlaceLibre(.lunettesDeSoleil, dans: &p)
        Progression.enfilerSiPlaceLibre(.echarpe, dans: &p)       // place d'accessoire prise : elle garde les lunettes
        Progression.enfilerSiPlaceLibre(.bonnetDeNuit, dans: &p)  // la tête est libre
        #expect(p.objetsPortes == [.lunettesDeSoleil, .bonnetDeNuit])
        #expect(Progression.porter(.echarpe, dans: &p))           // choix explicite : l'écharpe remplace les lunettes
        #expect(p.objetsPortes == [.bonnetDeNuit, .echarpe])
        #expect(!Progression.porter(.ballon, dans: &p))           // pas gagné
        #expect(Progression.tenueValide([.lunettesDeSoleil, .echarpe], gagnes: p.objetsGagnes, stade: .adulte))
        #expect(!Progression.tenueValide([.lunettesDeSoleil, .echarpe], gagnes: p.objetsGagnes, stade: .jeune))
    }

    @Test func porterEtRetirerSontEnregistres() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try Self.ouvrirAvecCreature(base, h)
        for jour in 2...4 { Self.vivre(m, h, depuis: T.date(jour, 6), minutes: 6) }   // lunettes
        for jour in 5...7 { Self.vivre(m, h, depuis: T.date(jour, 1), minutes: 6) }   // bonnet
        #expect(m.profil?.objetsPortes == [.lunettesDeSoleil, .bonnetDeNuit])
        m.retirer(.lunettesDeSoleil)
        #expect(!m.porter(.echarpe))
        let p = try #require(try T.ouvrir(base, h).profil)
        #expect(p.objetsPortes == [.bonnetDeNuit])
        #expect(p.objetsGagnes == [.lunettesDeSoleil, .bonnetDeNuit])
    }
}
