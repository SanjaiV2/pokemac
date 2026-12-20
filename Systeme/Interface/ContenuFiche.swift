// Ce que montre la fiche de la créature, calculé à partir du profil (logique pure, testée).
// Rien ici ne nomme une app : la fiche ne montre que le profil (règle d'or 4).

import AppKit
import Foundation

struct ContenuFiche: Equatable {
    enum Emplacement: String, Equatable { case tete = "Tête", accessoire = "Accessoire" }

    struct Curseur: Equatable, Identifiable {
        var nom: String
        var valeur: Int          // 0-100 : affiché en barre, jamais en chiffres
        var phrase: String
        var id: String { nom }
    }

    struct LigneObjet: Equatable, Identifiable {
        var objet: Objet
        var nom: String
        var emplacement: Emplacement
        var condition: String
        var gagne: Bool
        var porte: Bool
        var id: Objet { objet }
    }

    var nom: String
    var espece: Espece
    var teinte: Couleur.Teinte
    var brillante: Bool
    var stade: String
    var joursActifs: Int
    var anniversaire: Date
    var objetsPortes: [Objet]
    var adulte: Bool
    var curseurs: [Curseur]
    var objets: [LigneObjet]
    var souvenirs: [Souvenir]    // du plus récent au plus ancien

    init(_ p: ProfilCreature) {
        nom = p.nom
        espece = p.espece
        teinte = p.couleur.teinte
        brillante = p.couleur.brillante
        stade = Progression.nom(p.stade)
        joursActifs = p.joursActifs
        anniversaire = p.anniversaire
        objetsPortes = p.objetsPortes
        adulte = p.stade == .adulte || p.stade == .ancienne
        curseurs = [
            Curseur(nom: "Énergie", valeur: p.curseurs.energie,
                    phrase: Self.phrase(p.nom, p.curseurs.energie,
                                        ["déborde d'énergie", "a de l'énergie", "aime prendre son temps"])),
            Curseur(nom: "Sociabilité", valeur: p.curseurs.sociabilite,
                    phrase: Self.phrase(p.nom, p.curseurs.sociabilite,
                                        ["adore la compagnie", "aime bien la compagnie", "aime sa tranquillité"])),
            Curseur(nom: "Câlin", valeur: p.curseurs.calin,
                    phrase: Self.phrase(p.nom, p.curseurs.calin,
                                        ["adore les câlins", "aime bien les câlins", "préfère son indépendance"])),
        ]
        objets = Objet.allCases.map { objet in
            LigneObjet(objet: objet, nom: Self.nom(objet), emplacement: Self.emplacement(objet),
                       condition: Self.condition(objet), gagne: p.objetsGagnes.contains(objet),
                       porte: p.objetsPortes.contains(objet))
        }
        souvenirs = p.souvenirs.reversed()   // ajoutés dans l'ordre : le dernier est le plus récent
    }

    /// « Bit adore les câlins. » selon le niveau du curseur : haut, moyen, bas.
    static func phrase(_ nom: String, _ valeur: Int, _ niveaux: [String]) -> String {
        let i = valeur >= ReglagesFiche.seuilTres ? 0 : valeur >= ReglagesFiche.seuilPlutot ? 1 : 2
        return "\(nom) \(niveaux[i])."
    }

    static func emplacement(_ objet: Objet) -> Emplacement {
        Progression.estDeTete(objet) ? .tete : .accessoire
    }

    static func nom(_ objet: Objet) -> String {
        switch objet {
        case .bonnetDeNuit: "Bonnet de nuit"
        case .lunettesDeSoleil: "Lunettes de soleil"
        case .echarpe: "Écharpe"
        case .badgeAmi: "Badge d'ami"
        case .ballon: "Ballon"
        case .casqueAudio: "Casque audio"
        case .couronne: "Couronne"
        case .plante: "Plante en pot"
        case .bonnetDeNoel: "Bonnet de Noël"
        case .citrouille: "Citrouille"
        }
    }

