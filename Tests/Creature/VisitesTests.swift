import CoreGraphics
import Foundation
import Testing
import UniformTypeIdentifiers

private func ami(_ pseudo: String) -> Ami {
    Ami(id: UUID(), pseudo: pseudo,
        creature: CreatureAmie(nom: "Pixel", espece: .reveur, couleur: Couleur(teinte: .bleu, brillante: false), stade: .jeune, objetsPortes: []),
        presence: .enLigne, statut: nil, vuLe: nil)
}

private func mot(de ami: Ami) -> Message {
    Message(id: UUID(), expediteur: ami, texte: "Coucou", papier: .lettre, emoji: nil, envoyeLe: Date())
}

struct VisitesTests {
    @Test func uneSceneALaFoisDansLOrdre() {
        let sanjai = ami("Sanjai"), lina = ami("Lina")
        var file = FileDeScenes()
        file.ajouter(.mots([mot(de: sanjai)]), a: 0)
        file.ajouter(.tocToc(lina), a: 1)
        let premiere = file.suivante(a: 2), seconde = file.suivante(a: 2), rien = file.suivante(a: 2)
        #expect(premiere?.ami == sanjai)
        #expect(seconde == .tocToc(lina))
        #expect(rien == nil)
    }

    @Test func plusieursMotsDUnAmiEnUneVisite() {
        let sanjai = ami("Sanjai"), lina = ami("Lina")
        let (un, deux, trois) = (mot(de: sanjai), mot(de: lina), mot(de: sanjai))
        var file = FileDeScenes()
        for m in [un, deux, trois] { file.ajouter(.mots([m]), a: 0) }
        let premiere = file.suivante(a: 1), seconde = file.suivante(a: 1), rien = file.suivante(a: 1)
        #expect(premiere == .mots([un, trois]))
        #expect(seconde == .mots([deux]))
        #expect(rien == nil)
    }

    @Test func uneDemandeDAmiNEstJamaisPerdue() {
        let (lea, max) = (DemandesSansReponse.Demande(id: UUID(), pseudo: "Léa"), DemandesSansReponse.Demande(id: UUID(), pseudo: "Max"))
        var demandes = DemandesSansReponse()
        demandes.ajouter(lea)
        demandes.ajouter(lea)
        // Cachée en réunion : on ne demande rien à `demandes`, la question attend.
        #expect(demandes.aPoser(a: 5000) == [lea])
        #expect(demandes.aPoser(a: 5001) == [])
        // Elle se cache avant la réponse : la question revient avec elle.
        demandes.reposer([lea.id])
        #expect(demandes.aPoser(a: 5010) == [lea])
        demandes.ajouter(max)
        #expect(demandes.aPoser(a: 5011) == [max])
        // Sans réponse : un rappel plus tard, sauf pour celle qui est réglée.
        demandes.retirer(max.id)
        #expect(demandes.aPoser(a: 5010 + ReglagesVisites.rappelDemandeAmi) == [lea])
        demandes.retirer(lea.id)
        #expect(demandes.estVide)
    }

    @Test func tocTocPerimeOuEnDouble() {
        let sanjai = ami("Sanjai")
        var file = FileDeScenes()
        file.ajouter(.tocToc(sanjai), a: 0)
        file.ajouter(.tocToc(sanjai), a: 1)
        let premier = file.suivante(a: 2), double = file.suivante(a: 2)
        #expect(premier == .tocToc(sanjai))
        #expect(double == nil)
        file.ajouter(.tocToc(sanjai), a: 10)
        let vieux = file.suivante(a: 10 + ReglagesVisites.peremptionTocToc + 1)
        #expect(vieux == nil)
    }

    @Test func nePasDerangerGardeLesMotsSeulement() {
        let m = mot(de: ami("Sanjai"))
        var file = FileDeScenes()
        file.ajouter(.tocToc(ami("Lina")), a: 0)
        file.ajouter(.mots([m]), a: 0)
        let mots = file.vider()
        #expect(mots == [m])
        #expect(file.estVide)
    }

