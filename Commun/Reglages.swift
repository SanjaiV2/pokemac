import CoreGraphics
import Foundation

/// Tous les chiffres réglables (vitesses, délais, fréquences, tailles).
enum Reglages {
    // MARK: Fenêtre et rendu
    /// Taille de la créature, en points (réglable de 32 à 96).
    static let tailleCreature: CGFloat = 48
    /// Images par seconde quand elle bouge vite (saut, chute, lancer, tenue, course).
    static let imagesParSeconde = 60
    /// Images par seconde quand elle marche tranquillement ou reste sur place.
    static let imagesParSecondeCalme = 30
    /// Immobile et loin de la souris, puis endormie (la respiration et les effets, joués par macOS, restent fluides).
    static let imagesParSecondeRepos = 15
    static let imagesParSecondeSommeil = 10
    /// La souris à moins de cette distance (en points) : on repasse à 30 images pour réagir tout de suite.
    static let distanceSourisProche: CGFloat = 220
    /// Images d'animation par seconde : la marche en 4 temps (marche1, marche3, marche2, marche4).
    static let imagesDeMarcheParSeconde: Double = 8
    /// Images d'animation tenues par chaque pose quand elle gigote en tombant ou grimpe (tombe ↔ tombe2, dos ↔ dos2).
    static let imagesParPoseAgitee = 2
    /// Pareil quand on la tient (tenue ↔ tenue2) : elle se débat un peu moins vite.
    static let imagesParPoseTenue = 3
    /// Assise, elle tourne la tête (assise2) pendant `imagesRegardAssise` images toutes les `imagesCycleAssise`.
    static let imagesCycleAssise = 48
    static let imagesRegardAssise = 12
    /// Images d'animation tenues par chaque pose quand elle tape au clavier (frappe1 ↔ frappe2).
    static let imagesParFrappe = 2
    /// Pareil pour les autres activités (le Lecteur lit, la gameuse joue) : plus calme.
    static let imagesParPoseActivite = 6
    /// L'objet d'activité dessiné (loupe, popcorn…) : distance à côté d'elle, balancement (radians) et sa durée.
    static let ecartObjetActivite: CGFloat = 14
    static let balancementObjetActivite: CGFloat = 0.12
    static let dureeBalancementObjet: TimeInterval = 0.8
    /// Contour clair (1 pixel) autour des objets d'activité, pour les voir sur un fond d'écran sombre.
    static let couleurContourObjet: (r: UInt8, v: UInt8, b: UInt8, a: UInt8) = (240, 238, 255, 230)
    /// Contente (pose `content`) après une caresse, en secondes.
    static let dureePoseContente: TimeInterval = 1.6
    /// Chute (en points) à partir de laquelle elle se réceptionne accroupie (pose `atterrit`).
    static let hauteurReception: CGFloat = 60
    /// Taille d'un pixel des dessins, en points (1 : pixels nets, 2 pixels d'écran Retina chacun).
    static let pointsParPixelDessin: CGFloat = 1
    /// Côté des pupilles carrées posées sur les dessins, en pixels de dessin.
    static let pupilleEnPixels: CGFloat = 3
    /// Taille de la zone de jeu (fenêtre autour de la créature), en multiples de sa taille.
    static let facteurLargeurZone: CGFloat = 12
    static let facteurHauteurZone: CGFloat = 8
    /// Quand la créature arrive à moins de 2 fois sa taille du bord de la zone, la zone se recentre.
    static let margeZone: CGFloat = 2
    /// Espace minimum sous ses pieds dans la zone.
    static let margeBasFenetre: CGFloat = 8
    /// Durée du fondu quand elle disparaît (plein écran, réunion) ou revient.
    static let dureeFondu: TimeInterval = 0.4
    /// Se cacher pendant les réunions (réglage de l'utilisateur, oui par défaut).
    static let seCacherEnReunion = true
    /// Volume des sons (0 à 1). Changé en direct par les réglages de l'utilisateur (B7).
    static var volumeSons = ReglagesPreferences.volumeDefaut

