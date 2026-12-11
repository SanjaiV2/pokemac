import Foundation
import Testing

/// B6 : la fiche (contenu, objets portés, rafraîchissement par `surChangement`).
@Suite("Fiche (B6)")
struct FicheTests {
    typealias T = MemoireTests

    static func profil() -> ProfilCreature {
        var p = Naissance.profil(espece: .lecteur, nom: "Plume", teinte: .vert, brillante: true, le: T.date(1, 9))
        p.curseurs = Personnalite(energie: 75, calin: 10, sociabilite: 40)
        p.stade = .jeune
        p.joursActifs = 9
        p.objetsGagnes = [.lunettesDeSoleil, .bonnetDeNuit]
        p.objetsPortes = [.bonnetDeNuit]
        p.souvenirs = [Souvenir(date: T.date(2, 9), texte: "ancien"), Souvenir(date: T.date(8, 9), texte: "récent")]
        return p
    }

    /// Une mémoire avec une créature qui a gagné lunettes (3 matins) puis bonnet (3 nuits), stade Jeune.
    static func memoireAvecObjets(_ base: T.Base, _ h: T.Horloge) throws -> Memoire {
        let m = try ProgressionTests.ouvrirAvecCreature(base, h)
        for jour in 2...4 { ProgressionTests.vivre(m, h, depuis: T.date(jour, 6), minutes: 6) }
        for jour in 5...7 { ProgressionTests.vivre(m, h, depuis: T.date(jour, 1), minutes: 6) }
        return m
    }

    // MARK: Contenu

