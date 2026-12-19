import AppKit

/// Le chef des visites : reçoit ce qui arrive des amis et décide quoi montrer, une scène à la fois.
/// Silencieux (« Ne pas déranger », plein écran, réunion, veille), il pose les mots sur le Dock sans bruit.
@MainActor
final class Facteur {
    private unowned let creature: ControleurCreature
    /// A → B : ce que l'utilisateur vient de faire.
    var demander: (DemandeSociale) -> Void = { _ in }

    private let bande = BandeVisite()
    private let carte = FenetreCarte()
    private let ecriture = FenetreEcriture()
    let dock = CourrierDock()
    let bulle = BullePhrase()

    private var amis: [Ami] = []
    private var file = FileDeScenes()
    /// Le mot que tient l'invitée en ce moment.
    private var motEnMain: Message?
    /// Au retour, les mots qu'elle garde dans les mains jusqu'à ce qu'on clique sur elle.
    private var boite: [Message] = []
    private var finBoite: TimeInterval = 0
    private var prochainRappel: TimeInterval = 0
    private var livraison: SuiviLivraison?
    /// Pour dire « Sanjai a lu ton mot » plus tard.
    private var envoyes: [UUID: (brouillon: Brouillon, pseudo: String)] = [:]
    private var motsGardes: Set<UUID> = []
    private var retourVoyage: Task<Void, Never>?
    var nePasDeranger = false { didSet { if nePasDeranger != oldValue { actualiserSilence() } } }
    private var silence = false

    init(creature: ControleurCreature) {
        self.creature = creature
        dock.surMots = { [weak self] in self?.lireLaPile() }
        dock.surVoyage = { [weak self] in self?.lireLeVoyage() }
        dock.surJournal = { [weak self] in self?.lireLeJournal() }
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
            dire(Phrase(texte: "\(pseudo) veut être ton ami", boutons: [
                Phrase.Bouton(titre: "Accepter") { [weak self] in self?.demander(.repondreDemandeAmi(id: id, accepter: true)) },
                Phrase.Bouton(titre: "Plus tard") {},
            ], duree: ReglagesVisites.dureeQuestion, sujet: id))
        case .message(let message):
            file.ajouter(.mot(message), a: maintenant)
            avancer()
        case .boiteAuxLettres(let mots):
            annoncer(mots)
        case let .envoi(id, suivi):
            suivreEnvoi(id, suivi)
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
        }
    }

    private var maintenant: TimeInterval { CACurrentMediaTime() }

    // MARK: - Se taire

    /// Appelé quand elle se cache ou revient, et quand « Ne pas déranger » change.
    func actualiserSilence() {
        let horsScene = !creature.absences.isDisjoint(with: [.pleinEcran, .reunion, .veille, .verrouillage, .sansProfil])
        dock.cacher(horsScene)
        if creature.estCachee { bulle.taire() }
        let nouveau = nePasDeranger || !creature.absences.subtracting([.livraison, .voyage]).isEmpty
        guard nouveau != silence else { return }
        silence = nouveau
        if silence {
            bulle.taire()
            poserLaBoite()
            let enMain = motEnMain
            motEnMain = nil
            if bande.estOccupee { bande.arreter() }
            let mots = [enMain].compactMap(\.self) + file.vider()
            dock.changer { pile in mots.forEach { pile.poser($0) } }
        } else {
            avancer()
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
        case .mot(let message):
            motEnMain = message
            bande.jouer(ami, motif: .donner(PetitObjet(message.papier)), texte: "Un mot de \(ami.pseudo)", ecran: ecran, hote: hote,
                        attente: ReglagesVisites.attenteCarte, surArret: { [weak self] in self?.creature.saluer() },
                        surClic: { [weak self] in
                            self?.motEnMain = nil
                            self?.ouvrir(message)
                        }, surFin: { [weak self] sansClic in
                            self?.motEnMain = nil
                            if sansClic { self?.dock.changer { $0.poser(message) } }
                            self?.avancer()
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
        carte.montrer(message, garde: garde, peutRepondre: amis.contains { $0.id == ami.id }, surAction: { [weak self] action in
            guard let self else { return }
            switch action {
            case .repondre:
                self.carte.fermer()
                self.ecrire(a: ami.id)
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

    private func ecrire(a ami: UUID?, brouillon: Brouillon? = nil) {
        guard !amis.isEmpty else { return demander(.ajouterAmi) }
        carte.fermer()
        let pres = creature.estCachee ? CGRect(origin: NSEvent.mouseLocation, size: .zero) : creature.cadreCreature
        ecriture.ouvrir(amis: amis, a: ami, pres: pres, brouillon: brouillon) { [weak self] brouillon, ami in
            self?.livrer(brouillon, a: ami)
        }
    }

    func livrer(_ brouillon: Brouillon, a ami: Ami) {
        envoyes[brouillon.id] = (brouillon, ami.pseudo)
        demander(.envoyer(brouillon))
        // Déjà dehors, cachée ou tenue : le mot part quand même, sans la scène.
        guard livraison == nil, !creature.estCachee, creature.partirLivrer() else { return }
        livraison = SuiviLivraison(brouillon: brouillon, pseudo: ami.pseudo, partieA: maintenant)
        attendreLeRetour()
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

    private func suivreEnvoi(_ id: UUID, _ suivi: SuiviEnvoi) {
        if livraison?.brouillon.id == id {
            livraison?.recevoir(suivi)
            if suivi != .lu { return }
        }
        guard let envoi = envoyes[id] else { return }
        switch suivi {
        case .lu:
            envoyes[id] = nil
            dire(Phrase(texte: "\(envoi.pseudo) a lu ton mot 👀"))
        case .echec(let raison):
            envoyes[id] = nil
            proposerDeReessayer(envoi.brouillon, raison: raison)
        case .enRoute, .deposeDansSaBoite, .livre:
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