    // MARK: Carte du monde
    /// Lectures de la position des fenêtres par seconde (15 coûtait 1 % de CPU, d'où 8).
    static let lecturesFenetresParSeconde: Double = 8
    /// Aucune fenêtre n'a bougé depuis ce temps : on ne regarde plus que 3 fois par seconde.
    static let delaiFenetresCalmes: TimeInterval = 3
    static let lecturesFenetresCalmes: Double = 3
    /// Lectures par seconde quand un bouton de la souris est enfoncé (on déplace peut-être une fenêtre).
    static let lecturesFenetresRapides: Double = 30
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
    /// Durée de la faille lumineuse qui s'ouvre puis se referme à chaque bout d'une téléportation.
    static let dureeFaille: TimeInterval = 0.5
    /// Taille de cette faille (posée sur les pieds de la créature), son remplissage et son contour.
    static let tailleFaille = CGSize(width: 10, height: 56)
    static let opaciteFaille: CGFloat = 0.4
    static let bordFaille: CGFloat = 1.5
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

    // MARK: Cerveau
    /// Le cerveau réfléchit 4 fois par seconde (pas besoin de plus).
    static let ticsCerveauParSeconde: Double = 4
    /// Une réaction forte (venue du système) toutes les 5 minutes au plus.
    /// Changé en direct par le réglage « fréquence des réactions » (B7) : calme ×2, bavarde ×0,5.
    static var reposReactionForte: TimeInterval = ReglagesPreferences.reposReactionForteBase
    /// Elle change d'activité de fond au plus une fois toutes les 20 secondes.
    static let delaiChangementActivite: TimeInterval = 20
    /// Contente si caressée dans les 10 dernières minutes.
    static let dureeContente: TimeInterval = 600
    /// Concentrée après 15 minutes d'app de code, de créa ou de bureautique.
    static let delaiConcentration: TimeInterval = 900
    /// Ennuyée après 2 heures sans interaction (elle joue seule avec une balle).
    static let delaiEnnui: TimeInterval = 7200
    /// Excitée pendant 2 minutes quand tu reviens après une longue absence.
    static let dureeExcitation: TimeInterval = 120
    /// 3 lancers dans la même minute : elle boude.
    static let lancersAvantBouderie = 3
    /// « Au lit ? » au plus une fois par heure, après minuit.
    static let intervalleAuLit: TimeInterval = 3600
    /// Seuils de batterie (%) : fatiguée, affalée, montre une prise.
    static let batterieFatiguee = 20
    static let batterieAffalee = 10
    static let batteriePrise = 5
    static let facteurVitesseFatiguee: Double = 0.6
    static let facteurVitesseExcitee: Double = 1.4
    /// Coincée loin de la fenêtre active depuis ce temps : elle s'y téléporte.
    static let delaiAvantTeleportObjectif: TimeInterval = 10

    // MARK: Animations et coins secrets
    /// Tempo de la danse quand de la musique joue (battements par minute).
    static let tempoDanse: Double = 110
    /// Le regard suit la souris quand elle est à moins de cette distance.
    static let distanceRegard: CGFloat = 400
    /// Au plus une visite de coin secret toutes les 15 minutes, et seulement 1 chance sur 3.
    static let intervalleCoinSecret: TimeInterval = 900
    static let chanceCoinSecret: Double = 0.33
    /// Combien de temps elle reste cachée.
    static let dureeCoinSecretMin: TimeInterval = 8
    static let dureeCoinSecretMax: TimeInterval = 15

    // MARK: Écran d'accueil
    /// 1 chance sur 50 d'être « brillante ».
    static let chanceBrillante: Double = 1.0 / 50
    /// Longueur maximale du nom.
    static let longueurMaxNom = 20