    /// La condition de déblocage, avec les chiffres de `ReglagesEvolution`.
    static func condition(_ objet: Objet) -> String {
        let r = ReglagesEvolution.self
        switch objet {
        case .bonnetDeNuit: return "Utiliser le Mac après minuit, \(r.nuitsPourBonnet) nuits différentes"
        case .lunettesDeSoleil: return "Utiliser le Mac avant 7 h, \(r.matinsPourLunettes) matins différents"
        case .echarpe: return "\(r.joursDAffileePourEcharpe) jours actifs d'affilée"
        case .badgeAmi: return "Se faire un premier ami"
        case .ballon: return "Recevoir \(r.motsPourBallon) mots d'amis"
        case .casqueAudio: return "\(Int(r.musiquePourCasque / 3600)) heures de musique au premier plan"
        case .couronne: return "\(r.joursPourCouronne) jours actifs"
        case .plante: return "\(r.joursPourPlante) jours actifs"
        case .bonnetDeNoel: return "Être là entre le 15 et le 31 décembre"
        case .citrouille: return "Être là entre le 25 et le 31 octobre"
        }
    }
}

/// Ce que la fiche fait faire à la créature (branché dans `App/`).
struct ActionsAmis {
    var ecrire: (UUID) -> Void = { _ in }
    /// V3 : demander à aller chez cet ami (visite en direct).
    var allerVoir: (UUID) -> Void = { _ in }
    var relire: (Message) -> Void = { _ in }
    var revoir: (Voyage) -> Void = { _ in }
    /// Ouvre la fenêtre « Amis ».
    var ouvrirAmis: () -> Void = {}
    /// La créature retrouvée avec un code de secours prend la place de celle-ci.
    var remplacer: (ProfilCreature) -> Void = { _ in }
}

struct AvisFiche: Equatable {
    let texte: String
    let erreur: Bool
}

/// L'état de la fiche ouverte : le profil affiché, et les actions sur les objets.
/// Se rafraîchit par `mettreAJour(_:)`, branché sur `Memoire.surChangement` dans `App/`.
@Observable
final class ModeleFiche {
    private(set) var contenu: ContenuFiche?
    /// L'onglet ouvert de la fiche.
    var onglet = OngletFiche.personnalite
    /// Une invitation ouverte depuis un lien `pokemac://`, en attente d'un oui.
    var invitation: String?
    /// Ce qui vient de marcher ou d'échouer, montré en bas de la fiche quel que soit le défilement.
    private(set) var avis: AvisFiche?
    @ObservationIgnored private var finAvis: Task<Void, Never>?
    /// Le compte et les amis ; nil dans les tests.
    @ObservationIgnored var social: ServiceSocial?
    @ObservationIgnored var actions = ActionsAmis()
    private let memoire: Memoire?

    init(memoire: Memoire?) {
        self.memoire = memoire
        contenu = memoire?.profil.map(ContenuFiche.init)
    }

    func dire(_ texte: String, erreur: Bool = false) {
        avis = AvisFiche(texte: texte, erreur: erreur)
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: texte, .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
        finAvis?.cancel()
        finAvis = Task { [weak self] in
            try? await Task.sleep(for: .seconds(erreur ? ReglagesFiche.dureeErreur : ReglagesFiche.dureeAvis))
            guard !Task.isCancelled else { return }
            self?.avis = nil
        }
    }

    func taire() {
        finAvis?.cancel()
        avis = nil
    }

    func mettreAJour(_ profil: ProfilCreature) {
        contenu = ContenuFiche(profil)
    }

    /// Relit le profil (à l'ouverture de la fiche).
    func relire() {
        contenu = memoire?.profil.map(ContenuFiche.init)
    }

    /// Porte un objet gagné ; celui qui occupait la même place est retiré.
    func porter(_ objet: Objet) {
        memoire?.porter(objet)
        relire()
    }

    func retirer(_ objet: Objet) {
        memoire?.retirer(objet)
        relire()
    }
}
