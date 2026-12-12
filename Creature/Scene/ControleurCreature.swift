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

    private var derniereImage: TimeInterval?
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
        fenetres.surChangementEcrans = { [weak self] in self?.monde.lire(forcer: true) }
        monde.surMiseAJour = { [weak self] _ in self?.dessinerPlateformes() }
        monde.demarrer()
        apparaitre()
        fenetres.demarrer()
    }

    /// Le profil choisi à l'accueil (provisoire : le modèle sera celui de B).
    private(set) var profil: ProfilCreature?

    func appliquer(_ profil: ProfilCreature) {
        self.profil = profil
        apparence.habiller(Planche.charger(espece: profil.espece))
        let (r, v, b) = profil.couleur.teinte.rvb
        apparence.teindre(NSColor(red: r, green: v, blue: b, alpha: 1), brillante: profil.couleur.brillante)
    }

    /// Une bulle au-dessus de sa tête (symbole).
    func direBulle(_ texte: String) {
        apparence.bulle(texte)
    }

    /// Elle arrive par le haut de l'écran principal et tombe sur ce qu'elle trouve.
    private func apparaitre() {
        guard let ecran = monde.carte.ecrans.first else { return }
        physique = MoteurPhysique(position: CGPoint(x: ecran.cadre.midX, y: ecran.basBarreMenu))
        physique.tomber()
        placer()
    }

    /// Dessine la créature à sa position (la zone de jeu se recentre si besoin).
    func placer() {
        apparence.position = fenetres.placer(pieds: physique.position)
    }

    /// D'où elle part : dans la vue (pour la fumée) et en coordonnées globales (la zone de jeu peut bouger).
    struct Depart {
        let local: CGPoint
        let global: CGPoint
    }

    var depart: Depart {
        Depart(local: apparence.position, global: fenetres.globalement(apparence.position))
    }

    /// Avec des dessins : une faille lumineuse au départ (si elle est dans la zone de jeu) et une à l'arrivée.
    /// Sinon la fumée, à l'arrivée ou, si `fumeeAuDepart`, au départ.
    func effetTeleportation(de depart: Depart, fumeeAuDepart: Bool = false) {
        guard apparence.aUnePlanche else {
            Apparence.fumee(dans: fenetres.calque, a: fumeeAuDepart ? depart.local : apparence.position)
            return
        }
        if let pointDepart = fenetres.localement(depart.global) {
            Apparence.faille(dans: fenetres.calque, a: pointDepart, couleur: apparence.teinte)
        }
        Apparence.faille(dans: fenetres.calque, a: apparence.position, couleur: apparence.teinte)
    }

    // MARK: - Une image

    private func image(_ temps: TimeInterval) {
        let dt = min(temps - (derniereImage ?? temps), 1.0 / 20)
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

        if resterCachee(t: t) {
            // Suspendue sous la barre de menu ou l'encoche : bras levés.
            apparence.montrerBras(cachette?.plateforme == nil)
        } else {
            let carte = monde.carte
            let evenements = physique.avancer(dt: dt, carte: carte)
            let signaux = comportement.decider(dt: dt, physique: &physique, carte: carte, evenements: evenements)
            for signal in signaux { jouer(signal) }
            if evenements.contains(.embarquee) { embarqueeJusqua = t + 0.5 }
            apparence.montrerBras(t < embarqueeJusqua && physique.estAuSol)
        }

        placer()
        animer()
        // 30 images/s quand elle marche tranquillement, dort, ou que le Mac est sur batterie.
        let rapide = (!physique.estAuSol || interaction.enCourse) && cerveau.branche && cerveau.sommeil < .dort
        fenetres.changerImagesParSeconde(rapide ? Reglages.imagesParSeconde : Reglages.imagesParSecondeCalme)
    }

    func jouer(_ signal: SignalCorps) {
        switch signal {
        case .saute, .grimpe, .embarquee:
            break
        case .cri:
            Son.cri.jouer()
        case .atterrissage(let hauteur):
            if hauteur > 20 { apparence.ecraser(force: hauteur / Reglages.hauteurEtourdie) }
        case .etourdie:
            apparence.ecraser(force: 1)
            apparence.montrerEtoiles(true)
            Son.rebond.jouer()
        case .finEtourdie:
            apparence.montrerEtoiles(false)
        case .teleportee:
            let depart = depart
            placer()
            effetTeleportation(de: depart)
            Son.fumee.jouer()
        }
    }

    private func dessinerPlateformes() {
        fenetres.dessinerPlateformes(afficherPlateformes ? monde.carte : nil)
    }
}
