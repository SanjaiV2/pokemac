// La mémoire locale de la créature (SwiftData), sur le Mac uniquement.
//  - garde le `ProfilCreature` du Contrat (un seul) ;
//  - compte le temps éveillé et le temps d'usage par catégorie, jour par jour ;
//  - ajoute les « jours actifs » au profil (30 min de Mac éveillé avec l'app ouverte) ;
//  - fait évoluer les curseurs de personnalité une fois par journée terminée (±2 max) ;
//  - fait grandir la créature (stades) et lui donne ses objets dès que la condition est remplie.
// Elle écoute les événements des capteurs via `recevoir(_:)`.

import AppKit
import SwiftData

final class Memoire {
    let conteneur: ModelContainer
    private var contexte: ModelContext { conteneur.mainContext }
    private var compteur: CompteurActivite
    private var minuteur: Timer?
    private var observateurFin: NSObjectProtocol?
    private let horloge: () -> Date
    private let calendrier: Calendar
    private let aleatoire: () -> Double
    private var dernierJourEntretenu: Date?

    /// Appelé (sur le fil principal) avec le nouveau profil chaque fois qu'il change : naissance,
    /// jour actif, stade, objet gagné, porté ou retiré, souvenir, évolution des curseurs.
    /// Un seul abonné : `App/` le branche et fait suivre à qui en a besoin (la fiche aujourd'hui ;
    /// A pourra s'en servir pour la cérémonie de stade et l'affichage des objets).
    var surChangement: ((ProfilCreature) -> Void)?
    /// Premier ami et mots reçus, comptés par `Reseau/` : ils débloquent le badge d'ami et le ballon.
    var faitsSociaux: () -> (aEuUnAmi: Bool, motsRecus: Int) = { (false, 0) }

    /// - Parameters:
    ///   - url: fichier de la base (nil = emplacement par défaut, dans le conteneur de l'app).
    ///   - enMemoire: base jetable, pour les tests.
    ///   - horloge, calendrier, aleatoire: remplaçables pour les tests (`aleatoire` rend un nombre dans 0..<1).
    init(url: URL? = nil, enMemoire: Bool = false,
         horloge: @escaping () -> Date = Date.init, calendrier: Calendar = .current,
         aleatoire: @escaping () -> Double = { Double.random(in: 0..<1) }) throws {
        let configuration: ModelConfiguration
        if enMemoire {
            configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        } else if let url {
            configuration = ModelConfiguration(url: url)
        } else {
            configuration = ModelConfiguration("PokeMac")
        }
        conteneur = try ModelContainer(for: ProfilStocke.self, JourneeStockee.self, configurations: configuration)
        conteneur.mainContext.autosaveEnabled = false
        self.horloge = horloge
        self.calendrier = calendrier
        self.aleatoire = aleatoire
        compteur = CompteurActivite(debut: horloge(), calendrier: calendrier)
    }

    // MARK: - Profil

    /// Le profil de la créature, ou nil avant l'écran d'accueil.
    var profil: ProfilCreature? { profilStocke?.profil }

    /// Naissance de la créature (écran d'accueil) : curseurs de départ selon l'espèce,
    /// variante brillante tirée ici et seulement ici (`Reglages.chanceBrillante`), anniversaire = maintenant.
    /// `brillante` et `anniversaire` ne servent qu'à reprendre une créature déjà née.
    @discardableResult
    func creerProfil(espece: Espece, teinte: Couleur.Teinte, nom: String,
                     brillante: Bool? = nil, anniversaire: Date? = nil) -> ProfilCreature {
        let p = ProfilCreature(
            espece: espece,
            couleur: Couleur(teinte: teinte, brillante: brillante ?? (aleatoire() < Reglages.chanceBrillante)),
            nom: nom,
            anniversaire: anniversaire ?? horloge(),
            curseurs: EvolutionPersonnalite.initiale(pour: espece),
            objetsGagnes: [],
            objetsPortes: [],
            stade: .bebe,
            joursActifs: 0,
            souvenirs: []
        )
        if let ancien = profilStocke { contexte.delete(ancien) }
        contexte.insert(ProfilStocke(p))
        // Si l'app tournait déjà depuis 30 min aujourd'hui, ce jour compte.
        verifierJourActif(calendrier.startOfDay(for: horloge()))
        progresser()
        sauvegarder()
        signaler()
        return profil ?? p
    }

    /// Reprend une créature née avant la mémoire (stockage provisoire de A) : même espèce, nom,
    /// couleur et anniversaire ; curseurs de départ de son espèce (ils n'étaient pas gardés).
    @discardableResult
    func reprendre(_ ancien: ProfilCreature) -> ProfilCreature {
        creerProfil(espece: ancien.espece, teinte: ancien.couleur.teinte, nom: ancien.nom,
                    brillante: ancien.couleur.brillante, anniversaire: ancien.anniversaire)
    }

    /// Efface le profil (l'accueil revient au prochain lancement). Les statistiques restent.
    func effacerProfil() {
        if let stocke = profilStocke { contexte.delete(stocke) }
        sauvegarder()
    }

