import Foundation
import Testing

@Suite("Réseau : logique")
struct LogiqueReseauTests {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    static func profil(_ nom: String = "Pépin", stade: Stade = .jeune) -> ProfilCreature {
        var p = Naissance.profil(espece: .lecteur, nom: nom, teinte: .vert, brillante: true, le: Date(timeIntervalSince1970: 1_790_000_000))
        p.stade = stade
        p.joursActifs = 12
        p.objetsGagnes = [.echarpe, .bonnetDeNuit]
        p.objetsPortes = [.echarpe]
        return p
    }

    func ami(_ id: UUID = UUID(), _ presence: Presence = .enLigne) -> AmiEchange {
        AmiEchange(Ami(id: id, pseudo: "Sanjai", creature: CreatureEchangee(Self.profil()).creature, presence: presence, statut: nil, vuLe: nil))
    }

    func battement(amis: [AmiEchange] = [], messages: [MessageEchange] = [], signaux: [SignalEchange] = [],
                   demandes: [DemandeEchange] = []) -> Battement {
        Battement(moi: MonCompte(id: UUID(), code: "PEP-4K7", pseudo: "Hariz", statut: nil, fantome: false, secours: false),
                  amis: amis, demandes: demandes, messages: messages, signaux: signaux)
    }

    func mot(de ami: AmiEchange) -> MessageEchange {
        MessageEchange(Message(id: UUID(), expediteur: ami.ami, texte: "Salut", papier: .avion, emoji: nil, envoyeLe: t0))
    }

    // MARK: Arrivées

