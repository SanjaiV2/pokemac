import CoreGraphics
import Foundation

// Les chiffres réglables de la V2, séparés de `Reglages.swift` pour que A et B n'y touchent plus en même temps.

/// Limites vérifiées aussi par le serveur (`Serveur/supabase/migrations/`) : les changer ici ET là-bas.
enum ReglagesPartages {
    static let longueurMaxMot = 280
    static let longueurMaxStatut = 40
    static let longueurMaxPseudo = 20
}

/// Réseau (B, `Reseau/`).
enum ReglagesReseau {
    /// Signal de vie : toutes les 5 s quand un ami est là (un mot arrive alors en 5 s au plus), 15 s si l'un de vous
    /// est occupé, 30 s si personne n'est en ligne (sous les 45 s après lesquelles le serveur nous croit partis).
    static let battementSeul: TimeInterval = 30
    static let battementCalme: TimeInterval = 15
    static let battementProche: TimeInterval = 5
    /// Réseau coupé : on attend de plus en plus longtemps entre deux essais, jusqu'à 2 minutes.
    static let battementMaxEnPanne: TimeInterval = 120
    static let delaiReponse: TimeInterval = 12
    /// « Je pars », dit en quittant l'app : pas plus longtemps que ça.
    static let delaiAdieu: TimeInterval = 1
    /// « Sanjai est là » : pas deux fois en 10 minutes pour le même ami (Wi-Fi qui coupe et revient).
    static let reposAmiConnecte: TimeInterval = 600
    /// Pendant une visite seulement : toutes les 0,4 s, on donne la position de sa créature et on lit celle de l'ami.
    static let intervalleVisite: TimeInterval = 0.4
    /// Autant d'échecs de suite pendant une visite (≈ 5 s) : on la considère finie.
    static let echecsVisiteMax = 12
    /// Plusieurs changements de profil à la suite partent en une seule fois.
    static let delaiEnvoiProfil: TimeInterval = 2
    /// Inactif depuis ce temps : « absent » pour les amis.
    static let delaiAbsent = 600

    // MARK: Voyages
    /// Mac en veille ou app fermée depuis plus de 8 h : elle est partie en voyage.
    static let absenceVoyage: TimeInterval = 8 * 3600
    /// La Lune seulement après plus d'une journée, les destinations lointaines après 12 h.
    static let absenceLointaine: TimeInterval = 12 * 3600
    static let absenceLune: TimeInterval = 24 * 3600

    // MARK: Récap
    /// Dimanche (1 dans le calendrier) à partir de 18 h.
    static let jourRecap = 1
    static let heureRecap = 18

    // MARK: Santé : temps d'activité avant chaque rappel, et pause qui remet à zéro
    static let intervalleRappel: [RappelSante: TimeInterval] = [.pause: 90 * 60, .eau: 2 * 3600, .yeux: 20 * 60]
    static let pauseQuiCompte: TimeInterval = 5 * 60

    // MARK: Météo
    static let intervalleMeteo: TimeInterval = 30 * 60

    // MARK: Clavier (seulement un rythme, jamais les touches)
    static let frappeTouchesParSeconde: Double = 6
    static let frappeDuree: TimeInterval = 10
    static let rageRepetitions = 8
    static let rageDuree: TimeInterval = 2
}

/// La créature et ses amis (A, `Creature/Visites/`).
enum ReglagesVisites {
    /// Vitesse d'une créature invitée qui traverse l'écran (points par seconde).
    static let vitesseInvitee: CGFloat = 130
    /// Jamais plus long pour entrer, même sur un très grand écran : elle accélère.
    static let dureeEntreeMax: TimeInterval = 6
    /// Un toc-toc qui a attendu plus longtemps que ça n'est plus joué.
    static let peremptionTocToc: TimeInterval = 60
    /// Elle s'arrête à cette distance de la souris.
    static let distanceSouris: CGFloat = 90
    /// … et laisse au moins cette place entre elle et ta créature (leurs bulles ne se marchent pas dessus).
    static let distanceHote: CGFloat = 170
    /// Elle tend la carte ce temps-là avant de la poser sur le Dock.
    static let attenteCarte: TimeInterval = 60
    /// Au retour, elle attend ce temps-là qu'on clique sur elle.
    static let attenteBoite: TimeInterval = 120
    /// Elle rappelle le message en tapant du pied toutes les … s.
    static let intervalleRappelBoite: TimeInterval = 12
    /// Hors de l'écran, sac au dos : au moins, et au plus si « livré » n'arrive pas.
    static let absenceLivraisonMin: TimeInterval = 3
    static let absenceLivraisonMax: TimeInterval = 14
    /// Elle court ces derniers points jusqu'au bord de l'écran.
    static let elanSortie: CGFloat = 260
    /// Retour de voyage après la carte postale.
    static let retourApresCartePostale: TimeInterval = 30
    /// Le coucou au bord de l'écran.
    static let dureeTocToc: TimeInterval = 4
    /// Ta créature va faire toc toc : le temps qu'elle passe dehors.
    static let dureeCoucouChezLui: TimeInterval = 2.5
    /// Taille de la carte ouverte au milieu de l'écran.
    static let tailleCarte = CGSize(width: 480, height: 320)
    static let opaciteFondCarte = 0.45
    /// Cérémonie de passage de stade.
    static let dureeCeremonie: TimeInterval = 4
    /// Flocons sur l'écran quand il neige.
    static let dureeNeige: TimeInterval = 10
    /// « Regarde au loin » (règle 20-20-20).
    static let dureeRegardLoin: TimeInterval = 20
    static let dureeVerreEau: TimeInterval = 6
    /// Fichiers : ce qu'elle en fait, et à partir de quelle taille elle s'écrase dessous.
    static let dureeFichierTenu: TimeInterval = 5
    static let dureeDanseFichier: TimeInterval = 8
    static let tailleFichierLourd = 500_000_000
    /// Images par seconde des scènes de visite (marche, entrée, sortie).
    static let imagesParSeconde: Double = 30
    /// Hauteur de la bande, au ras du Dock, où marchent les invitées.
    static let hauteurBande: CGFloat = 170
    /// La petite fleur laissée après une visite d'au moins 10 secondes.
    static let dureeTrace: TimeInterval = 600
    /// Une phrase au-dessus d'elle reste affichée.
    static let dureePhrase: TimeInterval = 4
    /// Une question avec des boutons attend plus longtemps une réponse.
    static let dureeQuestion: TimeInterval = 20
    /// Une demande d'ami restée sans réponse : elle la repose après ce temps-là.
    static let rappelDemandeAmi: TimeInterval = 600
    /// Ta créature reste sur place ce temps-là quand une invitée arrive.
    static let dureeAccueil: TimeInterval = 14
    /// Un nouvel ami : sa créature vient dire bonjour.
    static let dureeSalut: TimeInterval = 6
    /// Vitesse de sa course quand elle part livrer, et quand elle revient.
    static let vitesseCourse: CGFloat = 190
    /// Sans nouvelle de son voyage (réseau coupé), elle rentre quand même.
    static let voyageSansNouvelle: TimeInterval = 45
    /// Sa plante pousse aux jours actifs 30, 60 et 100.
    static let joursPlante = [30, 60, 100]
    /// Taille des petits objets posés sur le Dock (1 = taille de ses pixels).
    static let echelleCourrier: CGFloat = 1.5
    static let margeDepot: CGFloat = 30
}