    // MARK: Gestes souris
    /// Marge autour de la silhouette où les clics sont captés.
    static let margeCapture: CGFloat = 4
    /// Survol minimum avant de capter un clic (sinon le clic passe à la fenêtre derrière).
    static let delaiAvantCapture: TimeInterval = 0.3
    /// En l'air, elle bouge : on vise exprès, donc la prise est presque immédiate et un peu plus large.
    static let delaiAvantCaptureEnLAir: TimeInterval = 0.05
    static let margeCaptureEnLAir: CGFloat = 14
    /// Survol prolongé : elle se pousse sur le côté.
    static let delaiSePousser: TimeInterval = 2
    static let distanceSePousser: CGFloat = 70
    /// Appui maintenu plus longtemps que ça = elle est attrapée.
    static let delaiAttraper: TimeInterval = 0.15
    /// 5 clics en 3 secondes = elle boude 30 secondes.
    static let nombreClicsRapides = 5
    static let fenetreClicsRapides: TimeInterval = 3
    static let dureeBoude: TimeInterval = 30
    /// En dessous de cette vitesse (points/s), on la pose au lieu de la lancer.
    static let vitesseMinLancer: CGFloat = 250
    /// Balancement quand on la tient : angle maximal (radians) et durée d'un aller-retour (s).
    static let balancementTenue: CGFloat = 0.2
    static let dureeBalancementTenue: TimeInterval = 1.2
    /// Le Lecteur et la gameuse ne tombent jamais : leur objet (lunettes, manette) tombe à leur place.
    /// Lecteur : durée des doigts sur le front, puis temps minimum où il a disparu (s).
    static let dureeConcentration: TimeInterval = 0.35
    static let ecartTeleportation: TimeInterval = 0.1
    /// Il réapparaît un peu avant que les lunettes arrivent à hauteur de sa main (points au-dessus des pieds).
    static let avanceRattrapage: TimeInterval = 0.15
    static let hauteurMainRattrape: CGFloat = 34
    /// Il garde la pose du rattrapage ce temps-là après les avoir attrapées (s).
    static let dureeRattrape: TimeInterval = 0.6
    /// Au-delà, l'objet ne se pose nulle part : elle tombe normalement.
    static let dureeMaxChuteLunettes: TimeInterval = 4
    /// Hauteur de l'objet au départ (points au-dessus des pieds) : lunettes sur le nez, manette dans les mains.
    static let hauteurLunettes: CGFloat = 38
    static let hauteurManette: CGFloat = 22
    /// Tours par seconde de l'objet dans sa chute, et taille de son dessin
    /// (1 : un pixel du dessin = un point, soit 2 pixels d'écran Retina).
    static let toursLunettesParSeconde: CGFloat = 1.5
    static let echelleObjetQuiTombe: CGFloat = 1
    /// Éclair et traits de vitesse quand le Lecteur disparaît ou réapparaît (s).
    static let dureeTransmission: TimeInterval = 0.3
    /// Gameuse : désintégration en pixels, compte à rebours « CONTINUE? 3 2 1 », puis elle clignote
    /// en ramassant sa manette (s).
    static let dureeDesintegration: TimeInterval = 0.45
    static let dureeCompteARebours: TimeInterval = 1.5
    static let dureeRespawn: TimeInterval = 0.9
    static let clignotementsRespawn = 6
    /// Bavard (le phénix) : une plume se détache toutes les `intervallePlumes` s pendant qu'il tombe ;
    /// elle descend de `chutePlume` points en se balançant pendant `dureePlume` s. Taille de son dessin.
    static let intervallePlumes: TimeInterval = 0.12
    static let dureePlume: TimeInterval = 1.4
    static let chutePlume: CGFloat = 70
    static let echellePlume: CGFloat = 0.5
    /// Bavard : il tombe normalement puis, à `hauteurPlane` points du sol, ouvre les ailes et freine
    /// (`freinagePlane` par seconde) jusqu'à `vitesseMaxPlane` points/s ; il garde la pose
    /// de l'atterrissage, ailes déployées, ce temps-là (s).
    static let vitesseMaxPlane: CGFloat = 150
    static let hauteurPlane: CGFloat = 130
    static let freinagePlane: CGFloat = 14
    static let dureeAtterrissage: TimeInterval = 0.5
    static let plumesAtterrissage = 6
    /// Animations d'attente propres à chaque espèce (Codeur, Rêveur, Lecteur, gameuse) : elle en joue une
    /// de temps en temps quand elle est debout sans rien faire (toutes les `intervalleAnimationAttente` s,
    /// avec cette chance). Durées des images (s) : alternance rapide (taper, jouer), pose longue et pose courte.
    static let intervalleAnimationAttente: TimeInterval = 20
    static let chanceAnimationAttente = 0.6
    static let dureeAnimationAttente: TimeInterval = 4
    static let imageRapideAttente: TimeInterval = 0.2
    static let poseLongueAttente: TimeInterval = 1.6
    static let poseCourteAttente: TimeInterval = 0.4
    static let dureeVictoire: TimeInterval = 1.2
    /// Codeur : un symbole de code monte au-dessus de son clavier toutes les … s, pendant … s.
    static let intervalleSymbolesCode: TimeInterval = 0.35
    /// Quand elle danse sur de la musique : une note s'envole toutes les … s.
    /// Les étincelles du Touche-à-tout qui bricole : une toutes les … s au plus.
    static let intervalleEtincelles: TimeInterval = 0.25
    static let intervalleNotes: TimeInterval = 0.6
    /// Le phénix tenu dans la main : une braise monte toutes les … s, une plume se détache toutes les … s.
    static let intervalleBraises: TimeInterval = 0.18
    static let intervallePlumesTenu: TimeInterval = 0.7
    static let dureeSymboleCode: TimeInterval = 1.3
    /// 3 lancers en 20 secondes = elle a le tournis.
    static let nombreLancersRepetes = 3
    static let fenetreLancersRepetes: TimeInterval = 20
    static let dureeTournis: TimeInterval = 3
    /// Caresse : 3 passages de gauche à droite en 3 secondes.
    static let passesCaresse = 3
    static let fenetreCaresse: TimeInterval = 3
    /// Chasse au curseur : cercles analysés sur cette durée, rayon max, distance à la créature.
    static let dureeAnalyseCercles: TimeInterval = 1.2
    static let rayonMaxCercles: CGFloat = 70
    static let distanceChasse: CGFloat = 200
    static let dureeChasse: TimeInterval = 8
    static let dureeCurseurPose: TimeInterval = 0.8
    /// Elle court plus vite quand elle chasse ou s'écarte.
    static let facteurCourse: CGFloat = 2.5
    /// Distance à laquelle elle s'écarte d'une fenêtre ou d'un fichier qu'on glisse.
    static let distanceEcart: CGFloat = 120
}