    @Test func boiteAuRetourPuisEnDirect() {
        var tri = TriDesArrivees()
        let a = ami()
        let (un, deux, trois) = (mot(de: a), mot(de: a), mot(de: a))
        #expect(tri.trier(battement(amis: [a], messages: [un, deux]), maintenant: t0)
            == [.amis([a.ami]), .boiteAuxLettres([un.message, deux.message])])
        // Pas encore lus : le serveur les renvoie, la créature ne les rapporte pas deux fois.
        #expect(tri.trier(battement(amis: [a], messages: [un, deux, trois]), maintenant: t0) == [.message(trois.message)])
        #expect(tri.messagesAConfirmer == [un.id, deux.id, trois.id])
        tri.confirmer(signaux: [], messages: [un.id, deux.id])
        #expect(tri.messagesAConfirmer == [trois.id])
        tri.partir()
        let quatre = mot(de: a)
        #expect(tri.trier(battement(amis: [a], messages: [quatre]), maintenant: t0) == [.boiteAuxLettres([quatre.message])])
    }

    @Test func unSignalNeSertQuUneFois() {
        var tri = TriDesArrivees()
        let a = ami()
        let s = SignalEchange(id: 7, type: "toctoc", de: a, donnees: .init())
        #expect(tri.trier(battement(signaux: [s]), maintenant: t0) == [.tocToc(de: a.ami)])
        #expect(tri.trier(battement(signaux: [s]), maintenant: t0).isEmpty)
        #expect(tri.signauxAConfirmer == [7])
        let inconnu = SignalEchange(id: 8, type: "version-future", de: a, donnees: .init())
        #expect(tri.trier(battement(signaux: [inconnu]), maintenant: t0).isEmpty)
        #expect(tri.signauxAConfirmer.contains(8))
    }

    @Test func unAmiArrive() {
        var tri = TriDesArrivees()
        let id = UUID()
        let (la, parti) = (ami(id, .enLigne), ami(id, .horsLigne))
        // Déjà là quand on arrive : rien à annoncer.
        #expect(tri.trier(battement(amis: [la]), maintenant: t0) == [.amis([la.ami])])
        _ = tri.trier(battement(amis: [parti]), maintenant: t0)
        #expect(tri.trier(battement(amis: [la]), maintenant: t0).contains(.amiConnecte(la.ami)))
        // Le Wi-Fi coupe et revient : pas deux annonces de suite.
        _ = tri.trier(battement(amis: [parti]), maintenant: t0.addingTimeInterval(60))
        #expect(!tri.trier(battement(amis: [la]), maintenant: t0.addingTimeInterval(120)).contains(.amiConnecte(la.ami)))
        _ = tri.trier(battement(amis: [parti]), maintenant: t0.addingTimeInterval(700))
        #expect(tri.trier(battement(amis: [la]), maintenant: t0.addingTimeInterval(800)).contains(.amiConnecte(la.ami)))
    }

    @Test func uneDemandeRevientSiElleEstRefaite() {
        var tri = TriDesArrivees()
        let d = DemandeEchange(id: UUID(), pseudo: "Léa", creature: CreatureEchangee(Self.profil()))
        #expect(tri.trier(battement(demandes: [d]), maintenant: t0) == [.demandeAmi(id: d.id, pseudo: "Léa")])
        #expect(tri.trier(battement(demandes: [d]), maintenant: t0).isEmpty)
        #expect(tri.trier(battement(), maintenant: t0) == [.demandeAmiFinie(id: d.id)])
        #expect(tri.trier(battement(demandes: [d]), maintenant: t0) == [.demandeAmi(id: d.id, pseudo: "Léa")])
    }

    // MARK: Présence

    @Test func presence() {
        var s = SuiviPresence()
        #expect(s.presence == .enLigne)
        s.recevoir(.inactivite(secondes: 300))
        #expect(s.presence == .enLigne)
        s.recevoir(.inactivite(secondes: 600))
        #expect(s.presence == .absent)
        s.recevoir(.reunion(actif: true))
        #expect(s.presence == .nePasDeranger)
        // Verrouillé puis en veille : réveiller le Mac ne suffit pas, il faut ouvrir la session.
        s.recevoir(.verrouillage)
        s.recevoir(.veille)
        s.recevoir(.reveil)
        #expect(s.presence == .horsLigne)
        s.recevoir(.deverrouillage)
        s.recevoir(.reunion(actif: false))
        s.recevoir(.retourUtilisateur(apresLongueAbsence: false))
        #expect(s.presence == .enLigne)
    }

    // MARK: Voyages, récap, santé, clavier, météo

    @Test func voyageSelonLAbsence() {
        var h = Hasard(graine: 4)
        #expect(SuiviVoyage.destination(absence: 7.9 * 3600, derniere: nil, hasard: &h) == nil)
        var vues: Set<Destination> = []
        for _ in 0..<300 {
            let proche = SuiviVoyage.destination(absence: 8 * 3600, derniere: .plage, hasard: &h)
            #expect([.foret, .montagne, .ville].contains(proche))
            if let d = SuiviVoyage.destination(absence: 30 * 3600, derniere: nil, hasard: &h) { vues.insert(d) }
        }
        #expect(vues == Set(Destination.allCases))
    }

    @Test func recapDuDimancheSoir() {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Paris")!
        func date(_ jour: Int, _ heure: Int) -> Date { c.date(from: DateComponents(year: 2026, month: 12, day: jour, hour: heure))! }
        #expect(!Recap.estPret(maintenant: date(20, 17), dernier: nil, calendrier: c))
        #expect(Recap.estPret(maintenant: date(20, 18), dernier: nil, calendrier: c))
        #expect(Recap.estPret(maintenant: date(20, 18), dernier: date(13, 19), calendrier: c))
        #expect(!Recap.estPret(maintenant: date(20, 21), dernier: date(20, 18), calendrier: c))
        #expect(!Recap.estPret(maintenant: date(21, 19), dernier: nil, calendrier: c))
        // Mac éteint dimanche soir : elle l'apporte le lendemain, une seule fois.
        #expect(Recap.estPret(maintenant: date(21, 9), dernier: date(13, 19), calendrier: c))
        #expect(!Recap.estPret(maintenant: date(21, 9), dernier: date(20, 18), calendrier: c))
        #expect(!Recap.estPret(maintenant: date(23, 9), dernier: date(21, 9), calendrier: c))
    }

    @Test func recapSansZeros() {
        #expect(Recap().lignes.count == 1)
        let r = Recap(joursActifs: 1, nuits: 2, caresses: 3, motsEnvoyes: 1, motsRecus: 2, tocTocs: 1, voyages: 1)
        #expect(r.lignes.count == 5)
        #expect(r.lignes[0].texte == "On a passé 1 jour ensemble")
        #expect(!Recap(joursActifs: 4).lignes.contains { $0.texte.contains("0") })
    }

    @Test func rappelsDeSante() {
        var s = SuiviSante()
        func minutes(_ plage: Range<Int>, present: Bool = true) -> [(Int, RappelSante)] {
            plage.compactMap { m in s.avancer(maintenant: t0.addingTimeInterval(Double(m) * 60), present: present).map { (m, $0) } }
        }
        #expect(minutes(0..<200).isEmpty)          // tout est éteint par défaut
        s.actifs = [.yeux, .pause]
        let r = minutes(200..<295)
        #expect(r.map(\.1) == [.yeux, .yeux, .yeux, .yeux, .pause])
        #expect(r[0].0 == 219)
        // Une pause de 5 minutes remet les compteurs à zéro.
        _ = minutes(295..<310)
        _ = minutes(310..<317, present: false)
        #expect(minutes(317..<335).isEmpty)
    }

    @Test func rythmeDuClavier() {
        var lent = RythmeClavier()
        let lentes = (0..<200).compactMap { lent.frapper(a: Double($0) * 0.25, memeTouche: false) }
        #expect(lentes.isEmpty)
        var vite = RythmeClavier()
        let t = (0..<100).first { vite.frapper(a: Double($0) * 0.125, memeTouche: false) == .frappeRapide }
        #expect(t == 76)   // 8 touches par seconde : au bout de 9,5 s
        var rage = RythmeClavier()
        let rages = (0..<8).map { rage.frapper(a: Double($0) * 0.1, memeTouche: true) }
        #expect(rages.last == .rageClavier)
    }

    @Test func telechargements() {
        var s = SuiviTelechargements()
        let etapes: [Set<String>] = [["vieux.pdf"], ["vieux.pdf", "film.mp4.crdownload", ".DS_Store"],
                                     ["vieux.pdf", "film.mp4"], ["film.mp4"]]
        let nouveaux = etapes.map { s.observer($0) }
        #expect(nouveaux == [false, false, true, false])
    }

    @Test func codesMeteo() {
        #expect([61, 80, 95].allSatisfy { ServiceMeteo.meteo(code: $0) == .pluie })
        #expect([71, 86].allSatisfy { ServiceMeteo.meteo(code: $0) == .neige })
        #expect([0, 3, 45].allSatisfy { ServiceMeteo.meteo(code: $0) == .autre })
    }

    // MARK: Échanges

    @Test func uneValeurInconnueNeCasseRien() throws {
        let json = #"{"id":"6E0F2A2C-6D7B-4F7E-9B52-0C7C7C0B1A11","pseudo":"Zoé","creature":{"nom":"Mochi","espece":"dragon","teinte":"or","brillante":false,"stade":"legende","objets":["echarpe","jetpack"]},"statut":null,"presence":"surMars","vu_le":null}"#
        let a = try JSONDecoder().decode(AmiEchange.self, from: Data(json.utf8)).ami
        #expect(a.presence == .horsLigne)
        #expect(a.creature.objetsPortes == [.echarpe])
    }

    @Test func profilRetrouve() {
        let p = Self.profil()
        let r = CompteRetrouve(id: UUID(), code: "PEP-4K7", pseudo: "Hariz", creature: CreatureEchangee(p), sauvegarde: Sauvegarde(p), statut: nil)
            .profil(maintenant: t0)
        #expect((r.nom, r.espece, r.couleur, r.stade, r.joursActifs) == (p.nom, p.espece, p.couleur, p.stade, p.joursActifs))
        #expect((r.objetsGagnes, r.objetsPortes, r.curseurs, r.anniversaire) == (p.objetsGagnes, p.objetsPortes, p.curseurs, p.anniversaire))
    }

    @Test func onPeutCollerNImporteQuelleInvitation() {
        let jeton = String(repeating: "a1", count: 16)
        let message = Invitation.message(code: "MXZ-W2F", lien: URL(string: "pokemac://invitation/\(jeton)")!)
        #expect(Invitation(message) == .lien(jeton: jeton))
        #expect(Invitation("  pokemac://invitation/\(jeton)\n") == .lien(jeton: jeton))
        #expect(Invitation("Ajoute-moi ! Mon code : MXZ-W2F") == .code("MXZ-W2F"))
        #expect(Invitation("dis-moi quand tu as mis MXZ-W2F") == .code("MXZ-W2F"))
        #expect(Invitation(" mxzw2f ") == .code("mxzw2f"))   // le serveur remet les majuscules et le tiret
        #expect(Invitation("  ") == nil)
    }

    @Test func unAmiEnLigneNeChangePasLaListeAChaqueBattement() {
        var a = ami()
        a.vu_le = 1
        let avant = a.ami
        a.vu_le = 6
        #expect(a.ami == avant)
        a.presence = Presence.horsLigne.rawValue
        #expect(a.ami.vuLe == Date(timeIntervalSince1970: 6))
        let parti = VueAmis.detail(a.ami, maintenant: Date(timeIntervalSince1970: 30))
        #expect(parti == "Pépin vient de partir")
    }

    @Test func configurationEtLiens() {
        #expect(ConfigurationServeur.lire(Data(#"{"adresse":"","cle":""}"#.utf8)) == nil)
        #expect(ConfigurationServeur.lire(Data(#"{"adresse":"https://x.supabase.co","cle":"k"}"#.utf8))?.cle == "k")
        let jeton = String(repeating: "a1", count: 16)
        #expect(ServiceSocial.jeton(depuis: URL(string: "pokemac://invitation/\(jeton)")!) == jeton)
        for faux in ["https://invitation/\(jeton)", "pokemac://autre/\(jeton)", "pokemac://invitation/../x", "pokemac://invitation/abc"] {
            #expect(ServiceSocial.jeton(depuis: URL(string: faux)!) == nil)
        }
    }
}

