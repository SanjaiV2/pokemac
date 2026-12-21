import AppKit
import SwiftUI

/// Point d'entrée de l'app : branche les deux moitiés (A = la créature, B = les systèmes).
/// La seule « scène » SwiftUI est l'icône de la barre de menu ; le reste est créé par le délégué.
@main
struct PokeMacApp: App {
    @NSApplicationDelegateAdaptor(DelegueApp.self) private var delegue

    var body: some Scene {
        MenuBarExtra("PokéMac", systemImage: "pawprint.fill") {
            MenuBarre(actions: delegue.actions)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class DelegueApp: NSObject, NSApplicationDelegate {
    private let creature = ControleurCreature()
    /// Le menu du clic droit (B).
    private let menu = MenuCreature()
    private let accueil = FenetreAccueil()
    /// La mémoire locale de B (SwiftData, sur le Mac uniquement) : profil, jours actifs, curseurs, stats.
    private let memoire = DelegueApp.ouvrirMemoire()
    /// La fiche de la créature (B), ouverte au double-clic.
    private lazy var fiche = FenetreFiche(memoire: memoire, social: social)
    /// Les amis, les voyages, la santé et la météo (B).
    private let social = ServiceSocial()
    private let journal = FenetreRecap()
    private let raccourci = RaccourciGlobal()
    /// Les réglages de l'utilisateur (B), gardés d'un lancement à l'autre.
    private let reglages = ModeleReglages()
    private lazy var fenetreReglages = FenetreReglages(modele: reglages, modeleFiche: fiche.modele)
    /// La fenêtre « Amis » (B) : la liste, les demandes, le compte.
    private lazy var fenetreAmis = FenetreAmis(modele: reglages, modeleFiche: fiche.modele, social: social)
    /// Les capteurs de B : leurs événements vont au cerveau de la créature (sauf les familles de
    /// réactions coupées dans les réglages) et à la mémoire (toujours, pour des statistiques justes).
    private lazy var capteurs = CentraleCapteurs { [weak self] evenement in
        guard let self else { return }
        if let filtre = self.reglages.filtrer(evenement) { self.creature.recevoir(filtre) }
        self.memoire?.recevoir(evenement)
        self.social.recevoir(evenement)
    }
    /// Vrai une fois la créature née (après l'accueil si c'est la première fois).
    private var nee = false
    /// Vrai dès la première naissance : la créature et les capteurs tournent, une nouvelle naissance les garde.
    private var demarree = false

    /// Les actions des deux menus (barre de menu et clic droit).
    lazy var actions = ActionsMenu(
        basculerCreature: { [weak self] in self?.basculerCreature() },
        cacherUneHeure: { [weak self] in
            guard let self, self.nee else { return }
            self.creature.cacherPendant(ReglagesPreferences.dureeCacher)
        },
        ecrireUnMot: { [weak self] in self?.ecrireUnMot() },
        courrier: ({ [weak self] in self?.creature.facteur.etat.aLire ?? 0 }, { [weak self] in self?.creature.recevoir(.lireCourrier) }),
        demandes: ({ [weak self] in self?.social.demandes.count ?? 0 }, { [weak self] in self?.ouvrirAmis() }),
        ouvrirAmis: { [weak self] in self?.ouvrirAmis() },
        visite: ({ [weak self] in self?.creature.facteur.enVisite ?? false }, { [weak self] in self?.creature.facteur.rentrerDeVisite() }),
        ouvrirFiche: { [weak self] in self?.ouvrirFiche() },
        ouvrirReglages: { [weak self] in self?.fenetreReglages.ouvrir() },
        quitter: { DelegueApp.quitter() },
        outilsDeTest: outilsDeTest(),
        modeleFiche: fiche.modele
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        creature.surDemande = { [weak self] demande in
            switch demande {
            case let .ouvrirFiche(x, y): self?.fiche.ouvrir(x: x, y: y)
            case let .ouvrirMenu(x, y): self?.menu.afficher(x: x, y: y)
            }
        }
        menu.actions = actions
        brancherAmis()
        // Réglages changés : le cerveau suit tout de suite.
        reglages.versCreature = { [weak self] evenement in self?.creature.recevoir(evenement) }
        reglages.oublierCreneau = { [weak self] in self?.creature.cerveau.oublierCreneau() }
        reglages.surEffacerProfil = { [weak self] in self?.recommencer() }
        // Le profil change (jour actif, stade, objet, souvenir…) : la fiche se rafraîchit.
        // La créature s'habille ou grandit tout de suite, et les amis la verront changée.
        memoire?.surChangement = { [weak self] profil in
            guard let self else { return }
            self.fiche.modele.mettreAJour(profil)
            self.social.recevoir(profil)
            if self.nee { self.creature.recevoir(.profilChange(profil)) }
        }
        creature.surCaresse = { [weak self] in self?.memoire?.noterCaresse() }
        memoire?.demarrer()
        // Une créature née avec l'ancien stockage provisoire passe dans la mémoire (une seule fois).
        if let memoire, memoire.profil == nil, let ancien = StockageProvisoire.charger() {
            memoire.reprendre(ancien)
            if memoire.profil != nil { StockageProvisoire.effacer() }
        }
        // Profil existant (curseurs, objets, souvenirs) : elle revient. Sinon, l'écran d'accueil.
        if let profil = memoire?.profil {
            naitre(profil, nouvelle: false)
        } else {
            ouvrirAccueil()
        }
    }

    private func ouvrirAccueil() {
        accueil.ouvrir { [weak self] choix in
            guard let self else { return }
            let profil = self.memoire?.creerProfil(espece: choix.espece, teinte: choix.teinte, nom: choix.nom)
                // Mémoire illisible : elle vit quand même, mais ne sera pas gardée.
                ?? Naissance.profil(espece: choix.espece, nom: choix.nom, teinte: choix.teinte,
                                    brillante: false, le: Date())
            self.naitre(profil, nouvelle: true)
        }
    }

    /// « Effacer le profil » confirmé : la créature s'en va et l'accueil revient tout de suite.
    private func recommencer() {
        memoire?.effacerProfil()
        guard nee else { return }
        nee = false
        creature.partir()
        ouvrirAccueil()
    }

    private static func ouvrirMemoire() -> Memoire? {
        do {
            return try Memoire()
        } catch {
            print("[Mémoire] base locale impossible à ouvrir : \(error)")
            return nil
        }
    }

    private func naitre(_ profil: ProfilCreature, nouvelle: Bool) {
        if demarree {
            creature.renaitre(profil)
        } else {
            creature.appliquer(profil)
            creature.demarrer()
            capteurs.demarrer()
            demarree = true
        }
        nee = true
        social.recevoir(profil)
        social.demarrer()
        appliquer(reglages.preferences)
        if nouvelle { creature.direBulle(profil.couleur.brillante ? "✨" : "👋") }
    }

    // MARK: - Amis, rappels, météo

    private func brancherAmis() {
        social.versCreature = { [weak self] evenement in
            guard let self, self.nee else { return }
            self.notifier(evenement)
            self.creature.recevoir(evenement)
        }
        creature.surDemandeSociale = { [weak self] demande in self?.social.recevoir(demande) }
        social.surFaits = { [weak self] in self?.memoire?.progresser() }
        social.ouvrirAmis = { [weak self] in self?.ouvrirAmis() }
        social.surSouvenir = { [weak self] texte in self?.memoire?.ajouterSouvenir(texte) }
        social.ouvrirRecap = { [weak self] in
            guard let self, let creature = self.fiche.modele.contenu else { return }
            self.journal.ouvrir(self.social.recap(semaine: self.memoire?.semaine() ?? (0, 0, 0)), creature: creature)
        }
        fiche.modele.actions = ActionsAmis(
            ecrire: { [weak self] ami in self?.creature.recevoir(.ecrire(a: ami)) },
            allerVoir: { [weak self] ami in self?.creature.facteur.allerVoir(ami) },
            relire: { [weak self] mot in self?.creature.recevoir(.ouvrirCarte(mot)) },
            revoir: { [weak self] voyage in self?.creature.recevoir(.ouvrirVoyage(voyage)) },
            ouvrirAmis: { [weak self] in self?.ouvrirAmis() },
            remplacer: { [weak self] profil in self?.memoire?.enregistrer(profil) }
        )
        NotificationsMac.brancher { [weak self] in self?.creature.recevoir(.lireCourrier) }
        reglages.surPreferences = { [weak self] preferences in self?.appliquer(preferences) }
        memoire?.faitsSociaux = { [weak self] in
            let compteurs = self?.social.conservation.compteurs
            return (compteurs?.aEuUnAmi ?? false, compteurs?.totalMotsRecus ?? 0)
        }
    }

    private func appliquer(_ preferences: PreferencesUtilisateur) {
        guard nee else { return }
        social.regler(rappels: preferences.rappels, ville: preferences.ville)
        capteurs.activer(telechargements: preferences.telechargements, clavier: preferences.clavier)
        raccourci.installer(preferences.raccourci) { [weak self] in self?.ecrireUnMot() }
    }

    private func notifier(_ evenement: EvenementSocial) {
        guard reglages.preferences.notifications, creature.estCachee else { return }
        switch evenement {
        case .message(let mot): NotificationsMac.annoncer([mot])
        case .boiteAuxLettres(let mots): NotificationsMac.annoncer(mots)
        default: break
        }
    }

    private func ecrireUnMot() {
        guard nee else { return }
        creature.recevoir(.ecrire(a: nil))
    }

    private func ouvrirAmis() {
        guard nee else { return }
        fenetreAmis.ouvrir()
    }

    private func ouvrirFiche() {
        guard nee else { return }
        let cadre = creature.cadreCreature
        fiche.ouvrir(x: cadre.midX, y: cadre.maxY)
    }

    /// Une invitation `pokemac://invitation/…` : rien ne se passe sans un oui dans l'onglet « Amis ».
    func application(_ application: NSApplication, open urls: [URL]) {
        guard let jeton = urls.lazy.compactMap(ServiceSocial.jeton).first else { return }
        fiche.modele.invitation = jeton
        ouvrirAmis()
    }

    /// Les amis la voient partir tout de suite, sans jamais retarder la fermeture.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard social.compte != nil else { return .terminateNow }
        let adieu = Task { await social.quitter() }
        Task {
            await withTaskGroup(of: Void.self) { groupe in
                groupe.addTask { await adieu.value }
                groupe.addTask { try? await Task.sleep(for: .seconds(ReglagesReseau.delaiAdieu)) }
                await groupe.next()
                groupe.cancelAll()
                NSApp.reply(toApplicationShouldTerminate: true)
            }
        }
        return .terminateLater
    }

    // MARK: - Menus

    /// Cachée à la demande → elle revient ; sinon elle se cache jusqu'à nouvel ordre.
    private func basculerCreature() {
        guard nee else { return }
        if creature.absences.contains(.demande) {
            creature.tacheRetour?.cancel()
            creature.reapparaitre(.demande)
        } else {
            creature.cacher(.demande)
        }
    }

    /// Quitter doit marcher à coup sûr : si quelque chose retient l'app (fenêtre qui refuse de
    /// se fermer…), on ferme quand même après un court délai. La mémoire est déjà enregistrée
    /// à chaque changement.
    private static func quitter() {
        NSApp.terminate(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + ReglagesPreferences.delaiQuitterForce) { exit(0) }
    }

    /// Le panneau de test et les plateformes : seulement dans le build de debug.
    private func outilsDeTest() -> [(titre: String, coche: () -> Bool, action: () -> Void)] {
        #if DEBUG
        let panneau = PanneauDebug(envoyer: { [weak self] evenement in self?.creature.recevoir(evenement) },
                                   envoyerSocial: { [weak self] evenement in self?.creature.recevoir(evenement) })
        return [
            ("Panneau de test…", { false }, { panneau.ouvrir() }),
            ("Afficher les plateformes", { [weak self] in self?.creature.afficherPlateformes ?? false },
             { [weak self] in self?.creature.afficherPlateformes.toggle() }),
        ]
        #else
        return []
        #endif
    }
}
