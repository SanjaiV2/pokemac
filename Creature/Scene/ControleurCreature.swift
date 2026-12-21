import AppKit
import QuartzCore

/// Chef d'orchestre de la créature : relie la carte du monde, la fenêtre qui la suit,
/// la physique, le comportement, les gestes et l'apparence. C'est le seul objet que `App/` connaît côté A.
@MainActor
final class ControleurCreature {
    let fenetres = GestionnaireFenetres()
    let monde = ObservateurMonde()
    let apparence = Apparence()
    var physique = MoteurPhysique(position: .zero)
    var comportement = Comportement()
    var gestes = DetecteurGestes()
    var interaction = EtatInteraction()
    var cerveau = Cerveau(maintenant: CACurrentMediaTime())
    var prochainTicCerveau: TimeInterval = 0
    /// Le coin secret où elle se cache en ce moment, et jusqu'à quand.
    var cachette: Cachette?
    var finCachette: TimeInterval = 0
    var prochainCoinSecret = CACurrentMediaTime() + Reglages.intervalleCoinSecret / 3
    /// A → B : la créature demande d'ouvrir la fiche ou le menu.
    var surDemande: ((DemandeCreature) -> Void)?
    /// A → B : on vient de la caresser (la mémoire s'en sert pour le curseur « câlin »).
    var surCaresse: (() -> Void)?
    var afficherPlateformes = false {
        didSet { dessinerPlateformes() }
    }
    /// Raisons pour lesquelles elle est cachée ou en pause (vide = visible).
    var absences: Set<RaisonAbsence> = []
    var tacheRetour: Task<Void, Never>?
    /// Le Lecteur et la gameuse : la chute que leur objet fait à leur place, depuis quand, où ils en sont.
    var chuteEvitee: ChuteEvitee?
    var debutChuteEvitee: TimeInterval = 0
    var etapeChuteEvitee = ChuteEvitee.Etape.finie
    /// L'objet qui tombe à sa place (nil : elle tombe elle-même), son calque et le compte à rebours du respawn.
    var objetQuiTombe: ObjetQuiTombe?
    let calqueObjet = Calque()
    let calqueCompte = CATextLayer()
    /// Le phénix : sa plume (nil si l'espèce n'en a pas) et le moment de la prochaine.
    var imagePlume: CGImage?
    var prochainePlume: TimeInterval = 0
    /// Le phénix plane (s'il a un dessin `plane`) et garde ses ailes déployées un instant en se posant ;
    /// les autres se réceptionnent accroupis après une chute.
    var vitessePlane: CGFloat?
    var atterritJusqua: TimeInterval = 0
    /// Les poses dessinées de son espèce (pour ses animations d'activité).
    var posesDisponibles: Set<Pose> = []
    /// Contente (pose `content`) jusqu'à ce moment, après une caresse.
    var contenteJusqua: TimeInterval = 0
    /// L'animation d'attente de l'espèce (nil sans dessins pour elle), depuis quand elle la joue, la suivante.
    var animationAttente: AnimationAttente?
    var debutAttente: TimeInterval?
    var prochaineAnimationAttente: TimeInterval = 0
    var prochainSymbole: TimeInterval = 0
    /// Effets laissés à un endroit de l'écran (éclair, éclats, plumes) : la zone de jeu bouge, eux restent.
    var effetsFixes: [(calque: CALayer, global: CGPoint)] = []

    // MARK: Les amis (V2)
    /// Les visites, le courrier et les cartes.
    private(set) lazy var facteur = Facteur(creature: self)
    /// A → B : ce que l'utilisateur fait avec ses amis.
    var surDemandeSociale: ((DemandeSociale) -> Void)? {
        didSet { facteur.demander = surDemandeSociale ?? { _ in } }
    }
    /// Elle est en visite chez un ami (ou l'accueille) : la visite en direct se joue.
    var enVisite = false
    /// Sa course vers le bord de l'écran (ou son retour) quand elle livre un mot.
    var passage: Passage?
    /// Une petite scène sur place (s'étirer, danser sur un fichier…).
    var scene: (poses: [Pose], jusqua: TimeInterval)?
    /// Un fichier est en train d'être déplacé : vrai quand il est au-dessus d'elle.
    var fichierEnVol: Bool?
    var dernierGlisser = NSPasteboard(name: .drag).changeCount