@Suite("V2 : stades et objets")
struct ProgressionV2Tests {
    let calendrier = Calendar(identifier: .gregorian)

    @Test func objetsDeLaV2() {
        func merites(_ f: FaitsVecus, _ jours: [JourVecu] = []) -> [Objet] { Progression.objetsMerites(jours, faits: f, calendrier: calendrier) }
        let ete = calendrier.date(from: DateComponents(year: 2027, month: 7, day: 1))!
        #expect(merites(FaitsVecus(aujourdhui: ete)).isEmpty)
        #expect(merites(FaitsVecus(aEuUnAmi: true, motsRecus: 10, aujourdhui: ete)) == [.badgeAmi, .ballon])
        #expect(merites(FaitsVecus(joursActifs: 100, aujourdhui: ete)) == [.couronne, .plante])
        let musique = (0..<5).map { JourVecu(jour: ete.addingTimeInterval(Double($0) * 86400), actif: false, secondesMusique: 2 * 3600) }
        #expect(merites(FaitsVecus(aujourdhui: ete), musique) == [.casqueAudio])
        #expect(merites(FaitsVecus(aujourdhui: calendrier.date(from: DateComponents(year: 2026, month: 12, day: 19))!)) == [.bonnetDeNoel])
    }

    @Test func adulteATrenteJours() {
        #expect(Progression.stade(joursActifs: 29, actuel: .jeune) == .jeune)
        #expect(Progression.stade(joursActifs: 30, actuel: .jeune) == .adulte)
        #expect(Progression.stade(joursActifs: 179, actuel: .adulte) == .adulte)
    }
}

