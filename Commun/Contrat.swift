// Contrat entre A (la créature) et B (les systèmes).
// A et B ne se parlent que par ce fichier. On ne le change qu'ensemble, par une PR à part.

// MARK: - Événements envoyés par B (les systèmes) → consommés par A (le cerveau)

/// Catégorie de l'app au premier plan (11 catégories, correspondance app → catégorie chez B).
enum CategorieApp: String, CaseIterable, Sendable {
    case code, navigation, video, musique, messages, crea, bureautique, jeu, reunion, finderReglages, inconnue
}

/// Créneau de la journée (heure locale).
enum Creneau: String, CaseIterable, Sendable {
    case matin      // 6 h – 9 h
    case midi       // 12 h – 13 h 30
    case soir       // 23 h – 0 h
    case nuit       // après 0 h
    case tardNuit   // après 2 h
}

/// Petits événements ponctuels du Mac.
enum MicroReaction: String, CaseIterable, Sendable {
    case telechargement, capture, cleUSB, airpods, themeSombre, copierColler, camera, reveilSysteme
}

enum EvenementSysteme: Equatable, Sendable {
    case appActive(categorie: CategorieApp)
    case batterie(niveau: Int, branche: Bool)       // seuils 20 / 10 / 5 %
    case creneauHoraire(Creneau)
    case inactivite(secondes: Int)                  // 120, 300, 600
    case retourUtilisateur(apresLongueAbsence: Bool)
    case veille, reveil, verrouillage, deverrouillage
    case pleinEcran(actif: Bool)                    // vidéo, jeu, présentation, partage d'écran
    case reunion(actif: Bool)
    case nePasDeranger(actif: Bool)
    case microReaction(MicroReaction)
    case frappeRapide, rageClavier                  // seulement si la permission clavier est accordée
}

// MARK: - État exposé par A → lu par la fiche de B (lecture seule)

enum EtatCreature: String, Sendable {
    case marche, saute, tombe, assise, dort, joue, visite
}

enum Humeur: String, Sendable {
    case fatiguee, excitee, boudeuse, contente, concentree, ennuyee, normale
}

// MARK: - Demandes envoyées par A → B affiche l'interface (ajout proposé par A, à valider avec B)

enum DemandeCreature: Equatable, Sendable {
    /// Double-clic sur la créature : ouvrir sa fiche à côté d'elle (x, y en coordonnées globales).
    case ouvrirFiche(x: Double, y: Double)
    /// Clic droit sur la créature : ouvrir le menu (cacher 1 h, dormir, réglages, quitter).
    case ouvrirMenu(x: Double, y: Double)
}