    private var derniereImage: TimeInterval?
    private var imagesParSeconde = Reglages.imagesParSeconde
    private var embarqueeJusqua: TimeInterval = 0
    private var derniereLectureRapide: TimeInterval = 0

    /// L'horloge commune (secondes depuis le démarrage du Mac).
    var maintenant: TimeInterval { CACurrentMediaTime() }

    /// Le rectangle de la créature, en coordonnées globales.
    var cadreCreature: CGRect {
        let taille = Reglages.tailleCreature
        return CGRect(x: physique.position.x - taille / 2, y: physique.position.y, width: taille, height: taille)
    }

    func demarrer() {
        Son.precharger()
        fenetres.calque.addSublayer(apparence.racine)
        fenetres.surImage = { [weak self] temps in self?.image(temps) }
        fenetres.surSouris = { [weak self] evenement in self?.souris(evenement) }
        fenetres.surFichier = { [weak self] fichier in self?.recevoir(fichier) }
        fenetres.surChangementEcrans = { [weak self] in
            self?.monde.lire(forcer: true)
            self?.facteur.dock.replacer()
        }
        monde.surMiseAJour = { [weak self] _ in
            self?.dessinerPlateformes()
            self?.facteur.dock.replacer()
        }
        monde.demarrer()
        apparaitre()
        fenetres.demarrer()
    }

    /// Le profil choisi à l'accueil (provisoire : le modèle sera celui de B).
    var profil: ProfilCreature?

    func appliquer(_ profil: ProfilCreature) {
        self.profil = profil
        let planche = Planche.charger(espece: profil.espece)
        apparence.habiller(planche)
        objetQuiTombe = planche?.objet
        imagePlume = planche?.plume
        let poses = Set(planche?.corps.keys ?? [:].keys)
        vitessePlane = poses.contains(.plane) ? Reglages.vitesseMaxPlane : nil
        animationAttente = AnimationAttente.pour(disponibles: poses)
        posesDisponibles = poses
        debutAttente = nil
        let (r, v, b) = profil.couleur.teinte.rvb
        apparence.teindre(NSColor(red: r, green: v, blue: b, alpha: 1), brillante: profil.couleur.brillante)
        apparence.tenue.objets = profil.objetsPortes
        apparence.adulte = profil.estAdulte
        apparence.aura(profil.stade == .ancienne, couleur: apparence.teinte)
        planter(profil)
    }

    /// Une bulle au-dessus de sa tête (symbole).
    func direBulle(_ texte: String) {
        apparence.bulle(texte)
    }

    /// Elle arrive par le haut de l'écran principal et tombe sur ce qu'elle trouve.
    func apparaitre() {
        guard let ecran = monde.carte.ecrans.first else { return }
        physique = MoteurPhysique(position: CGPoint(x: ecran.cadre.midX, y: ecran.basBarreMenu))
        physique.tomber()
        placer()
    }

    /// Dessine la créature à sa position (la zone de jeu se recentre si besoin).
    func placer() {
        apparence.position = fenetres.placer(pieds: physique.position)
        replacerEffetsFixes()
    }

    /// Laisse un effet à cet endroit de l'écran, même si la zone de jeu bouge ensuite.
    func fixer(_ calque: CALayer, a global: CGPoint) {
        effetsFixes.append((calque, global))
        replacerEffetsFixes()
    }

    func replacerEffetsFixes() {
        effetsFixes.removeAll { $0.calque.superlayer == nil }
        let zone = fenetres.fenetre.frame.origin
        for effet in effetsFixes {
            effet.calque.position = CGPoint(x: effet.global.x - zone.x, y: effet.global.y - zone.y)
        }
    }

    /// Avec des dessins : une faille lumineuse au départ (si elle est dans la zone de jeu) et, sauf `sansArrivee`, une à l'arrivée.
    /// Sinon la fumée, à l'arrivée ou, si `fumeeAuDepart` est donné, à cet endroit de la vue.
    func effetTeleportation(depart: CGPoint, fumeeAuDepart: CGPoint? = nil, sansArrivee: Bool = false) {
        guard apparence.aUnePlanche else {
            Apparence.fumee(dans: fenetres.calque, a: fumeeAuDepart ?? apparence.position)
            return
        }
        if let pointDepart = fenetres.localement(depart) {
            Apparence.faille(dans: fenetres.calque, a: pointDepart, couleur: apparence.teinte)
        }
        if !sansArrivee {
            Apparence.faille(dans: fenetres.calque, a: apparence.position, couleur: apparence.teinte)
        }
    }