// MARK: - Visites (V3)

@Suite("Visites : logique")
struct LogiqueVisitesTests {
    let moi = LogiqueReseauTests()

    func vue(_ id: UUID, role: String = "visiteur", etat: String, raison: String? = nil, autre: VueVisiteEchange.Autre? = nil,
             ami: AmiEchange? = nil) -> VueVisiteEchange {
        VueVisiteEchange(id: id, role: role, etat: etat, raison: raison, ami: ami ?? moi.ami(), autre: autre)
    }

    @Test func uneDemandeAcceptee() {
        var suivi = SuiviVisite()
        let id = UUID()
        suivi.suivre(Visite(id: id, ami: moi.ami().ami, role: .visiteur))
        #expect(suivi.active && !suivi.enCours)
        #expect(suivi.lire(vue(id, etat: "demandee")).isEmpty)
        let evenements = suivi.lire(vue(id, etat: "en_cours"))
        #expect(evenements.count == 1)
        guard case .visiteCommence(let visite) = evenements.first else { Issue.record("pas de départ : \(evenements)"); return }
        #expect(visite.id == id && visite.role == .visiteur)
        #expect(suivi.enCours)
        // Deux fois la même chose : un seul événement.
        #expect(suivi.lire(vue(id, etat: "en_cours")).isEmpty)
    }

