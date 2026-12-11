import CoreGraphics
import Foundation

/// Tous les chiffres réglables (vitesses, délais, fréquences, tailles).
enum Reglages {
    // MARK: Fenêtre et rendu
    /// Taille de la créature, en points (réglable de 32 à 96).
    static let tailleCreature: CGFloat = 48
    /// Images par seconde quand la créature est éveillée.
    static let imagesParSeconde = 60
    /// Volume des sons (0 à 1).
    static let volumeSons = 0.4

    // MARK: Carte du monde
    /// Lectures de la position des fenêtres par seconde (descendre à 8 si le CPU dépasse 2 %).
    static let lecturesFenetresParSeconde: Double = 15
    /// Zone interdite en haut à gauche de chaque fenêtre (boutons rouge, jaune, vert).
    static let zoneInterditeBoutons: CGFloat = 80
    /// Une plateforme plus étroite que ça est ignorée.
    static let largeurMinPlateforme: CGFloat = 24
    /// Les fenêtres plus petites que ça ne sont pas des plateformes (bulles, petits panneaux).
    static let largeurMinFenetre: CGFloat = 80
    static let hauteurMinFenetre: CGFloat = 40

    // MARK: Physique
    /// Vitesse de marche, en points par seconde.
    static let vitesseMarche: CGFloat = 40
    /// Gravité, en points par seconde².
    static let gravite: CGFloat = 1800
    /// Elle saute vers une plateforme à moins de cette distance (en hauteur et en largeur).
    static let porteeSaut: CGFloat = 200
    /// Hauteur ajoutée au sommet de l'arc d'un saut.
    static let margeHauteurSaut: CGFloat = 40
    /// Vitesse d'escalade, en points par seconde.
    static let vitesseGrimpe: CGFloat = 50
    /// Chance de grimper au lieu de sauter vers une plateforme plus haute (1 sur 20).
    static let chanceGrimper = 0.05
    /// Chute plus haute que ça = étourdie avec des étoiles.
    static let hauteurEtourdie: CGFloat = 400
    static let dureeEtourdie: TimeInterval = 2
    /// Au-delà de cette vitesse de fenêtre (points/s), c'est une secousse.
    static let vitesseSecousse: CGFloat = 1500
    /// Temps de secousse qu'elle supporte avant de lâcher prise.
    static let dureeAgrippee: TimeInterval = 0.6
    /// Énergie gardée à chaque rebond (0 à 1).
    static let rebond: CGFloat = 0.55
    /// Coincée ou hors écran depuis ce temps : téléportation sur le Dock.
    static let delaiTeleportation: TimeInterval = 5

    // MARK: Flânerie
    static let chanceSautAuBout = 0.6
    static let chanceDemiTourParSeconde = 0.05
    static let chancePauseParSeconde = 0.1
    static let pauseMin: TimeInterval = 1
    static let pauseMax: TimeInterval = 4
    /// Un saut au hasard vers une plateforme proche, toutes les 15 à 35 secondes.
    static let sautAuHasardMin: TimeInterval = 15
    static let sautAuHasardMax: TimeInterval = 35
}
