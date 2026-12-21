// Le centre de la V2 côté B : le compte, les amis, les mots, la présence, et les petits rendez-vous
// (voyage, récap, santé, météo). Il reçoit les événements du Mac et les demandes de la créature ;
// il envoie des `EvenementSocial` et garde l'état que montrent la fiche et les réglages.
// Sans serveur ou sans compte, tout ce qui ne parle pas aux amis marche quand même.

import Foundation
import Network
import Observation

@Observable
final class ServiceSocial {
    // MARK: État montré par l'interface
    private(set) var compte: MonCompte?
    private(set) var amis: [Ami] = []
    private(set) var demandes: [DemandeEchange] = []
    /// Le serveur ne répond plus : la liste montrée est la dernière connue, et les mots attendent ici.
    private(set) var enPanne = false
    /// Un compte existe sur ce Mac, mais le serveur n'a pas encore dit lequel.
    private(set) var retrouve = false
    /// Le serveur ne connaît plus ce Mac (la créature a déménagé sur un autre).
    private(set) var aDemenage = false
    private(set) var motsGardes: [Message] = []
    private(set) var voyages: [Voyage] = []
    /// Le lien avec chaque ami : mots, visites, minutes (niveau d'amitié).
    private(set) var liens: [UUID: LienAmi] = [:]
    var nePasDeranger = false {
        didSet {
            guard nePasDeranger != oldValue else { return }
            presence.nePasDeranger = nePasDeranger
            battreMaintenant()
        }
    }

    var serveurPret: Bool { client != nil }
    var aUnCompte: Bool { compte != nil || client?.aUneSession == true }

    // MARK: Branchements
    @ObservationIgnored var versCreature: ((EvenementSocial) -> Void)?
    /// Premier ami ou mot reçu : la mémoire peut débloquer un objet.
    @ObservationIgnored var surFaits: (() -> Void)?
    @ObservationIgnored var ouvrirRecap: (() -> Void)?
    @ObservationIgnored var ouvrirAmis: (() -> Void)?
    /// Une visite finie, un souvenir pour la fiche.
    @ObservationIgnored var surSouvenir: ((String) -> Void)?
    @ObservationIgnored private var debutsVisite: [UUID: Date] = [:]

    @ObservationIgnored private let client: ClientSupabase?
    /// Les visites en direct (V3).
    @ObservationIgnored private let visites: ServiceVisite?
    @ObservationIgnored let conservation: Conservation
    @ObservationIgnored private let horloge: () -> Date
    @ObservationIgnored private var presence = SuiviPresence()
    @ObservationIgnored private var tri = TriDesArrivees()
    @ObservationIgnored private var sante = SuiviSante()
    @ObservationIgnored private var profil: ProfilCreature?
    @ObservationIgnored private var profilEnvoye: ProfilCreature?
    @ObservationIgnored private var boucle: Task<Void, Never>?
    @ObservationIgnored private var envoiProfil: Task<Void, Never>?
    @ObservationIgnored private var reseau: NWPathMonitor?
    @ObservationIgnored private var battementEnCours = false
    @ObservationIgnored private var battreEncore = false
    @ObservationIgnored private var videAttente = false
    @ObservationIgnored private var echecs = 0
    @ObservationIgnored private var minuteur: Timer?
    @ObservationIgnored private var ville: VilleMeteo?
    @ObservationIgnored private var derniereMeteo: Date?
    @ObservationIgnored private var inactif = false

    init(client: ClientSupabase? = ConfigurationServeur.actuelle.map { ClientSupabase(url: $0.url, cle: $0.cle) },
         conservation: Conservation = Conservation(), horloge: @escaping () -> Date = Date.init) {
        self.client = client
        visites = client.map(ServiceVisite.init)
        self.conservation = conservation
        self.horloge = horloge
        motsGardes = conservation.mots
        voyages = conservation.voyages
        liens = Dictionary(uniqueKeysWithValues: conservation.liens.compactMap { cle, lien in UUID(uuidString: cle).map { ($0, lien) } })
        visites?.versCreature = { [weak self] in self?.versCreature?($0) }
        // Sans attendre Internet : le compte et les amis de la dernière fois.
        guard client?.aUneSession == true, let carnet = conservation.carnet else { return }
        compte = carnet.moi
        amis = carnet.amis.map(\.ami)
    }

    // MARK: - Vie de l'app