/// Chiffres des capteurs de B (`Systeme/Capteurs/`).
enum ReglagesCapteurs {
    /// Seuils de batterie (%), du plus haut au plus bas.
    static let seuilsBatterie = [20, 10, 5]
    /// Paliers d'inactivité (secondes).
    static let paliersInactivite = [120, 300, 600]
    /// Absence à partir de laquelle le retour est « après longue absence » (4 h).
    static let absenceLongue: TimeInterval = 4 * 3600
    /// Fréquence de relevé de l'inactivité quand on est actif / déjà inactif.
    static let releveInactiviteActif: TimeInterval = 10
    static let releveInactiviteInactif: TimeInterval = 1
    /// Fréquence de relevé du plein écran et du micro.
    static let relevePleinEcran: TimeInterval = 2
    /// Fréquence de relevé de l'heure.
    static let releveHeure: TimeInterval = 30

    /// Temps de repos par micro-réaction (cahier des charges). Absent = pas de repos.
    static let reposMicroReactions: [MicroReaction: TimeInterval] = [
        .telechargement: 2 * 60,
        .capture: 60,
        .cleUSB: 5 * 60,
        .airpods: 10 * 60,
        .camera: 10 * 60,
        .copierColler: 3 * 60,
        .corbeilleVidee: 10 * 60,
        // .themeSombre, .reveilSysteme : aucun repos
    ]
    /// Fréquence de relevé du presse-papiers (on ne lit qu'un compteur, jamais le contenu).
    static let relevePressePapiers: TimeInterval = 1
    /// Fréquence de relevé de l'état des caméras.
    static let releveCamera: TimeInterval = 2
    /// Fréquence de relevé de la corbeille (on ne lit que son nombre d'éléments, jamais leurs noms).
    static let releveCorbeille: TimeInterval = 5
}

/// Espèces, stades et objets (tâche B5 de B, `Systeme/Memoire/`).
enum ReglagesEvolution {
    // MARK: Espèces
    /// Curseurs de départ (0-100), d'après le caractère de chaque espèce dans le cahier des charges.
    static let curseursDepart: [Espece: Personnalite] = [
        .codeur:      Personnalite(energie: 40, calin: 50, sociabilite: 35),  // concentrée, curieuse
        .reveur:      Personnalite(energie: 30, calin: 70, sociabilite: 45),  // distraite, joyeuse
        .gamer:       Personnalite(energie: 80, calin: 40, sociabilite: 60),  // énergique, compétitive
        .lecteur:     Personnalite(energie: 35, calin: 60, sociabilite: 30),  // posée, maligne
        .bavard:      Personnalite(energie: 65, calin: 55, sociabilite: 85),  // sociable, expressive
        .toucheATout: Personnalite(energie: 55, calin: 55, sociabilite: 55),  // adaptable
    ]

    // MARK: Stades (elle ne régresse jamais)
    /// Jours actifs pour atteindre un stade (Ancienne : 180 jours, V3).
    static let joursActifsParStade: [Stade: Int] = [.jeune: 7, .adulte: 30, .ancienne: 180]