    /// Enregistre un profil modifié (objets portés, stade…).
    func enregistrer(_ p: ProfilCreature) {
        if let stocke = profilStocke { stocke.mettreAJour(depuis: p) } else { contexte.insert(ProfilStocke(p)) }
        sauvegarder()
        signaler()
    }

    /// Ajoute un souvenir ; seuls les 10 derniers sont gardés.
    func ajouterSouvenir(_ texte: String) {
        guard var p = profil else { return }
        noter(texte, dans: &p)
        enregistrer(p)
    }

    /// Met un objet gagné ; enlève, si besoin, celui qui occupe la même place. Rend false si
    /// l'objet n'est pas gagné. (Pour la fiche : choisir ce qu'elle porte.)
    @discardableResult
    func porter(_ objet: Objet) -> Bool {
        guard var p = profil, Progression.porter(objet, dans: &p) else { return false }
        enregistrer(p)
        return true
    }

    /// Enlève un objet porté (il reste gagné).
    func retirer(_ objet: Objet) {
        guard var p = profil, p.objetsPortes.contains(objet) else { return }
        p.objetsPortes.removeAll { $0 == objet }
        enregistrer(p)
    }

    /// Une caresse (sert au curseur « câlin »), appelée par le geste de caresse de la créature.
    func noterCaresse() {
        let j = journee(calendrier.startOfDay(for: horloge()))
        j.caresses = (j.caresses ?? 0) + 1
        sauvegarder()
    }

    // MARK: - Activité

