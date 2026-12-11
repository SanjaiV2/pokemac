import CoreGraphics

/// Tous les chiffres réglables (vitesses, délais, fréquences, tailles).
enum Reglages {
    // MARK: Fenêtre et rendu
    /// Taille de la créature, en points (réglable de 32 à 96).
    static let tailleCreature: CGFloat = 48
    /// Images par seconde quand la créature est éveillée.
    static let imagesParSeconde = 60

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
}
