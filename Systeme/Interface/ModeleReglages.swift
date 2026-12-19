// Le modèle de la fenêtre de réglages : lit et garde les réglages, les applique tout de suite
// (capteurs, cerveau, sons) et gère l'ouverture au démarrage de session.

import Foundation
import Observation
import ServiceManagement

/// Où en est l'ouverture au démarrage de session.
enum EtatLancement: Equatable {
    case actif
    case inactif
    /// macOS attend que l'utilisateur valide dans Réglages Système › Général › Ouverture.
    case aValider
    case impossible(String)

    var message: String? {
        switch self {
        case .actif, .inactif: nil
        case .aValider:
            "macOS demande ta validation : dans Réglages Système › Général › Ouverture, autorise PokéMac."
        case .impossible(let raison): raison
        }
    }
}

/// L'ouverture au démarrage (SMAppService), remplaçable dans les tests.
protocol LanceurSession {
    var etat: EtatLancement { get }
    func activer() throws
    func desactiver() throws
    func ouvrirReglagesSysteme()
}

struct LanceurSMAppService: LanceurSession {
    var etat: EtatLancement {
        Self.etat(pour: SMAppService.mainApp.status, emplacement: Bundle.main.bundleURL)
    }

    /// macOS répond aussi `.notFound` tant que l'ouverture au démarrage n'a jamais été activée :
    /// ce n'est un problème que si l'app n'est pas rangée dans un dossier Applications.
    static func etat(pour statut: SMAppService.Status, emplacement: URL) -> EtatLancement {
        switch statut {
        case .enabled: .actif
        case .requiresApproval: .aValider
        case .notFound where !emplacement.pathComponents.contains("Applications"):
            .impossible("Cette copie de PokéMac ne peut pas s'ouvrir seule : range-la dans le dossier Applications.")
        default: .inactif
        }
    }

    func activer() throws { try SMAppService.mainApp.register() }
    func desactiver() throws { try SMAppService.mainApp.unregister() }
    func ouvrirReglagesSysteme() { SMAppService.openSystemSettingsLoginItems() }
}

@Observable
final class ModeleReglages {
    var preferences: PreferencesUtilisateur {
        didSet {
            guard preferences != oldValue else { return }
            stockage.enregistrer(preferences)
            appliquer(preferences)
            surPreferences?(preferences)
            let rattrapage = filtre.changer(pour: preferences)
            rattrapage.evenements.forEach { versCreature?($0) }
            if rattrapage.oublierCreneau { oublierCreneau?() }
            if rattrapage.relireCreneau { relireCreneau() }
        }
    }
    private(set) var lancement: EtatLancement = .inactif

    /// Vers le cerveau de A (événements déjà filtrés).
    @ObservationIgnored var versCreature: ((EvenementSysteme) -> Void)?
    /// Rappels, météo, raccourci et capteurs en option (branchés dans `App/`).
    @ObservationIgnored var surPreferences: ((PreferencesUtilisateur) -> Void)?
    /// Le cerveau oublie le créneau horaire en cours.
    @ObservationIgnored var oublierCreneau: (() -> Void)?
    /// « Effacer le profil » confirmé.
    @ObservationIgnored var surEffacerProfil: (() -> Void)?
    /// L'heure (remplaçable dans les tests).
    @ObservationIgnored var horloge: () -> Date = Date.init

    @ObservationIgnored private let stockage: StockagePreferences
    @ObservationIgnored private let lanceur: LanceurSession
    @ObservationIgnored private let appliquer: @MainActor (PreferencesUtilisateur) -> Void
    @ObservationIgnored private var filtre: FiltreReactions

    /// `appliquer` règle les valeurs partagées (volume, fréquence, heure de coucher) ; les tests
    /// passent une fonction vide pour ne pas toucher aux réglages des autres tests.
    init(stockage: StockagePreferences = StockagePreferences(),
         lanceur: LanceurSession = LanceurSMAppService(),
         appliquer: @escaping @MainActor (PreferencesUtilisateur) -> Void = ModeleReglages.appliquerPartout) {
        let preferences = stockage.charger()
        self.preferences = preferences
        self.stockage = stockage
        self.lanceur = lanceur
        self.appliquer = appliquer
        filtre = FiltreReactions(preferences: preferences)
        appliquer(preferences)
        lancement = lanceur.etat
    }

    /// Les valeurs lues en direct par les sons, le cerveau et le capteur d'heure.
    static func appliquerPartout(_ p: PreferencesUtilisateur) {
        Reglages.volumeSons = p.volume
        Reglages.reposReactionForte = ReglagesPreferences.reposReactionForteBase
            * (ReglagesPreferences.facteurFrequence[p.frequence] ?? 1)
        CapteurHeure.heureCoucher = p.heureCoucher
    }

    // MARK: - Réactions

    /// Un événement des capteurs → ce qui part vers le cerveau (nil = famille coupée).
    func filtrer(_ evenement: EvenementSysteme) -> EvenementSysteme? {
        filtre.filtrer(evenement)
    }

    func estActive(_ famille: FamilleReactions) -> Bool { preferences.estActive(famille) }

    func activer(_ famille: FamilleReactions, _ actif: Bool) {
        if actif { preferences.famillesCoupees.remove(famille) } else { preferences.famillesCoupees.insert(famille) }
    }

    private func relireCreneau() {
        if let creneau = CapteurHeure.creneau(pour: horloge(), coucher: preferences.heureCoucher) {
            if let evenement = filtre.filtrer(.creneauHoraire(creneau)) { versCreature?(evenement) }
        } else {
            oublierCreneau?()
        }
    }

    // MARK: - Boutons

    func reinitialiser() {
        preferences = PreferencesUtilisateur()
    }

    func effacerProfil() {
        surEffacerProfil?()
    }

    // MARK: - Ouverture au démarrage

    func relireLancement() {
        lancement = lanceur.etat
    }

    func ouvrirAuDemarrage(_ actif: Bool) {
        do {
            if actif { try lanceur.activer() } else { try lanceur.desactiver() }
            lancement = lanceur.etat
        } catch {
            let etat = lanceur.etat
            // Déjà validé ailleurs ou en attente de validation : l'état de macOS fait foi.
            lancement = etat == .inactif || (etat == .actif && !actif)
                ? .impossible("macOS a refusé : \(error.localizedDescription)")
                : etat
        }
    }

    func ouvrirReglagesSysteme() {
        lanceur.ouvrirReglagesSysteme()
    }
}