    // MARK: Objets (gagnés en vivant, pas en payant)
    /// Bonnet de nuit : Mac utilisé après minuit, 3 nuits différentes.
    static let nuitsPourBonnet = 3
    /// Lunettes de soleil : Mac utilisé avant 7 h, 3 matins différents.
    static let matinsPourLunettes = 3
    /// Écharpe : 7 jours actifs d'affilée.
    static let joursDAffileePourEcharpe = 7
    /// « Après minuit » = de 0 h à 5 h ; « avant 7 h » = de 5 h à 7 h (heures locales).
    static let heuresNuit = 0..<5
    static let heuresMatinTot = 5..<7
    /// Temps d'usage réel (hors inactivité) qu'il faut dans la plage pour qu'une nuit ou un matin compte.
    static let usageMinPlage: TimeInterval = 5 * 60
    /// Ballon : 10 mots reçus. Casque : 10 heures de musique au premier plan (sur 90 jours gardés).
    static let motsPourBallon = 10
    static let musiquePourCasque: TimeInterval = 10 * 3600
    /// Plante en pot (elle pousse ensuite avec les jours) et couronne : jours actifs.
    static let joursPourPlante = 30
    static let joursPourCouronne = 100
    /// Objets de saison : il suffit d'être là ces jours-là.
    static let saisons: [Objet: (mois: Int, jours: ClosedRange<Int>)] = [
        .bonnetDeNoel: (12, 15...31),
        .citrouille: (10, 25...31),
    ]

    /// Ce qu'elle peut porter : 1 objet de tête + des accessoires (1, puis 2 dès le stade Adulte).
    static let objetsDeTete: Set<Objet> = [.bonnetDeNuit, .casqueAudio, .couronne, .bonnetDeNoel, .citrouille]
    static let objetsDeTeteMax = 1
    static let accessoiresMax: [Stade: Int] = [.bebe: 1, .jeune: 1, .adulte: 2, .ancienne: 2]
}

/// La fiche de la créature (tâche B6 de B, `Systeme/Interface/`).
enum ReglagesFiche {
    /// Durée de chaque pose du portrait animé (fiche, menu, réglages).
    static let dureePosePortrait: TimeInterval = 0.38
    /// « Code copié » reste affiché ce temps-là ; une erreur, plus longtemps, pour être lue.
    static let dureeAvis: TimeInterval = 4
    static let dureeErreur: TimeInterval = 8
    /// Taille de la fenêtre de la fiche, en points.
    static let largeur: CGFloat = 420
    static let hauteur: CGFloat = 600
    /// Écart entre la créature et la fiche qui s'ouvre au-dessus d'elle.
    static let ecartCreature: CGFloat = 12
    /// Seuils des phrases de personnalité (curseurs 0-100) : « très … » au-dessus, « plutôt … » au-dessus.
    static let seuilTres = 70
    static let seuilPlutot = 40
}

/// Réglages de l'utilisateur (tâche B7 de B, `Systeme/Interface/`) : valeurs par défaut et tables.
enum ReglagesPreferences {
    /// Volume des sons par défaut (40 %).
    static let volumeDefaut = 0.4
    /// Repos de base entre deux réactions fortes (5 min), multiplié selon la fréquence choisie.
    static let reposReactionForteBase: TimeInterval = 300
    static let facteurFrequence: [FrequenceReactions: Double] = [.calme: 2, .normale: 1, .bavarde: 0.5]
    /// Heure de coucher (23 h par défaut) : décale le soir, la nuit et le « tard dans la nuit ».
    static let heureCoucherDefaut = 23
    static let heuresCoucher = [21, 22, 23, 0, 1]
    /// Table catégorie d'app → famille de réactions. Si la famille est coupée, l'app est vue
    /// comme « inconnue » (flânerie normale). Une catégorie absente n'est jamais coupée.
    static let familleDeCategorie: [CategorieApp: FamilleReactions] = [
        .video: .video,
        .musique: .musique,
        .reunion: .reunion,
    ]
    /// « Cacher 1 heure » du menu.
    static let dureeCacher: TimeInterval = 3600
    /// Quitter : si l'app est encore là après ce délai (fenêtre qui bloque…), on ferme quand même.
    static let delaiQuitterForce: TimeInterval = 2
    /// Taille de la fenêtre des réglages, en points.
    static let largeurFenetre: CGFloat = 460
    static let hauteurFenetre: CGFloat = 640
}
