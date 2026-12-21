import AppKit
import Observation

/// Combien de mots attendent d'être lus : le menu le montre.
@Observable
final class EtatCourrier {
    fileprivate(set) var aLire = 0
}

/// Le chef des visites : reçoit ce qui arrive des amis et décide quoi montrer, une scène à la fois.
/// Silencieux (« Ne pas déranger », plein écran, réunion, veille), il pose les mots sur le Dock sans bruit.
@MainActor
final class Facteur {
    private unowned let creature: ControleurCreature
    /// A → B : ce que l'utilisateur vient de faire.
    var demander: (DemandeSociale) -> Void = { _ in }

    private let bande = BandeVisite()
    /// Les visites en direct (V3).
    private(set) lazy var visiteEnDirect = VisiteEnDirect(creature: creature)
    private let carte = FenetreCarte()
    private let ecriture = FenetreEcriture()
    let dock = CourrierDock()
    let bulle = BullePhrase()
    let etat = EtatCourrier()

    private var amis: [Ami] = []
    private var file = FileDeScenes()
    private var demandesAmi = DemandesSansReponse()
    /// Les mots que tient l'invitée en ce moment (tous du même ami).
    private var motsEnMain: [Message] = [] { didSet { compter() } }
    /// Au retour, les mots qu'elle garde dans les mains jusqu'à ce qu'on clique sur elle.
    private var boite: [Message] = [] { didSet { compter() } }
    private var finBoite: TimeInterval = 0
    private var prochainRappel: TimeInterval = 0
    private var livraison: SuiviLivraison?
    /// Pour dire « Sanjai a lu ton mot » plus tard.
    private var envoyes: [UUID: (brouillon: Brouillon, pseudo: String)] = [:]
    /// Écrits sans réseau, pas encore partis.
    private var enAttente: Set<UUID> = []
    private var motsGardes: Set<UUID> = []
    private var retourVoyage: Task<Void, Never>?
    var nePasDeranger = false { didSet { if nePasDeranger != oldValue { actualiserSilence() } } }
    private var silence = false

    init(creature: ControleurCreature) {
        self.creature = creature
        dock.surMots = { [weak self] in self?.lireLaPile() }
        dock.surVoyage = { [weak self] in self?.lireLeVoyage() }
        dock.surJournal = { [weak self] in self?.lireLeJournal() }
        dock.surPile = { [weak self] in self?.compter() }
        DispatchQueue.main.async { [weak self] in self?.brancherVisites() }
    }

    private func brancherVisites() {
        visiteEnDirect.demander = { [weak self] in self?.demander($0) }
        visiteEnDirect.dire = { [weak self] in self?.dire($0) }
    }

    // MARK: - Les visites en direct (V3)

    /// « X veut venir chez toi » : une question avec deux boutons, ou un refus discret si ce n'est pas le moment.
    private func recevoirDemandeVisite(_ id: UUID, de ami: Ami) {
        guard !silence, !creature.estCachee, !visiteEnDirect.estEnCours else {
            demander(.repondreVisite(id: id, accepter: false))
            return
        }
        creature.saluer()
        dire(Phrase(texte: "\(ami.pseudo) veut venir chez toi", boutons: [
            Phrase.Bouton(titre: "Accepter") { [weak self] in self?.demander(.repondreVisite(id: id, accepter: true)) },
            Phrase.Bouton(titre: "Refuser") { [weak self] in self?.demander(.repondreVisite(id: id, accepter: false)) },
        ], duree: 55, sujet: id))
    }

    /// Menu « Aller voir » : elle demande à l'ami si elle peut venir, et attend sa réponse.
    func allerVoir(_ id: UUID) {
        guard let ami = amis.first(where: { $0.id == id }) else { return }
        guard !visiteEnDirect.estEnCours else { return dire(Phrase(texte: "Tu es déjà en visite")) }
        guard !silence, !creature.estCachee else { return }
        demander(.allerVoir(ami: ami.id))
        dire(Phrase(texte: "Je demande à \(ami.pseudo) si je peux venir…", duree: 6))
    }