    func demarrer() {
        guard minuteur == nil else { return }
        let t = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.minute() }
        }
        t.tolerance = 5
        minuteur = t
        verifierVoyage()
        minute()
        guard client != nil else { return }
        if !amis.isEmpty { versCreature?(.amis(amis)) }
        if client?.aUneSession == true { lancerBoucle() }
        // Le Wi-Fi revient : on n'attend pas le prochain essai, qui peut être dans deux minutes.
        let reseau = NWPathMonitor()
        reseau.pathUpdateHandler = { [weak self] chemin in
            guard chemin.status == .satisfied else { return }
            Task { @MainActor in
                guard let self, self.echecs > 0 else { return }
                self.battreMaintenant()
            }
        }
        reseau.start(queue: .main)
        self.reseau = reseau
    }

    /// Les événements des capteurs (les vrais, même si une famille de réactions est coupée).
    func recevoir(_ evenement: EvenementSysteme) {
        let avant = presence.presence
        let etaitOuverte = presence.sessionOuverte
        if case .inactivite = evenement { inactif = true }
        if case .retourUtilisateur = evenement { inactif = false }
        presence.recevoir(evenement)
        if etaitOuverte, !presence.sessionOuverte {
            conservation.compteurs.dernierSigne = horloge()
            tri.partir()
        } else if !etaitOuverte, presence.sessionOuverte {
            verifierVoyage()
            derniereMeteo = nil   // les flocons tombent à l'ouverture de session
            minute()
        }
        if presence.presence != avant { battreMaintenant() }
    }

    /// Le profil a changé (objet, stade, nom) : les amis le verront bientôt.
    func recevoir(_ profil: ProfilCreature) {
        self.profil = profil
        envoiProfil?.cancel()
        envoiProfil = Task { [weak self] in
            try? await Task.sleep(for: .seconds(ReglagesReseau.delaiEnvoiProfil))
            guard !Task.isCancelled else { return }
            await self?.envoyerProfil()
        }
    }

    /// L'app se ferme : les amis le savent tout de suite.
    func quitter() async {
        conservation.compteurs.dernierSigne = horloge()
        boucle?.cancel()
        await visites?.quitter()
        guard let client, compte != nil else { return }
        try? await client.executer("battement", ["presence": Presence.horsLigne.rawValue])
    }

    // MARK: - Signal de vie

    private func lancerBoucle() {
        boucle?.cancel()
        retrouve = compte == nil
        boucle = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.battre()
                // Écran verrouillé ou veille : « je pars » est dit, silence jusqu'au retour.
                guard self.presence.sessionOuverte else { return }
                let attente = self.prochainBattement
                try? await Task.sleep(for: .seconds(attente))
            }
        }
    }

    private var prochainBattement: TimeInterval {
        Self.prochainBattement(echecs: echecs, presence: presence.presence, amis: amis)
    }

    static func prochainBattement(echecs: Int, presence: Presence, amis: [Ami]) -> TimeInterval {
        if echecs > 0 { return min(ReglagesReseau.battementCalme * pow(2, Double(echecs - 1)), ReglagesReseau.battementMaxEnPanne) }
        guard amis.contains(where: { $0.presence != .horsLigne }) else { return ReglagesReseau.battementSeul }
        return presence == .enLigne && amis.contains(where: \.estLa) ? ReglagesReseau.battementProche : ReglagesReseau.battementCalme
    }

    private func battreMaintenant() {
        guard boucle != nil else { return }
        lancerBoucle()
    }

    /// Un battement après l'autre, jamais deux en même temps ; un appel pendant un battement en refait un ensuite
    /// (la présence a pu changer entre-temps).
    func battre() async {
        guard let client, client.aUneSession else { return }
        guard !battementEnCours else { battreEncore = true; return }
        battementEnCours = true
        defer { battementEnCours = false }
        repeat {
            battreEncore = false
            // Dans sa propre tâche : relancer la boucle n'annule pas un envoi déjà parti.
            await Task { await self.unBattement(client) }.value
        } while battreEncore
    }

    private func unBattement(_ client: ClientSupabase) async {
        let dehors = !presence.sessionOuverte
        let signaux = tri.signauxAConfirmer
        let messages = tri.messagesAConfirmer
        do {
            var b: Battement = try await client.appeler("battement", [
                "presence": presence.presence.rawValue,
                "recus": signaux.map { $0 }, "messages_recus": messages.map(\.uuidString),
            ])
            echecs = 0
            if enPanne { enPanne = false }
            if retrouve { retrouve = false }
            if compte != b.moi { compte = b.moi }
            if demandes != b.demandes { demandes = b.demandes }
            conservation.carnet = Carnet(moi: b.moi, amis: b.amis.map(\.ami))
            tri.confirmer(signaux: signaux, messages: messages)
            await visites?.nettoyerAuLancement()
            // Écran verrouillé ou veille : rien ne s'anime, tout attendra dans la boîte aux lettres.
            guard !dehors, presence.sessionOuverte else { return }
            // Ouverts pendant que le réseau était coupé : le serveur ne le sait pas encore.
            b.messages.removeAll { conservation.attente.lus.contains($0.id) }
            let evenements = tri.trier(b, maintenant: horloge())
            evenements.forEach(noter)
            evenements.forEach { versCreature?($0) }
            await envoyerProfil()   // ne fait rien s'il est déjà à jour
            await envoyerCeQuiAttend()
        } catch ErreurReseau.refus("sans_profil") {
            // Une inscription interrompue avant la fin : le compte vide ne reste pas sur le serveur.
            try? await client.executer("supprimer_compte")
            aDemenage = compte != nil
            fermerCompte()
        } catch ErreurReseau.nonConnecte {
            aDemenage = compte != nil
            fermerCompte()
        } catch {
            echecs += 1
            if !enPanne { enPanne = true }
        }
    }

    /// Les mots écrits et les cartes ouvertes sans réseau. S'arrête au premier échec, et reprend au signal de vie suivant.
    private func envoyerCeQuiAttend() async {
        guard let client, !videAttente, !conservation.attente.estVide else { return }
        videAttente = true
        defer { videAttente = false }
        while let id = conservation.attente.lus.first {
            do { try await client.executer("lire_message", ["id": id.uuidString]) } catch ErreurReseau.refus {} catch { return }
            conservation.attente.lus.removeAll { $0 == id }
        }
        while let garde = conservation.attente.brouillons.first {
            do {
                try await porter(garde.brouillon, client)
            } catch ErreurReseau.refus(let mot) {
                versCreature?(.envoi(id: garde.id, .echec(ErreurReseau.refus(mot).phrase)))
            } catch { return }
            conservation.attente.brouillons.removeAll { $0.id == garde.id }
        }
    }

    /// Tient à jour ce que montrent la fiche, les compteurs et les objets.
    private func noter(_ evenement: EvenementSocial) {
        switch evenement {
        case .amis(let nouveaux):
            amis = nouveaux
            if !nouveaux.isEmpty, !conservation.compteurs.aEuUnAmi {
                conservation.compteurs.aEuUnAmi = true
                surFaits?()
            }
        case .message(let mot):
            compterMotsRecus(1)
            lier(mot.expediteur.id) { $0.mots += 1 }
        case .boiteAuxLettres(let mots):
            compterMotsRecus(mots.count)
            for mot in mots { lier(mot.expediteur.id) { $0.mots += 1 } }
        case .visiteCommence(let visite): debutsVisite[visite.id] = horloge()
        case .visiteFinie(let visite, _): finirVisite(visite)
        case .tocToc: conservation.compteurs.semaine.tocTocs += 1
        default: break
        }
    }

    private func lier(_ ami: UUID, _ modifier: (inout LienAmi) -> Void) {
        var lien = liens[ami] ?? LienAmi()
        modifier(&lien)
        liens[ami] = lien
        conservation.liens[ami.uuidString] = lien
    }

    /// Une visite qui avait commencé : elle compte pour le lien, et laisse un souvenir.
    private func finirVisite(_ visite: Visite) {
        guard let debut = debutsVisite.removeValue(forKey: visite.id) else { return }
        let minutes = Int(horloge().timeIntervalSince(debut) / 60)
        lier(visite.ami.id) { $0.visites += 1; $0.minutes += minutes }
        let duree = minutes < 1 ? "moins d'une minute" : "\(minutes) min"
        surSouvenir?(visite.role == .hote ? "Visite de \(visite.ami.pseudo), \(duree)" : "Chez \(visite.ami.pseudo), \(duree)")
    }

    private func compterMotsRecus(_ n: Int) {
        conservation.compteurs.semaine.motsRecus += n
        conservation.compteurs.totalMotsRecus += n
        surFaits?()
    }

    private func envoyerProfil() async {
        guard let client, let compte, let profil, profil != profilEnvoye else { return }
        do {
            try await majProfil(client, compte: compte, profil: profil)
            profilEnvoye = profil
        } catch {}   // repart au prochain signal de vie
    }

    private func majProfil(_ client: ClientSupabase, compte: MonCompte, profil: ProfilCreature) async throws {
        try await client.executer("maj_profil", [
            "pseudo": compte.pseudo, "statut": compte.statut ?? NSNull(), "fantome": compte.fantome,
            "creature": try Self.json(CreatureEchangee(profil)), "sauvegarde": try Self.json(Sauvegarde(profil)),
        ])
    }

    private static func json(_ valeur: some Encodable) throws -> Any {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(valeur))
    }

    // MARK: - Compte (les erreurs remontent à l'interface, qui montre leur `phrase`)

    func creerCompte(pseudo: String) async throws {
        guard let client, let profil else { throw ErreurReseau.inattendue }
        if !client.aUneSession { try await client.ouvrirCompte() }
        let cree: CompteCree = try await client.appeler("creer_profil", [
            "pseudo": pseudo, "creature": try Self.json(CreatureEchangee(profil)),
        ])
        compte = MonCompte(id: cree.id, code: cree.code, pseudo: cree.pseudo, statut: nil, fantome: false, secours: false)
        aDemenage = false
        lancerBoucle()
    }

    /// Nouveau Mac : rend la créature retrouvée, que `App/` remet dans la mémoire.
    func recuperer(code: String) async throws -> ProfilCreature {
        guard let client else { throw ErreurReseau.inattendue }
        if !client.aUneSession { try await client.ouvrirCompte() }
        do {
            let retrouve: CompteRetrouve = try await client.appeler("recuperer", ["code": code])
            compte = MonCompte(id: retrouve.id, code: retrouve.code, pseudo: retrouve.pseudo,
                               statut: retrouve.statut, fantome: false, secours: false)
            let profil = retrouve.profil(maintenant: horloge())
            self.profil = profil
            aDemenage = false
            lancerBoucle()
            return profil
        } catch {
            if compte == nil {
                // Ne laisse pas un compte vide derrière soi. Seulement si le code est refusé : sur une autre erreur,
                // la créature est peut-être déjà passée sur ce compte.
                if case ErreurReseau.refus("code_inconnu") = error { try? await client.executer("supprimer_compte") }
                client.oublierSession()
            }
            throw error
        }
    }

    func codeDeSecours() async throws -> String {
        guard let client else { throw ErreurReseau.inattendue }
        let code: String = try await client.appeler("creer_code_secours")
        compte?.secours = true
        return code
    }

    func supprimerCompte() async throws {
        guard let client else { return }
        try await client.executer("supprimer_compte")
        fermerCompte()
    }

    func changer(_ modifier: (inout MonCompte) -> Void) async throws {
        guard let client, var nouveau = compte, let profil else { return }
        modifier(&nouveau)
        try await majProfil(client, compte: nouveau, profil: profil)
        let statutChange = nouveau.statut != compte?.statut
        compte = nouveau
        if statutChange { versCreature?(.statut(nouveau.statut)) }
        battreMaintenant()
    }

    private func fermerCompte() {
        boucle?.cancel()
        boucle = nil
        client?.oublierSession()
        demandes.forEach { versCreature?(.demandeAmiFinie(id: $0.id)) }
        (compte, amis, demandes, enPanne, retrouve) = (nil, [], [], false, false)
        (conservation.carnet, conservation.attente) = (nil, Attente())
        tri = TriDesArrivees()
        profilEnvoye = nil
        versCreature?(.amis([]))
        versCreature?(.statut(nil))
    }

    // MARK: - Amis

    /// Rend vrai si l'ami est ajouté tout de suite (il avait déjà demandé de son côté).
    func demanderAmi(code: String) async throws -> Bool {
        guard let client else { throw ErreurReseau.inattendue }
        let resultat: String = try await client.appeler("demander_ami", ["code": code])
        if resultat == "code_inconnu" { throw ErreurReseau.refus(resultat) }
        battreMaintenant()
        return resultat == "ami"
    }

    func repondreDemande(_ id: UUID, accepter: Bool) async throws {
        guard let client else { return }
        try await client.executer("repondre_demande", ["ami": id.uuidString, "accepter": accepter])
        demandes.removeAll { $0.id == id }
        battreMaintenant()
    }

    static let schemaInvitation = "pokemac"

    func lienInvitation() async throws -> URL {
        guard let client else { throw ErreurReseau.inattendue }
        let jeton: String = try await client.appeler("creer_invitation")
        guard let url = URL(string: "\(Self.schemaInvitation)://invitation/\(jeton)") else { throw ErreurReseau.inattendue }
        return url
    }

    static func jeton(depuis url: URL) -> String? {
        guard url.scheme == schemaInvitation, url.host() == "invitation" else { return nil }
        let jeton = url.lastPathComponent
        return jeton.count == 32 && jeton.allSatisfy(\.isHexDigit) ? jeton : nil
    }

    /// Rend le pseudo du nouvel ami.
    func accepterInvitation(_ jeton: String) async throws -> String {
        guard let client else { throw ErreurReseau.inattendue }
        let pseudo: String = try await client.appeler("accepter_invitation", ["jeton": jeton])
        battreMaintenant()
        return pseudo
    }

    func retirer(_ ami: UUID, bloquer: Bool) async throws {
        guard let client else { return }
        try await client.executer("retirer_ami", ["ami": ami.uuidString, "bloquer": bloquer])
        amis.removeAll { $0.id == ami }
        battreMaintenant()
    }

    func tocToc(_ ami: UUID) async throws {
        guard let client else { return }
        try await client.executer("toc_toc", ["ami": ami.uuidString])
        conservation.compteurs.semaine.tocTocs += 1
        if let chez = amis.first(where: { $0.id == ami }) { versCreature?(.tocTocParti(chez: chez)) }
    }

    var visiteEnCours: Bool { visites?.enVisite == true }

    func repondreVisite(_ id: UUID, accepter: Bool) async throws {
        try await visites?.repondre(id, accepter: accepter)
    }

    /// « Aller voir » : la demande part, et la créature attend la réponse de l'ami.
    func allerVoir(_ ami: UUID) async throws {
        guard let visites else { throw ErreurReseau.inattendue }
        guard let chez = amis.first(where: { $0.id == ami }) else { throw ErreurReseau.refus("pas_ami") }
        try await visites.allerVoir(chez)
    }

    func jeterMot(_ id: UUID) {
        conservation.jeter(id)
        motsGardes = conservation.mots
    }

    // MARK: - Demandes de la créature (A → B)

    func recevoir(_ demande: DemandeSociale) {
        switch demande {
        case .envoyer(let brouillon): Task { await envoyer(brouillon) }
        case .lu(let id):
            conservation.attente.lus.append(id)
            Task { await envoyerCeQuiAttend() }
        case let .reagir(reaction, ami, message):
            discretement("reagir", ["ami": ami.uuidString, "message": message.uuidString, "reaction": reaction.rawValue])
        case .garder(let message):
            conservation.garder(message)
            motsGardes = conservation.mots
        case .signaler(let id): discretement("signaler", ["message": id.uuidString])
        case .bloquer(let ami): tenter { try await self.retirer(ami, bloquer: true) }
        case let .repondreDemandeAmi(id, accepter): tenter { try await self.repondreDemande(id, accepter: accepter) }
        case .ouvrirRecap: ouvrirRecap?()
        case .ajouterAmi: ouvrirAmis?()
        case .allerVoir(let ami): tenter { try await self.allerVoir(ami) }
        case let .repondreVisite(id, accepter): tenter { try await self.visites?.repondre(id, accepter: accepter) }
        case .programmer(let brouillon, let le):
            conservation.programmes.append(MotProgramme(mot: BrouillonGarde(brouillon), le: le))
            envoyerLesProgrammes()
        case .rentrer: Task { await visites?.rentrer() }
        case .monEtat(let etat): visites?.etat(etat)
        }
    }

    private func envoyer(_ b: Brouillon) async {
        guard let client else { return }
        do {
            try await porter(b, client)
            battreMaintenant()
        } catch ErreurReseau.horsConnexion, ErreurReseau.inattendue {
            conservation.attente.garder(b)
            versCreature?(.envoi(id: b.id, .attendLeReseau))
            battreMaintenant()   // confirme la panne, puis réessaie de plus en plus rarement
        } catch {
            versCreature?(.envoi(id: b.id, .echec((error as? ErreurReseau ?? .inattendue).phrase)))
        }
    }

    private func porter(_ b: Brouillon, _ client: ClientSupabase) async throws {
        let mode: String = try await client.appeler("envoyer_message", [
            "id": b.id.uuidString, "a": b.destinataire.uuidString, "texte": b.texte,
            "papier": b.papier.rawValue, "emoji": b.emoji ?? NSNull(),
        ])
        conservation.compteurs.semaine.motsEnvoyes += 1
        lier(b.destinataire) { $0.mots += 1 }
        versCreature?(.envoi(id: b.id, mode == "direct" ? .enRoute : .deposeDansSaBoite))
    }

    /// Demandé depuis une bulle ou une carte, où rien d'autre ne montrerait un échec : c'est elle qui le dit.
    private func tenter(_ action: @escaping @MainActor () async throws -> Void) {
        Task {
            do { try await action() } catch { versCreature?(.souci((error as? ErreurReseau ?? .inattendue).phrase)) }
        }
    }

    /// Pour ce qui peut échouer sans gêner personne ; un nouvel essai si le réseau manquait.
    private func discretement(_ fonction: String, _ parametres: [String: Any]) {
        guard let client else { return }
        Task {
            for essai in 0..<3 {
                do {
                    try await client.executer(fonction, parametres)
                    return
                } catch ErreurReseau.horsConnexion {
                    try? await Task.sleep(for: .seconds(20 * (essai + 1)))
                } catch { return }
            }
        }
    }

    // MARK: - Les rendez-vous (voyage, récap, santé, météo)

    func regler(rappels: Set<RappelSante>, ville: VilleMeteo?) {
        sante.actifs = rappels
        guard ville != self.ville else { return }
        self.ville = ville
        derniereMeteo = nil
        if ville == nil { versCreature?(.meteo(.autre)) } else { releverMeteo() }
    }

    /// Les mots dont l'heure est venue partent comme n'importe quel autre.
    private func envoyerLesProgrammes() {
        let maintenant = horloge()
        let prets = conservation.programmes.filter { $0.le <= maintenant }
        guard !prets.isEmpty else { return }
        conservation.programmes.removeAll { $0.le <= maintenant }
        for programme in prets { Task { await envoyer(programme.mot.brouillon) } }
    }

    private func minute() {
        envoyerLesProgrammes()
        let maintenant = horloge()
        if let rappel = sante.avancer(maintenant: maintenant, present: presence.sessionOuverte && !inactif) {
            versCreature?(.rappel(rappel))
        }
        guard presence.sessionOuverte else { return }
        conservation.compteurs.dernierSigne = maintenant
        if Recap.estPret(maintenant: maintenant, dernier: conservation.compteurs.dernierRecap, calendrier: .current), !inactif {
            conservation.compteurs.nouvelleSemaine(le: maintenant)
            versCreature?(.recapPret)
        }
        releverMeteo()
    }

    private func releverMeteo() {
        let maintenant = horloge()
        guard let ville, maintenant.timeIntervalSince(derniereMeteo ?? .distantPast) >= ReglagesReseau.intervalleMeteo else { return }
        derniereMeteo = maintenant
        Task {
            guard let meteo = try? await ServiceMeteo.actuelle(ville), self.ville == ville else { return }
            versCreature?(.meteo(meteo))
        }
    }

    /// De retour devant le Mac : était-elle en voyage ?
    private func verifierVoyage() {
        let maintenant = horloge()
        defer { conservation.compteurs.dernierSigne = maintenant }
        var hasard = SystemRandomNumberGenerator()
        guard profil != nil, let debut = conservation.compteurs.dernierSigne,
              let destination = SuiviVoyage.destination(absence: maintenant.timeIntervalSince(debut),
                                                        derniere: voyages.first?.destination, hasard: &hasard)
        else { return }
        versCreature?(.departVoyage)
        Task {
            var croise: CreatureEchangee?
            if let client, client.aUneSession {
                let date = ISO8601DateFormatter().string(from: debut)
                croise = (try? await client.appeler("retour_voyage", ["debut": date]) as CreatureEchangee?) ?? nil
            }
            let voyage = Voyage(destination: destination, retourLe: maintenant, amiCroise: croise?.creature)
            conservation.noter(voyage)
            conservation.compteurs.semaine.voyages += 1
            voyages = conservation.voyages
            versCreature?(.retourVoyage(voyage))
        }
    }

    func recap(semaine: (joursActifs: Int, nuits: Int, caresses: Int)) -> Recap {
        let c = conservation.compteurs.derniere ?? conservation.compteurs.semaine
        return Recap(joursActifs: semaine.joursActifs, nuits: semaine.nuits, caresses: semaine.caresses,
                     motsEnvoyes: c.motsEnvoyes, motsRecus: c.motsRecus, tocTocs: c.tocTocs, voyages: c.voyages)
    }
}