    @Test func lEtatDeLAmiNeSertQuAChaqueChangement() {
        var suivi = SuiviVisite()
        let id = UUID()
        let a = VueVisiteEchange.Autre(x: 0.2, sens: 1, anim: "marche", age: 0.1)
        #expect(suivi.lire(vue(id, role: "hote", etat: "en_cours", autre: a)).contains(.etatVisite(EtatVisite(x: 0.2, sens: 1, anim: "marche"))))
        // L'âge change à chaque appel mais ne dit rien de nouveau.
        let meme = VueVisiteEchange.Autre(x: 0.2, sens: 1, anim: "marche", age: 0.9)
        #expect(suivi.lire(vue(id, role: "hote", etat: "en_cours", autre: meme)).isEmpty)
        let autre = VueVisiteEchange.Autre(x: 0.3, sens: 1, anim: "repos", age: 0)
        #expect(suivi.lire(vue(id, role: "hote", etat: "en_cours", autre: autre)) == [.etatVisite(EtatVisite(x: 0.3, sens: 1, anim: "repos"))])
    }

    @Test func laFinNeSertQuUneFois() {
        var suivi = SuiviVisite()
        let id = UUID()
        _ = suivi.lire(vue(id, etat: "en_cours"))
        let fin = suivi.lire(vue(id, etat: "finie", raison: "hors_ligne"))
        guard case .visiteFinie(let visite, let raison) = fin.first else { Issue.record("pas de fin : \(fin)"); return }
        #expect(visite.id == id && raison == .horsLigne)
        #expect(!suivi.active)
        #expect(suivi.lire(vue(id, etat: "finie", raison: "hors_ligne")).isEmpty)
        // Une visite finie ne revient pas à la vie à cause d'une vieille réponse.
        #expect(suivi.lire(vue(id, etat: "en_cours")).isEmpty)
        suivi.suivre(Visite(id: id, ami: moi.ami().ami, role: .visiteur))
        #expect(!suivi.active)
    }