    func rentrerDeVisite() { visiteEnDirect.rentrer() }
    var enVisite: Bool { visiteEnDirect.estEnCours }

    private func compter() {
        let total = dock.pile.mots.count + boite.count + motsEnMain.count
        if etat.aLire != total { etat.aLire = total }
    }

    // MARK: - Ce qui arrive (B → A)

    func recevoir(_ evenement: EvenementSocial) {
        switch evenement {
        case .amis(let nouveaux):
            amis = nouveaux
            nouveaux.forEach { bulle.oublier($0.id) }   // sa demande a été acceptée depuis la fiche
            ecriture.suivre(amis: nouveaux)
        case .amiConnecte(let ami):
            guard !silence else { return }
            creature.saluer()
            let statut = ami.statut.map { " : « \($0) »" } ?? ""
            dire(Phrase(texte: "\(ami.pseudo) est là\(statut)"))
        case .nouvelAmi(let ami):
            file.ajouter(.nouvelAmi(ami), a: maintenant)
            avancer()
        case .amiGrandit(let ami):
            guard !silence else { return }
            dire(Phrase(texte: "\(ami.creature.nom), la créature de \(ami.pseudo), a grandi ! 🎉"))
        case let .demandeAmi(id, pseudo):
            demandesAmi.ajouter(.init(id: id, pseudo: pseudo))
            poserLesDemandes()
        case .demandeAmiFinie(let id):
            demandesAmi.retirer(id)
            bulle.oublier(id)
        case .message(let message):
            // Sa créature est justement là : elle prend aussi celui-ci.
            if bande.estLa, let premier = motsEnMain.first, premier.expediteur.id == message.expediteur.id {
                motsEnMain.append(message)
                bande.changer(texte: PileDeCourrier.titre(motsEnMain))
            } else {
                file.ajouter(.mots([message]), a: maintenant)
                avancer()
            }
        case .boiteAuxLettres(let mots):
            annoncer(mots)
        case let .envoi(id, suivi, ami):
            suivreEnvoi(id, suivi, ami)
        case let .reaction(reaction, ami):
            guard !silence else { return }
            creature.saluer()
            creature.apparence.envol(reaction.emoji, nombre: 4)
            dire(Phrase(texte: "\(ami.pseudo) : \(reaction.emoji)"))
        case .tocToc(let ami):
            file.ajouter(.tocToc(ami), a: maintenant)
            avancer()
        case .departVoyage:
            creature.partirEnVoyage()
        case .retourVoyage(let voyage):
            revenir(de: voyage)
        case .recapPret:
            dock.changer { $0.journal = true }
            dire(Phrase(texte: "Ton petit journal de la semaine est là", petitObjet: .journal, boutons: [
                Phrase.Bouton(titre: "Lire") { [weak self] in self?.lireLeJournal() },
            ], duree: ReglagesVisites.dureeQuestion))
        case .meteo(let meteo):
            creature.montrer(meteo)
        case .rappel(let rappel):
            guard !silence else { return }
            creature.rappeler(rappel)
        case .statut(let statut):
            if let statut, !statut.isEmpty { dire(Phrase(texte: "Tes amis verront : « \(statut) »")) }
        case .profilChange(let profil):
            creature.changer(profil)
        case .ouvrirCarte(let message):
            motsGardes.insert(message.id)
            ouvrir(message)
        case .ouvrirVoyage(let voyage):
            montrer(voyage) {}
        case .ecrire(let ami):
            ecrire(a: ami)
        case .lireCourrier:
            lireCourrier()
        case .tocTocParti(let ami):
            allerFaireCoucou(chez: ami)
        case .souci(let phrase):
            dire(Phrase(texte: phrase, duree: 6))
        case let .demandeVisite(id, ami):
            recevoirDemandeVisite(id, de: ami)
        case .visiteCommence(let visite):
            bulle.oublier(visite.id)
            visiteEnDirect.commence(visite)
        case .etatVisite(let etat):
            visiteEnDirect.recevoir(etat: etat)
        case let .visiteFinie(visite, raison):
            bulle.oublier(visite.id)
            visiteEnDirect.finie(visite, raison)
        }
    }