    /// Compte le temps qui passe toutes les minutes.
    func demarrer() {
        guard minuteur == nil else { return }
        let t = Timer.scheduledTimer(withTimeInterval: ReglagesMemoire.intervalleComptage, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.compter(enregistrer: true) }
        }
        t.tolerance = 5
        minuteur = t
        // Quand l'app quitte, on enregistre la dernière minute entamée.
        observateurFin = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.arreter() }
        }
        compter(enregistrer: true)
    }

    func arreter() {
        compter(enregistrer: true)
        minuteur?.invalidate()
        minuteur = nil
        if let observateurFin { NotificationCenter.default.removeObserver(observateurFin) }
        observateurFin = nil
    }

    /// À brancher sur les événements des capteurs.
    func recevoir(_ evenement: EvenementSysteme) {
        compter(enregistrer: false)          // clore la période précédente avec l'ancien état
        compteur.recevoir(evenement)
        switch evenement {
        case .veille, .verrouillage: sauvegarder()
        default: break
        }
    }

    /// Ajoute le temps écoulé, compte les jours actifs, fait évoluer les curseurs.
    func compter(enregistrer: Bool) {
        let maintenant = horloge()
        let inc = compteur.avancer(jusqua: maintenant)
        if let inc {
            let j = journee(inc.jour)
            j.secondesEveille += inc.secondesEveille
            if let c = inc.categorie {
                j.secondesParCategorie[c.rawValue, default: 0] += inc.secondesUsage
            }
            if inc.secondesUsage > 0 {
                let heure = calendrier.component(.hour, from: inc.debut)
                if ReglagesEvolution.heuresNuit.contains(heure) {
                    j.secondesNuit = (j.secondesNuit ?? 0) + inc.secondesUsage
                }
                if ReglagesEvolution.heuresMatinTot.contains(heure) {
                    j.secondesMatinTot = (j.secondesMatinTot ?? 0) + inc.secondesUsage
                }
            }
            verifierJourActif(inc.jour)
        }
        let aujourdhui = calendrier.startOfDay(for: maintenant)
        let nouveauJour = dernierJourEntretenu != aujourdhui
        if nouveauJour {
            appliquerCurseurs(avant: aujourdhui)
            purger(avant: aujourdhui)
            dernierJourEntretenu = aujourdhui
        }
        if inc != nil || nouveauJour { progresser() }
        if enregistrer { sauvegarder() }
    }

    // MARK: - Statistiques (restent sur le Mac)

    /// L'usage d'une journée (vide si rien n'a été compté).
    func usage(le date: Date) -> UsageJournee {
        journeeExistante(calendrier.startOfDay(for: date))?.usage ?? UsageJournee()
    }

    /// L'usage des `n` derniers jours, du plus ancien au plus récent (aujourd'hui inclus).
    func usage(derniersJours n: Int) -> [UsageJournee] {
        let aujourdhui = calendrier.startOfDay(for: horloge())
        return (0..<n).reversed().map { decalage in
            usage(le: calendrier.date(byAdding: .day, value: -decalage, to: aujourdhui) ?? aujourdhui)
        }
    }

    /// De quoi écrire le récap de la semaine : jours actifs, nuits après minuit, caresses.
    func semaine() -> (joursActifs: Int, nuits: Int, caresses: Int) {
        let aujourdhui = calendrier.startOfDay(for: horloge())
        let jours = (0..<7).compactMap { calendrier.date(byAdding: .day, value: -$0, to: aujourdhui) }
            .compactMap(journeeExistante)
        return (jours.filter(\.compteeActive).count,
                jours.filter { ($0.secondesNuit ?? 0) >= ReglagesEvolution.usageMinPlage }.count,
                jours.reduce(0) { $0 + ($1.caresses ?? 0) })
    }

    // MARK: - Interne

    private var profilStocke: ProfilStocke? {
        try? contexte.fetch(FetchDescriptor<ProfilStocke>()).first
    }

    private func journeeExistante(_ jour: Date) -> JourneeStockee? {
        var requete = FetchDescriptor<JourneeStockee>(predicate: #Predicate { $0.jour == jour })
        requete.fetchLimit = 1
        return try? contexte.fetch(requete).first
    }

    private func journee(_ jour: Date) -> JourneeStockee {
        if let j = journeeExistante(jour) { return j }
        let j = JourneeStockee(jour: jour)
        contexte.insert(j)
        return j
    }

    /// Le jour devient « actif » au passage des 30 min ; il est ajouté une seule fois au profil.
    private func verifierJourActif(_ jour: Date) {
        guard let j = journeeExistante(jour), !j.compteeActive,
              j.secondesEveille >= ReglagesMemoire.seuilJourActif,
              var p = profil else { return }
        j.compteeActive = true
        p.joursActifs += 1
        enregistrer(p)
    }

    /// Stade et objets : mis à jour dès que leur condition est remplie, avec un souvenir,
    /// puis enregistrés. Rien ne change (et rien n'est écrit) si aucune condition nouvelle n'est remplie.
    func progresser() {
        guard var p = profil else { return }
        let avant = p
        let stade = Progression.stade(joursActifs: p.joursActifs, actuel: p.stade)
        if stade != p.stade {
            p.stade = stade
            noter("\(p.nom) est maintenant \(Progression.nom(stade)) !", dans: &p)
        }
        let sociaux = faitsSociaux()
        let faits = FaitsVecus(joursActifs: p.joursActifs, aEuUnAmi: sociaux.aEuUnAmi,
                               motsRecus: sociaux.motsRecus, aujourdhui: horloge())
        let merites = Progression.objetsMerites(joursVecus(depuis: p.anniversaire), faits: faits, calendrier: calendrier)
        for objet in merites where !p.objetsGagnes.contains(objet) {
            p.objetsGagnes.append(objet)
            Progression.enfilerSiPlaceLibre(objet, dans: &p)
            noter("\(p.nom) a gagné \(Progression.nom(objet)).", dans: &p)
        }
        if p != avant { enregistrer(p) }
    }

    /// Les journées depuis la naissance (les objets se gagnent en vivant avec elle).
    private func joursVecus(depuis naissance: Date) -> [JourVecu] {
        let debut = calendrier.startOfDay(for: naissance)
        let requete = FetchDescriptor<JourneeStockee>(predicate: #Predicate { $0.jour >= debut },
                                                      sortBy: [SortDescriptor(\.jour)])
        let journees = (try? contexte.fetch(requete)) ?? []
        return journees.map {
            JourVecu(jour: $0.jour, actif: $0.compteeActive,
                     secondesNuit: $0.secondesNuit ?? 0, secondesMatinTot: $0.secondesMatinTot ?? 0,
                     secondesMusique: $0.secondesParCategorie[CategorieApp.musique.rawValue] ?? 0)
        }
    }

    private func noter(_ texte: String, dans p: inout ProfilCreature) {
        p.souvenirs.append(Souvenir(date: horloge(), texte: texte))
        p.souvenirs = Array(p.souvenirs.suffix(ReglagesMemoire.nombreSouvenirs))
    }

    /// Chaque journée terminée et active fait évoluer les curseurs une seule fois.
    /// Les journées d'avant la naissance de la créature ne comptent pas.
    private func appliquerCurseurs(avant aujourdhui: Date) {
        let requete = FetchDescriptor<JourneeStockee>(
            predicate: #Predicate { $0.jour < aujourdhui && !$0.curseursAppliques },
            sortBy: [SortDescriptor(\.jour)]
        )
        guard let journees = try? contexte.fetch(requete), !journees.isEmpty else { return }
        let stocke = profilStocke
        let naissance = stocke.map { calendrier.startOfDay(for: $0.anniversaire) }
        var change = false
        for j in journees {
            if let stocke, let naissance, j.jour >= naissance, j.compteeActive {
                var p = stocke.profil
                p.curseurs = EvolutionPersonnalite.evoluer(p.curseurs, apres: j.usage)
                change = change || p != stocke.profil
                stocke.mettreAJour(depuis: p)
            }
            j.curseursAppliques = true
        }
        if change {
            sauvegarder()
            signaler()
        }
    }

    private func signaler() {
        if let surChangement, let p = profil { surChangement(p) }
    }

    /// Les statistiques de plus de 90 jours sont effacées.
    private func purger(avant aujourdhui: Date) {
        guard let limite = calendrier.date(byAdding: .day, value: -ReglagesMemoire.conservationStats, to: aujourdhui)
        else { return }
        try? contexte.delete(model: JourneeStockee.self, where: #Predicate { $0.jour < limite })
    }

    private func sauvegarder() {
        guard contexte.hasChanges else { return }
        do { try contexte.save() } catch { print("[Mémoire] enregistrement impossible : \(error)") }
    }
}