    @Test func leContenuReprendLeProfil() {
        let c = ContenuFiche(Self.profil())
        #expect(c.nom == "Plume" && c.espece == .lecteur && c.teinte == .vert && c.brillante)
        #expect(c.stade == "Jeune" && c.joursActifs == 9 && c.anniversaire == T.date(1, 9))
        #expect(c.curseurs.map(\.nom) == ["Énergie", "Sociabilité", "Câlin"])
        #expect(c.curseurs.map(\.valeur) == [75, 40, 10])
        #expect(c.curseurs.map(\.phrase) == ["Plume déborde d'énergie.", "Plume aime bien la compagnie.",
                                             "Plume préfère son indépendance."])
        #expect(c.souvenirs.map(\.texte) == ["récent", "ancien"])          // du plus récent au plus ancien
        var memeInstant = Self.profil()
        memeInstant.souvenirs = ["a", "b", "c"].map { Souvenir(date: T.date(3, 9), texte: $0) }
        #expect(ContenuFiche(memeInstant).souvenirs.map(\.texte) == ["c", "b", "a"])
    }

    @Test func lesCinqObjetsAvecEmplacementConditionEtEtat() {
        let c = ContenuFiche(Self.profil())
        #expect(c.objets.map(\.objet) == Objet.allCases)
        let bonnet = c.objets[0], lunettes = c.objets[1], echarpe = c.objets[2]
        #expect(bonnet.emplacement == .tete && bonnet.gagne && bonnet.porte)
        #expect(lunettes.emplacement == .accessoire && lunettes.gagne && !lunettes.porte)
        #expect(echarpe.emplacement == .accessoire && !echarpe.gagne && !echarpe.porte)
        #expect(bonnet.condition.contains("\(ReglagesEvolution.nuitsPourBonnet) nuits"))
        #expect(echarpe.condition.contains("\(ReglagesEvolution.joursDAffileePourEcharpe) jours actifs"))
        #expect(c.objets.allSatisfy { !$0.condition.isEmpty })
    }

    @Test func aucuneAppNEstNommee() {
        let c = ContenuFiche(Self.profil())
        let textes = [c.nom, c.stade] + c.curseurs.map(\.phrase) + c.objets.flatMap { [$0.nom, $0.condition] }
            + c.souvenirs.map(\.texte)
        let apps = ["Safari", "Xcode", "Finder", "Chrome", "Slack", "Discord", "Spotify", "Terminal", "com."]
        #expect(!textes.contains { t in apps.contains { t.contains($0) } })
    }

    // MARK: Porter / retirer

    @Test func porterRemplaceLObjetDuMemeEmplacement() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try Self.memoireAvecObjets(base, h)
        let fiche = ModeleFiche(memoire: m)
        #expect(m.profil?.objetsPortes == [.lunettesDeSoleil, .bonnetDeNuit])
        fiche.retirer(.lunettesDeSoleil)
        #expect(fiche.contenu?.objets[1].porte == false)
        fiche.retirer(.bonnetDeNuit)
        #expect(m.profil?.objetsPortes == [])
        fiche.porter(.bonnetDeNuit)
        fiche.porter(.lunettesDeSoleil)
        #expect(m.profil?.objetsPortes == [.bonnetDeNuit, .lunettesDeSoleil])   // tête + accessoire
        #expect(try T.ouvrir(base, h).profil?.objetsPortes == [.bonnetDeNuit, .lunettesDeSoleil])
    }

    @Test func unObjetNonGagneNePeutPasEtrePorte() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try Self.memoireAvecObjets(base, h)
        let avant = m.profil
        #expect(!m.porter(.echarpe))
        #expect(!m.porter(.ballon))
        #expect(m.profil == avant)
    }

    @Test func emplacementsSelonLeStade() {
        var p = Self.profil()
        p.objetsGagnes = [.bonnetDeNuit, .lunettesDeSoleil, .echarpe]
        p.objetsPortes = [.lunettesDeSoleil]
        #expect(Progression.porter(.echarpe, dans: &p))
        #expect(p.objetsPortes == [.echarpe])                          // Jeune : 1 accessoire, il remplace
        p.stade = .adulte
        #expect(Progression.porter(.lunettesDeSoleil, dans: &p))
        #expect(p.objetsPortes == [.echarpe, .lunettesDeSoleil])       // Adulte : 2 accessoires
        #expect(Progression.porter(.bonnetDeNuit, dans: &p))
        #expect(p.objetsPortes.count == 3)
        #expect(Progression.tenueValide(p.objetsPortes, gagnes: p.objetsGagnes, stade: .adulte))
    }

    // MARK: Rappel surChangement

    @Test func leRappelSuitChaqueChangementDuProfil() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try T.ouvrir(base, h)
        var recus: [ProfilCreature] = []
        m.surChangement = { recus.append($0) }

        m.creerProfil(espece: .gamer, teinte: .jaune, nom: "Pixel")
        #expect(recus.last?.nom == "Pixel")                           // naissance

        let n = recus.count
        m.compter(enregistrer: true)                                   // rien ne change : pas d'appel
        #expect(recus.count == n)

        m.ajouterSouvenir("premier souvenir")
        #expect(recus.last?.souvenirs.last?.texte == "premier souvenir")

        ProgressionTests.vivre(m, h, depuis: T.date(1, 10), minutes: 30)  // jour actif
        #expect(recus.last?.joursActifs == 1)

        for jour in 2...4 { ProgressionTests.vivre(m, h, depuis: T.date(jour, 6), minutes: 6) }
        #expect(recus.last?.objetsGagnes == [.lunettesDeSoleil])       // objet gagné
        m.retirer(.lunettesDeSoleil)
        #expect(recus.last?.objetsPortes == [])                        // objet retiré
        m.porter(.lunettesDeSoleil)
        #expect(recus.last?.objetsPortes == [.lunettesDeSoleil])       // objet porté
        #expect(recus.last == m.profil)
    }

    @Test func leRappelSignaleLePassageAuStadeJeune() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try ProgressionTests.ouvrirAvecCreature(base, h)
        var stades: [Stade] = []
        m.surChangement = { stades.append($0.stade) }
        for jour in 1...7 { ProgressionTests.vivre(m, h, depuis: T.date(jour, 10), minutes: 30) }
        #expect(stades.first == .bebe && stades.last == .jeune)
    }

    @Test func laFicheSeRafraichitParLeRappel() throws {
        let base = T.Base(), h = T.Horloge(T.date(1, 9))
        let m = try ProgressionTests.ouvrirAvecCreature(base, h)
        let fiche = ModeleFiche(memoire: m)
        m.surChangement = { fiche.mettreAJour($0) }                    // comme dans App/
        #expect(fiche.contenu?.joursActifs == 0)
        ProgressionTests.vivre(m, h, depuis: T.date(1, 10), minutes: 30)
        #expect(fiche.contenu?.joursActifs == 1)
        m.ajouterSouvenir("vu dans la fiche")
        #expect(fiche.contenu?.souvenirs.first?.texte == "vu dans la fiche")
    }

    @Test func sansCreatureLaFicheEstVide() throws {
        let m = try Memoire(enMemoire: true)
        #expect(ModeleFiche(memoire: m).contenu == nil)
        #expect(ModeleFiche(memoire: nil).contenu == nil)
    }
}