    private var maintenant: TimeInterval { CACurrentMediaTime() }

    // MARK: - Se taire

    /// Appelé quand elle se cache ou revient, et quand « Ne pas déranger » change.
    func actualiserSilence() {
        let horsScene = !creature.absences.isDisjoint(with: [.pleinEcran, .reunion, .veille, .verrouillage, .sansProfil])
        dock.cacher(horsScene)
        visiteEnDirect.actualiserSilence(horsScene: horsScene)
        if creature.estCachee { seTaire() }
        let nouveau = nePasDeranger || !creature.absences.subtracting([.livraison, .voyage, .visite]).isEmpty
        guard nouveau != silence else { return }
        silence = nouveau
        if silence {
            seTaire()
            poserLaBoite()
            let enMain = motsEnMain
            motsEnMain = []
            if bande.estOccupee { bande.arreter() }
            let mots = enMain + file.vider()
            dock.changer { pile in mots.forEach { pile.poser($0) } }
        } else {
            avancer()
        }
    }

    private func seTaire() {
        demandesAmi.reposer(bulle.sujets)
        bulle.taire()
    }

    private func poserLesDemandes() {
        guard !demandesAmi.estVide, !silence, !creature.estCachee else { return }
        for demande in demandesAmi.aPoser(a: maintenant) {
            dire(Phrase(texte: "\(demande.pseudo) veut être ton ami", boutons: [
                Phrase.Bouton(titre: "Accepter") { [weak self] in self?.demander(.repondreDemandeAmi(id: demande.id, accepter: true)) },
                Phrase.Bouton(titre: "Plus tard") { [weak self] in self?.demandesAmi.retirer(demande.id) },
            ], duree: ReglagesVisites.dureeQuestion, sujet: demande.id))
        }
    }

    private func dire(_ phrase: Phrase) {
        guard !silence, !creature.estCachee else { return }
        bulle.dire(phrase)
    }

    // MARK: - À chaque image

    func suivre() {
        let cadre = creature.cadreCreature
        bulle.suivre(tete: CGPoint(x: cadre.midX, y: cadre.maxY + 6 + creature.apparence.tenue.depassement))
        poserLesDemandes()
        guard !boite.isEmpty else { return }
        let t = maintenant
        if t >= finBoite {
            poserLaBoite()
        } else if t >= prochainRappel {
            prochainRappel = t + ReglagesVisites.intervalleRappelBoite
            creature.apparence.sursaut()
            dire(Phrase(texte: PileDeCourrier.titre(boite)))
        }
    }

    /// Un clic sur elle : si elle tient du courrier, elle le donne.
    func clicSurElle() -> Bool {
        guard !boite.isEmpty else { return false }
        poserLaBoite()
        lireLaPile()
        return true
    }

    // MARK: - Les visites