    // MARK: - Une image

    private func image(_ temps: TimeInterval) {
        let dt = min(temps - (derniereImage ?? temps), Cadence.etapeMax(images: imagesParSeconde))
        derniereImage = temps
        guard dt > 0 else { return }
        let t = maintenant

        // Pendant qu'une fenêtre l'embarque, on relit les fenêtres à chaque image pour suivre sans à-coups ;
        // bouton de souris enfoncé (une fenêtre bouge peut-être) : on relit plus souvent.
        if t < embarqueeJusqua {
            monde.lire()
        } else if NSEvent.pressedMouseButtons != 0, t - derniereLectureRapide >= 1 / Reglages.lecturesFenetresRapides {
            derniereLectureRapide = t
            monde.lire()
        }

        if t >= prochainTicCerveau {
            prochainTicCerveau = t + 1 / Reglages.ticsCerveauParSeconde
            penser(t: t)
            vivre(t: t)
        }
        suivreLaSouris(t: t)

        if suivreChuteEvitee(t: t) {
            // Il se concentre, a disparu ou rattrape ses lunettes : la physique attend.
        } else if suivrePassage(t: t) {
            // Elle court vers le bord de l'écran (ou en revient).
        } else if resterCachee(t: t) {
            // Suspendue sous la barre de menu ou l'encoche : bras levés.
            apparence.montrerBras(cachette?.plateforme == nil)
        } else {
            let carte = monde.carte
            physique.vitesseMaxChute = vitessePlane
            let planait = physique.plane
            let evenements = physique.avancer(dt: dt, carte: carte)
            if planait, evenements.contains(where: { if case .atterri = $0 { true } else { false } }) {
                seposerEnPlanant(t: t)
            }
            let signaux = comportement.decider(dt: dt, physique: &physique, carte: carte, evenements: evenements)
            for signal in signaux { jouer(signal) }
            if evenements.contains(.quitteLeSol) || evenements.contains(.lachePrise) {
                _ = eviterLaChute(vitesse: physique.vitesse)
            }
            semerPlumes(t: t)
            if evenements.contains(.embarquee) { embarqueeJusqua = t + 0.5 }
            apparence.montrerBras(t < embarqueeJusqua && physique.estAuSol)
        }

        if chuteEvitee != nil { placerPendantChuteEvitee(t: t) } else { placer() }
        animer()
        facteur.suivre()
        choisirCadence(t: t)
    }

    /// 60 images/s quand elle saute ou court, 30 quand elle marche, bien moins quand rien ne bouge.
    private func choisirCadence(t: TimeInterval) {
        let souris = NSEvent.mouseLocation
        let enScene = passage != nil || chuteEvitee != nil || scene != nil || t < embarqueeJusqua
        imagesParSeconde = Cadence.images(
            saute: (!physique.estAuSol || interaction.enCourse) && cerveau.branche,
            bouge: !physique.estAuSol || physique.enMarche || interaction.enCourse || enScene,
            sourisProche: NSEvent.pressedMouseButtons != 0
                || hypot(souris.x - physique.position.x, souris.y - physique.position.y) < Reglages.distanceSourisProche,
            dort: cerveau.sommeil == .dort)
        fenetres.changerImagesParSeconde(imagesParSeconde)
    }

    func jouer(_ signal: SignalCorps) {
        switch signal {
        case .saute, .grimpe, .embarquee:
            break
        case .cri:
            Son.cri.jouer()
        case .atterrissage(let hauteur):
            if hauteur > 20 { apparence.ecraser(force: hauteur / Reglages.hauteurEtourdie) }
            if hauteur > Reglages.hauteurReception {
                atterritJusqua = max(atterritJusqua, maintenant + Reglages.dureeAtterrissage)
            }
        case .etourdie:
            apparence.ecraser(force: 1)
            apparence.montrerEtoiles(true)
            Son.rebond.jouer()
        case .finEtourdie:
            apparence.montrerEtoiles(false)
        case .teleportee(let depart):
            placer()
            effetTeleportation(depart: depart)
            Son.fumee.jouer()
        }
    }

    private func dessinerPlateformes() {
        fenetres.dessinerPlateformes(afficherPlateformes ? monde.carte : nil)
    }
}