    @Test(arguments: [0, 40, 300, 755, 1200, 1480, 1512] as [CGFloat])
    func elleEntreParLeBordLePlusProcheEtResteALEcran(souris: CGFloat) {
        let t = Trajet(ecran: 0...1512, souris: souris)
        #expect(t.depart < 0 || t.depart > 1512)
        #expect(t.arret >= 50 && t.arret <= 1462)
        #expect(abs(t.arret - souris) >= 60)          // jamais sous la souris
        #expect(t.versLaDroite == (souris <= 756))
        #expect(t.duree <= ReglagesVisites.dureeEntreeMax + 0.001)
        #expect(t.entree(a: 0) == t.depart && t.entree(a: 99) == t.arret && t.sortie(a: 99) == t.depart)
    }

    @Test func pileDeCourrier() {
        let sanjai = ami("Sanjai"), lina = ami("Lina"), tom = ami("Tom")
        let (a, b, c) = (mot(de: sanjai), mot(de: lina), mot(de: tom))
        var pile = PileDeCourrier()
        #expect(pile.estVide)
        pile.poser(a); pile.poser(a)
        #expect(pile.mots.count == 1)
        #expect(PileDeCourrier.titre([a]) == "Un mot de Sanjai")
        #expect(PileDeCourrier.titre([a, b]) == "2 mots de Sanjai et Lina")
        #expect(PileDeCourrier.titre([a, b, c]) == "3 mots de 3 amis")
        pile.poser(b)
        pile.poserDevant([c, a])
        #expect(pile.mots == [c, a, b])                // déjà là : pas en double
        pile.retirer(c.id)
        pile.retirer(de: sanjai.id)
        #expect(pile.suivant == b)
        pile.retirer(b.id)
        #expect(pile.estVide)
    }

    @Test func retourDeLivraison() {
        let b = Brouillon(id: UUID(), destinataire: UUID(), texte: "Coucou", papier: .avion, emoji: nil)
        var s = SuiviLivraison(brouillon: b, pseudo: "Sanjai", partieA: 100)
        #expect(!s.doitRevenir(a: 101))
        s.recevoir(.enRoute)
        #expect(!s.doitRevenir(a: 106))                // elle attend « livré »
        s.recevoir(.livre)
        #expect(!s.doitRevenir(a: 101))                // pas avant quelques secondes dehors
        #expect(s.doitRevenir(a: 104))
        #expect(s.nouvelle == "Donné à Sanjai !")
        s.recevoir(.echec("Pas de connexion."))
        #expect(s.ratee && s.nouvelle == "Pas de connexion.")
        s.recevoir(.attendLeReseau)
        #expect(!s.ratee && s.doitRevenir(a: 104) && s.nouvelle.contains("Je garde ton mot"))
        let sansNouvelles = SuiviLivraison(brouillon: b, pseudo: "Sanjai", partieA: 0)
        #expect(sansNouvelles.doitRevenir(a: ReglagesVisites.absenceLivraisonMax))
    }

    @Test func chaquePetitObjetEstUnRectangleAuxTeintesConnues() {
        for objet in PetitObjet.allCases {
            #expect(objet.motif.allSatisfy { $0.count == objet.taille.0 }, "\(objet)")
            #expect(objet.motif.joined().allSatisfy { $0 == " " || PetitObjet.teintes[$0] != nil }, "\(objet)")
        }
    }

    @Test func elleJugeUnFichierSurSonTypeEtSaTaille() {
        #expect(FichierDepose(type: .mp3, taille: 4_000_000).reaction == .danse)
        #expect(FichierDepose(type: .png, taille: 10).reaction == .admire)
        #expect(FichierDepose(type: .pdf, taille: 10).reaction == .curieuse)
        #expect(FichierDepose(type: nil, taille: 10).reaction == .curieuse)
        // Trop lourd : peu importe ce que c'est.
        #expect(FichierDepose(type: .movie, taille: ReglagesVisites.tailleFichierLourd).reaction == .ecrasee)
    }

    @Test func lesCartesPostalesParlentBienFrancais() {
        #expect(Destination.allCases.map(\.depuis) == [
            "de la forêt", "de la plage", "de la montagne", "de la ville, la nuit",
            "du désert", "du fond de l'océan", "des aurores boréales", "de la Lune",
        ])
    }

    @Test func linviteeLaisseDeLaPlaceALaCreatureDeLaMaison() {
        for souris in stride(from: CGFloat(0), through: 1512, by: 108) {
            for hote in stride(from: CGFloat(30), through: 1482, by: 121) {
                let t = Trajet(ecran: 0...1512, souris: souris, hote: hote)
                #expect(abs(t.arret - hote) >= ReglagesVisites.distanceHote - 70, "souris \(souris), hôte \(hote)")
                #expect((100...1412).contains(t.arret))
            }
        }
    }
}