    private func avancer() {
        guard !silence, !bande.estOccupee, !carte.estOuverte else {
            if silence { dock.changer { pile in file.vider().forEach { pile.poser($0) } } }
            return
        }
        guard let scene = file.suivante(a: maintenant), let ecran = ecranDeLaSouris else { return }
        let ami = scene.ami
        // Elle reste à sa place pour la recevoir.
        let hote = creature.estCachee ? nil : creature.cadreCreature.midX
        creature.interaction.immobileJusqua = max(creature.interaction.immobileJusqua, maintenant + ReglagesVisites.dureeAccueil)
        switch scene {
        case .mots(let mots):
            motsEnMain = mots
            bande.jouer(ami, motif: .donner(PetitObjet(mots[0].papier)), texte: PileDeCourrier.titre(mots), ecran: ecran, hote: hote,
                        attente: ReglagesVisites.attenteCarte, surArret: { [weak self] in self?.creature.saluer() },
                        surClic: { [weak self] in self?.prendreEnMain() },
                        surFin: { [weak self] _ in
                            guard let self else { return }
                            let restes = self.motsEnMain   // vide si on a cliqué
                            self.motsEnMain = []
                            self.dock.changer { pile in restes.forEach { pile.poser($0) } }
                            self.avancer()
                        })
        case .tocToc:
            bande.jouer(ami, motif: .coucou, texte: "Toc toc ! C'est \(ami.pseudo)", ecran: ecran, hote: hote,
                        attente: ReglagesVisites.dureeTocToc, surArret: { [weak self] in self?.creature.saluer() },
                        surClic: { [weak self] in self?.ecrire(a: ami.id) },
                        surFin: { [weak self] _ in self?.avancer() })
        case .nouvelAmi:
            bande.jouer(ami, motif: .saluer, texte: "\(ami.pseudo) et toi, vous êtes amis !", ecran: ecran, hote: hote,
                        attente: ReglagesVisites.dureeSalut, surArret: { [weak self] in
                            self?.creature.saluer()
                            self?.creature.apparence.envol("♥", nombre: 5)
                        }, surClic: { [weak self] in self?.ecrire(a: ami.id) },
                        surFin: { [weak self] _ in self?.avancer() })
        }
    }

    /// Elle donne tout ce qu'elle tient : le premier s'ouvre, les autres passent devant dans la pile.
    private func prendreEnMain() {
        let mots = motsEnMain
        motsEnMain = []
        guard let premier = mots.first else { return }
        dock.changer { $0.poserDevant(Array(mots.dropFirst())) }
        ouvrir(premier)
    }

    private var ecranDeLaSouris: EcranMonde? {
        let souris = NSEvent.mouseLocation
        let ecrans = ObservateurMonde.lireEcrans()
        return ecrans.first { $0.cadre.contains(souris) } ?? ecrans.first
    }

    // MARK: - Le courrier qui attend

    private func annoncer(_ mots: [Message]) {
        guard !mots.isEmpty else { return }
        guard !silence, !creature.estCachee else {
            dock.changer { pile in mots.forEach { pile.poser($0) } }
            return
        }
        boite += mots.filter { nouveau in !boite.contains { $0.id == nouveau.id } }
        finBoite = maintenant + ReglagesVisites.attenteBoite
        prochainRappel = maintenant + ReglagesVisites.intervalleRappelBoite
        creature.interaction.immobileJusqua = finBoite
        creature.apparence.tenue.enMain = PetitObjet(mots[0].papier)
        creature.saluer()
        let titre = PileDeCourrier.titre(boite)
        dire(Phrase(texte: "Tu as \(titre.prefix(1).lowercased() + titre.dropFirst())", duree: 6))
    }

    /// Elle en a assez d'attendre : les enveloppes vont sur le Dock.
    private func poserLaBoite() {
        guard !boite.isEmpty else { return }
        let mots = boite
        boite = []
        creature.apparence.tenue.enMain = nil
        creature.interaction.immobileJusqua = 0
        dock.changer { pile in mots.forEach { pile.poser($0) } }
    }

    /// Depuis le menu ou une notification : peu importe qui tient les mots, le premier s'ouvre.
    private func lireCourrier() {
        if !motsEnMain.isEmpty {
            prendreEnMain()
            bande.congedier()
        } else {
            poserLaBoite()
            lireLaPile()
        }
    }

    private func lireLaPile() {
        guard let mot = dock.pile.suivant else { return }
        ouvrir(mot)
    }

    private func lireLeVoyage() {
        guard let voyage = dock.pile.voyage else { return }
        montrer(voyage) { [weak self] in
            self?.dock.changer { $0.voyage = nil }
            self?.avancer()
        }
    }

    private func montrer(_ voyage: Voyage, surFermeture: @escaping () -> Void) {
        let faces = [creature.profil?.espece, voyage.amiCroise?.espece].compactMap { $0.flatMap(Planche.apercu)?.corps }
        carte.montrer(voyage, creature: faces, surFermeture: surFermeture)
    }