    @Test func refusEtDemandeExpireeSontDitsAuVisiteur() {
        var suivi = SuiviVisite()
        let (a, b) = (UUID(), UUID())
        suivi.suivre(Visite(id: a, ami: moi.ami().ami, role: .visiteur))
        if case .visiteFinie(_, let raison)? = suivi.lire(vue(a, etat: "finie", raison: "refusee")).first { #expect(raison == .refusee) } else { Issue.record("refus perdu") }
        suivi.suivre(Visite(id: b, ami: moi.ami().ami, role: .visiteur))
        if case .visiteFinie(_, let raison)? = suivi.lire(vue(b, etat: "finie", raison: "expiree")).first { #expect(raison == .expiree) } else { Issue.record("expiration perdue") }
    }

    @Test func rentrerSoiMeme() {
        var suivi = SuiviVisite()
        let id = UUID()
        _ = suivi.lire(vue(id, etat: "en_cours"))
        let fin = suivi.terminer(.rentre)
        #expect(fin.count == 1 && !suivi.active)
        #expect(suivi.terminer(.rentre).isEmpty)
    }

    @Test func laDemandeArriveParUnSignal() {
        var tri = TriDesArrivees()
        let id = UUID()
        let a = moi.ami()
        let s = SignalEchange(id: 21, type: "visite", de: a, donnees: .init(visite: id))
        #expect(tri.trier(moi.battement(signaux: [s]), maintenant: moi.t0).contains(.demandeVisite(id: id, de: a.ami)))
        #expect(!tri.trier(moi.battement(signaux: [s]), maintenant: moi.t0).contains(.demandeVisite(id: id, de: a.ami)))
    }

    @Test func leServeurSeDecodeTelQuIlParle() throws {
        let json = """
        {"id":"\(UUID().uuidString)","role":"hote","etat":"en_cours","raison":null,
         "ami":{"id":"\(UUID().uuidString)","pseudo":"Hariz","statut":null,"presence":"enLigne","vu_le":1790000000,
                "creature":{"nom":"Bit","espece":"codeur","teinte":"bleu","brillante":false,"stade":"jeune","objets":[]}},
         "autre":{"x":0.4,"sens":-1,"anim":"marche","age":0.2}}
        """
        let vue = try JSONDecoder().decode(VueVisiteEchange.self, from: Data(json.utf8))
        #expect(vue.visite.role == .hote && vue.autre?.sens == -1 && vue.visite.ami.pseudo == "Hariz")
    }
}

@Suite("V3 : amitié, programmation, Ancienne")
struct LogiqueVague3Tests {
    @Test func leNiveauMonteAvecLesMotsEtLesVisites() {
        var lien = LienAmi()
        #expect(lien.niveau == 0 && lien.nom == "Nouvel ami" && lien.progression == 0)
        lien.mots = 5
        #expect(lien.niveau == 1 && lien.nom == "Copain")
        lien.visites = 2; lien.minutes = 30
        #expect(lien.points == 60 && lien.niveau == 2)
        lien.visites = 50
        #expect(lien.niveau == 5 && lien.progression == 1)
        #expect(LienAmi(visites: 0, minutes: 0, mots: 9).progression > 0.3)
    }

    @Test func ancienneA180Jours() {
        #expect(Progression.stade(joursActifs: 179, actuel: .adulte) == .adulte)
        #expect(Progression.stade(joursActifs: 180, actuel: .adulte) == .ancienne)
        #expect(Progression.stade(joursActifs: 5, actuel: .ancienne) == .ancienne)   // elle ne régresse jamais
        #expect(Progression.stade(joursActifs: 30, actuel: .bebe) == .adulte)
    }

    @Test func lesMotsProgrammesRestentApresUnRedemarrage() throws {
        let dossier = FileManager.default.temporaryDirectory.appending(path: "pokemac-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dossier) }
        let c = Conservation(fichier: { dossier.appending(path: $0) })
        let b = Brouillon(id: UUID(), destinataire: UUID(), texte: "Bon anniversaire !", papier: .lettre, emoji: "🎉")
        c.programmes = [MotProgramme(mot: BrouillonGarde(b), le: Date(timeIntervalSince1970: 1_900_000_000))]
        let id = UUID().uuidString
        c.liens[id] = LienAmi(visites: 1, minutes: 12, mots: 3)
        let relu = Conservation(fichier: { dossier.appending(path: $0) })
        #expect(relu.programmes.first?.mot.brouillon == b)
        #expect(relu.liens[id]?.points == 28)
    }
}