struct MarcheInviteeTests {
    @Test func elleEntreEtResteDansLEcran() {
        var hasard = SystemRandomNumberGenerator()
        var marche = MarcheInvitee(depart: -0.05, maintenant: 0)
        #expect(marche.etat.x == 0 && marche.etat.sens == 1 && marche.etat.anim == "marche")
        var t = 0.0
        for _ in 0..<6000 {
            t += 0.05
            marche.avancer(dt: 0.05, maintenant: t, vitesse: 0.08, hote: 0.5, ecart: 0.1, hasard: &hasard)
            #expect((-0.06...1.0).contains(marche.x))
        }
    }

    @Test func elleLaisseDeLaPlaceALHote() {
        var hasard = SystemRandomNumberGenerator()
        for _ in 0..<200 {
            let but = MarcheInvitee.choisir(depuis: 0.3, hote: 0.5, ecart: 0.12, hasard: &hasard)
            #expect((0.08...0.92).contains(but))
            #expect(abs(but - 0.5) >= 0.12 || abs(but - 0.3) <= 0.12)
        }
    }

    @Test func elleSArreteEtRepart() {
        var hasard = SystemRandomNumberGenerator()
        var marche = MarcheInvitee(depart: 0.4, maintenant: 0)
        var etats: Set<String> = []
        var t = 0.0
        for _ in 0..<2000 {
            t += 0.05
            marche.avancer(dt: 0.05, maintenant: t, vitesse: 0.1, hote: nil, ecart: 0.1, hasard: &hasard)
            etats.insert(marche.etat.anim)
        }
        #expect(etats == ["marche", "repos"])
    }
}

struct ActiviteCommuneTests {
    @Test func chaqueInteractionALeSien() {
        #expect(ActiviteCommune.allCases.count == 9)
        for i in ActiviteCommune.allCases {
            #expect(ActiviteCommune(anim: i.rawValue) == i)
            #expect(i.duree > 0 && !i.poses.isEmpty && !i.emoji.isEmpty && !i.titre.isEmpty)
        }
        #expect(ActiviteCommune(anim: "marche") == nil && ActiviteCommune(anim: "repos") == nil)
        // Ce qui voyage doit passer le contrôle du serveur : lettres et chiffres, 20 au plus.
        #expect(ActiviteCommune.allCases.allSatisfy { $0.rawValue.count <= 20 && $0.rawValue.allSatisfy { $0.isLetter || $0.isNumber } })
    }

    @Test func laDureeDeLEnonce() {
        #expect(ActiviteCommune.coucou.duree == 2 && ActiviteCommune.calin.duree == 3 && ActiviteCommune.danse.duree == 10 && ActiviteCommune.cadeau.duree == 3)
    }

    @Test func elleVaALHotePuisFaitSonCalin() {
        var hasard = SystemRandomNumberGenerator()
        var marche = MarcheInvitee(depart: 0.2, maintenant: 0)
        marche.jouer(.calin, maintenant: 0, hote: 0.6)
        var t = 0.0, vue: Set<String> = []
        while t < 2.9 {
            t += 0.05
            marche.avancer(dt: 0.05, maintenant: t, vitesse: 0.5, hote: 0.6, ecart: 0.1, hasard: &hasard)
            vue.insert(marche.etat.anim)
        }
        #expect(vue.contains("calin"))
        #expect(abs(marche.x - 0.555) < 0.01)
        // Elle reste là tant que ça dure, puis elle reprend sa promenade.
        for _ in 0..<40 { t += 0.05; marche.avancer(dt: 0.05, maintenant: t, vitesse: 0.5, hote: 0.6, ecart: 0.1, hasard: &hasard) }
        #expect(marche.interaction == nil)
    }

    @Test func laDanseResteSurPlace() {
        var hasard = SystemRandomNumberGenerator()
        var marche = MarcheInvitee(depart: 0.3, maintenant: 0)
        marche.jouer(.danse, maintenant: 0, hote: 0.6)
        var t = 0.0
        while t < 9 {
            t += 0.05
            marche.avancer(dt: 0.05, maintenant: t, vitesse: 0.5, hote: 0.6, ecart: 0.1, hasard: &hasard)
            #expect(marche.x == 0.3 && marche.etat.anim == "danse")
        }
    }
}