    private func lireLeJournal() {
        dock.changer { $0.journal = false }
        demander(.ouvrirRecap)
    }

    // MARK: - La carte en grand

    private func ouvrir(_ message: Message) {
        let ami = message.expediteur
        let garde = motsGardes.contains(message.id)
        dock.changer { $0.retirer(message.id) }
        ecriture.fermer()   // son brouillon est gardé
        if !garde { demander(.lu(message: message.id)) }
        let suite = garde ? 0 : dock.pile.mots.count
        carte.montrer(message, garde: garde, peutRepondre: amis.contains { $0.id == ami.id }, suite: suite, surAction: { [weak self] action in
            guard let self else { return }
            switch action {
            case .repondre:
                self.ecrire(a: ami.id, reponseA: message)
            case .suivant:
                self.lireLaPile()
            case .reagir(let reaction):
                self.demander(.reagir(reaction, a: ami.id, message: message.id))
            case .garder:
                self.motsGardes.insert(message.id)
                self.demander(.garder(message))
            case .signaler:
                self.demander(.signaler(message: message.id))
            case .bloquer:
                self.dock.changer { $0.retirer(de: ami.id) }
                self.demander(.bloquer(ami: ami.id))
                self.carte.fermer()
            }
        }, surFermeture: { [weak self] in
            guard let self else { return }
            // Encore du courrier et on vient d'en lire : la pile reste sur le Dock, à lire quand on veut.
            self.avancer()
        })
    }

    // MARK: - Écrire et livrer

    private func ecrire(a ami: UUID?, reponseA message: Message? = nil, brouillon: Brouillon? = nil) {
        carte.fermer()
        guard !amis.isEmpty else { return demander(.ajouterAmi) }
        let pres = creature.estCachee ? CGRect(origin: NSEvent.mouseLocation, size: .zero) : creature.cadreCreature
        ecriture.ouvrir(amis: amis, a: ami, pres: pres, reponseA: message, brouillon: brouillon) { [weak self] brouillon, ami, quand in
            guard let quand else { return self?.livrer(brouillon, a: ami) ?? () }
            // Un mot programmé : il part tout seul à l'heure dite, sans la scène de livraison.
            self?.demander(.programmer(brouillon, le: quand))
            let heure = quand.formatted(date: .abbreviated, time: .shortened)
            self?.dire(Phrase(texte: "C'est noté : \(ami.pseudo) le recevra le \(heure)", duree: 6))
        }
    }

    func livrer(_ brouillon: Brouillon, a ami: Ami) {
        envoyes[brouillon.id] = (brouillon, ami.pseudo)
        // Déjà dehors, cachée ou tenue : le mot part quand même, sans la scène.
        if livraison == nil, !creature.estCachee, creature.partirLivrer() {
            livraison = SuiviLivraison(brouillon: brouillon, pseudo: ami.pseudo, partieA: maintenant)
            attendreLeRetour()
        }
        demander(.envoyer(brouillon))   // en dernier : la réponse peut arriver tout de suite
    }

    /// Toc toc : elle file par le bord de l'écran, et revient raconter.
    private func allerFaireCoucou(chez ami: Ami) {
        guard livraison == nil, !creature.estCachee, creature.partirLivrer(avecSacoche: false) else { return }
        Task { [weak self] in
            // Le temps de courir jusqu'au bord, puis de passer la tête chez lui.
            for _ in 0..<40 where self?.creature.absences.contains(.livraison) == false { try? await Task.sleep(for: .seconds(0.25)) }
            try? await Task.sleep(for: .seconds(ReglagesVisites.dureeCoucouChezLui))
            guard let self, self.livraison == nil else { return }
            self.creature.revenir(.livraison) { [weak self] in
                self?.creature.apparence.envol("♥")
                self?.dire(Phrase(texte: "J'ai fait coucou à \(ami.pseudo) 👋"))
            }
        }
    }

    /// L'horloge de la créature est arrêtée pendant qu'elle est dehors : un petit minuteur guette son retour.
    private func attendreLeRetour() {
        Task { [weak self] in
            while let self, let suivi = self.livraison {
                if suivi.doitRevenir(a: self.maintenant), self.creature.absences.contains(.livraison) {
                    self.livraison = nil
                    self.creature.revenir(.livraison) { [weak self] in self?.raconter(suivi) }
                    return
                }
                // Attrapée ou cachée en route : on ne l'attend plus.
                if self.maintenant - suivi.partieA > ReglagesVisites.absenceLivraisonMax * 2 { self.livraison = nil }
                try? await Task.sleep(for: .seconds(0.5))
            }
        }
    }

    private func raconter(_ suivi: SuiviLivraison) {
        if suivi.ratee {
            proposerDeReessayer(suivi.brouillon, raison: suivi.nouvelle)
        } else if suivi.etat == .attendLeReseau {
            dire(Phrase(texte: suivi.nouvelle, petitObjet: PetitObjet(suivi.brouillon.papier), duree: 7))
        } else {
            creature.apparence.envol("♥")
            Son.joie.jouer()
            dire(Phrase(texte: suivi.nouvelle))
        }
    }

    private func proposerDeReessayer(_ brouillon: Brouillon, raison: String) {
        // Cachée ou silencieuse, on ne perd pas le mot : il sera dans le panneau à la prochaine ouverture.
        guard !creature.estCachee, !silence else { return ecriture.garder(brouillon) }
        dire(Phrase(texte: raison, petitObjet: PetitObjet(brouillon.papier), boutons: [
            Phrase.Bouton(titre: "Réessayer") { [weak self] in self?.ecrire(a: brouillon.destinataire, brouillon: brouillon) },
            Phrase.Bouton(titre: "Laisser tomber") {},
        ], duree: ReglagesVisites.dureeQuestion))
    }

    private func suivreEnvoi(_ id: UUID, _ suivi: SuiviEnvoi, _ ami: Ami?) {
        let envoi = envoyes[id]
        if suivi == .attendLeReseau { enAttente.insert(id) }
        if livraison?.brouillon.id == id {
            livraison?.recevoir(suivi)
            if suivi != .lu { return }
        }
        switch suivi {
        case .lu:
            envoyes[id] = nil
            // Envoyé avant un redémarrage : c'est le serveur qui dit de qui il s'agit.
            if let pseudo = envoi?.pseudo ?? ami?.pseudo { dire(Phrase(texte: "\(pseudo) a lu ton mot 👀")) }
        case .echec(let raison):
            envoyes[id] = nil
            enAttente.remove(id)
            if let envoi { proposerDeReessayer(envoi.brouillon, raison: raison) }
        case .attendLeReseau:
            dire(Phrase(texte: "Pas de réseau. Ton mot partira dès qu'il revient", duree: 6))
        case .enRoute, .deposeDansSaBoite:
            guard enAttente.remove(id) != nil, let envoi else { return }
            dire(Phrase(texte: "Le réseau est revenu : ton mot pour \(envoi.pseudo) est parti", petitObjet: PetitObjet(envoi.brouillon.papier), duree: 6))
        case .livre:
            break
        }
    }

    // MARK: - Les voyages

    private func revenir(de voyage: Voyage) {
        dock.changer { $0.voyage = voyage }
        retourVoyage?.cancel()
        retourVoyage = Task { [weak self] in
            try? await Task.sleep(for: .seconds(ReglagesVisites.retourApresCartePostale))
            guard let self, !Task.isCancelled else { return }
            self.creature.revenir(.voyage) { [weak self] in
                let souvenir = voyage.destination.souvenir
                self?.creature.apparence.envol(souvenir.emoji, nombre: 3)
                self?.dire(Phrase(texte: "Je suis rentrée ! Je t'ai rapporté \(souvenir.nom) \(souvenir.emoji)", duree: 6))
            }
        }
    }
}
