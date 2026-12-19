import AppKit
import QuartzCore

/// La créature d'un ami à l'écran : une bande transparente au ras du Dock, large comme l'écran, qui
/// n'existe que pendant la visite. Elle entre par un bord, s'arrête, attend un clic, puis repart.
@MainActor
final class BandeVisite {
    /// Ce qu'elle vient faire.
    enum Motif: Equatable {
        case donner(PetitObjet)
        /// Elle passe juste la tête au bord de l'écran, avec un petit coucou.
        case coucou
        case saluer
    }

    private enum Etape { case entre, attend, repart }

    private var fenetre: FenetreScene?
    private var invitee = Apparence()
    private let decor = Calque()
    private var minuteur: Timer?
    private var trajet = Trajet(ecran: 0...1, souris: 0)
    private var motif = Motif.saluer
    private var etape = Etape.entre
    private var debutEtape: TimeInterval = 0
    private var attente: TimeInterval = 0
    private var texte = ""
    private var statut: String?
    private var surClic: () -> Void = {}
    private var surArret: () -> Void = {}
    /// Vrai si elle est partie d'elle-même, sans qu'on ait cliqué.
    private var surFin: (_ sansClic: Bool) -> Void = { _ in }
    private var cliquee = false
    /// Décalage entre les x de l'écran et ceux de la fenêtre.
    private var origineX: CGFloat = 0

    var estOccupee: Bool { fenetre != nil }

    func jouer(_ ami: Ami, motif: Motif, texte: String, ecran: EcranMonde, hote: CGFloat?, attente: TimeInterval,
               surArret: @escaping () -> Void = {}, surClic: @escaping () -> Void, surFin: @escaping (_ sansClic: Bool) -> Void) {
        arreter()
        self.motif = motif
        self.attente = attente
        self.texte = texte
        statut = ami.statut
        (self.surArret, self.surClic, self.surFin, cliquee) = (surArret, surClic, surFin, false)
        origineX = ecran.cadre.minX
        let souris = NSEvent.mouseLocation.x - origineX
        let largeur = ecran.cadre.width
        trajet = motif == .coucou
            ? Trajet(coucouAuBord: 0...largeur, souris: souris)
            : Trajet(ecran: 0...largeur, souris: souris, hote: hote.map { $0 - ecran.cadre.minX })

        let zone = CGRect(x: ecran.cadre.minX, y: ecran.hauteurSol, width: largeur, height: ReglagesVisites.hauteurBande)
        let fenetre = FenetreScene(taille: zone.size)
        let vue = VueBande(frame: CGRect(origin: .zero, size: zone.size))
        vue.surClic = { [weak self] in self?.clic() }
        fenetre.contentView = vue
        fenetre.setFrameOrigin(zone.origin)
        self.fenetre = fenetre

        invitee = Apparence()
        invitee.habiller(Planche.charger(espece: ami.creature.espece))
        let (r, v, b) = ami.creature.couleur.teinte.rvb
        invitee.teindre(NSColor(red: r, green: v, blue: b, alpha: 1), brillante: ami.creature.couleur.brillante)
        invitee.adulte = ami.creature.stade == .adulte || ami.creature.stade == .ancienne
        var tenue = Tenue(objets: ami.creature.objetsPortes)
        if case .donner = motif { tenue.sacoche = true }
        invitee.tenue = tenue
        decor.sublayers = nil
        vue.layer?.addSublayer(invitee.racine)
        vue.layer?.addSublayer(decor)

        passer(a: .entre)
        fenetre.orderFrontRegardless()
        let minuteur = Timer(timeInterval: 1 / ReglagesVisites.imagesParSeconde, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.image() }
        }
        RunLoop.main.add(minuteur, forMode: .common)
        self.minuteur = minuteur
        image()
    }

    /// Coupe court (plein écran, « Ne pas déranger ») : `surFin` n'est pas appelé.
    func arreter() {
        minuteur?.invalidate()
        minuteur = nil
        fenetre?.orderOut(nil)
        fenetre = nil
        surFin = { _ in }
    }

    /// Vrai tant qu'on peut encore lui confier quelque chose : elle arrive, ou elle attend le clic.
    var estLa: Bool { estOccupee && etape != .repart }

    /// Un mot de plus pendant sa visite : son étiquette change, sans refaire l'entrée.
    func changer(texte nouveau: String) {
        texte = nouveau
        guard estLa, etape == .attend else { return }
        invitee.sursaut()
        montrerDecor()
    }

    /// Elle repart, avec un petit signe.
    func repartir(avec symbole: String? = nil) {
        guard estOccupee, etape != .repart else { return }
        decor.sublayers = nil
        var tenue = invitee.tenue
        tenue.enMain = nil
        tenue.sacoche = false
        invitee.tenue = tenue
        if let symbole { invitee.envol(symbole) }
        passer(a: .repart)
    }

    /// On a pris ce qu'elle apportait sans cliquer sur elle (menu, notification).
    func congedier() {
        if etape == .attend { repartir(avec: "♥") } else { arreter() }
    }

    // MARK: - À chaque image

    private func passer(a nouvelle: Etape) {
        etape = nouvelle
        debutEtape = CACurrentMediaTime()
        invitee.marcher(nouvelle != .attend && motif != .coucou)
        guard nouvelle == .attend else { return }
        if case .donner(let objet) = motif { invitee.tenue.enMain = objet }
        invitee.sursaut()
        (motif == .coucou ? Son.tink : .pop).jouer()
        montrerDecor()
        surArret()
    }

    private func image() {
        guard let fenetre else { return }
        let t = CACurrentMediaTime() - debutEtape
        let x: CGFloat
        switch etape {
        case .entre:
            x = trajet.entree(a: t)
            if t >= trajet.duree { passer(a: .attend) }
        case .attend:
            x = trajet.arret
            if t >= attente { repartir() }
        case .repart:
            x = trajet.sortie(a: t)
            if t >= trajet.duree { return finir() }
        }
        invitee.position = CGPoint(x: x, y: 0)
        let enMarche = etape != .attend && motif != .coucou
        let pas = Int(CACurrentMediaTime() * Reglages.imagesDeMarcheParSeconde)
        invitee.montrer(enMarche ? [Pose.marche1, .marche3, .marche2, .marche4][pas % 4] : .face,
                        versLaDroite: (etape == .repart) != trajet.versLaDroite)
        invitee.vivre(t: CACurrentMediaTime(), auRepos: !enMarche)

        // Elle ne capte la souris que sur elle, et seulement quand il y a quelque chose à faire.
        let souris = NSEvent.mouseLocation
        let cote = Reglages.tailleCreature
        let corps = CGRect(x: fenetre.frame.minX + x - cote / 2, y: fenetre.frame.minY, width: cote, height: cote * 1.3)
        invitee.regarder(CGVector(dx: souris.x - corps.midX, dy: souris.y - corps.midY))
        let capte = etape == .attend && corps.insetBy(dx: -6, dy: 0).contains(souris)
        if fenetre.ignoresMouseEvents == capte { fenetre.ignoresMouseEvents = !capte }
    }

    private func clic() {
        guard etape == .attend else { return }
        cliquee = true
        surClic()
        repartir(avec: "♥")
    }

    private func finir() {
        let fin = surFin
        let sansClic = !cliquee
        arreter()
        fin(sansClic)
    }

    // MARK: - Ce qu'il y a autour d'elle

    /// Son étiquette (qui elle est, ce qu'elle apporte), son petit panneau, et la main du coucou.
    private func montrerDecor() {
        decor.sublayers = nil
        guard let largeur = fenetre?.frame.width else { return }
        let haut = Reglages.tailleCreature + 8 + invitee.tenue.depassement
        let etiquette = Dessin.calque(image: Dessin.bulle(texte), exacte: true)
        func caler(_ x: CGFloat, _ calque: CALayer) -> CGFloat {
            min(max(x, calque.bounds.width / 2 + 6), largeur - calque.bounds.width / 2 - 6)
        }
        etiquette.position = CGPoint(x: caler(trajet.arret, etiquette), y: haut + 18)
        apparaitre(etiquette, retard: 0)
        if let statut, !statut.isEmpty {
            let panneau = Dessin.calque(image: Dessin.pancarte(statut), exacte: true)
            let cote: CGFloat = trajet.versLaDroite ? -1 : 1
            panneau.position = CGPoint(x: caler(trajet.arret + cote * (Reglages.tailleCreature * 0.6 + panneau.bounds.width / 2), panneau),
                                       y: panneau.bounds.height / 2)
            apparaitre(panneau, retard: 0.25)
        }
        guard motif == .coucou, let main = PetitObjet.main.image else { return }
        let calque = Calque()
        calque.contents = main
        calque.magnificationFilter = .nearest
        calque.bounds = CGRect(x: 0, y: 0, width: main.width, height: main.height)
        calque.anchorPoint = CGPoint(x: 0.5, y: 0)
        calque.position = CGPoint(x: trajet.arret + (trajet.versLaDroite ? 30 : -30), y: 18)
        apparaitre(calque, retard: 0.1)
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let signe = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        signe.values = [0, 0.35, -0.2, 0.35, 0]
        signe.duration = 0.7
        signe.repeatCount = .infinity
        calque.add(signe, forKey: "coucou")
    }

    private func apparaitre(_ calque: CALayer, retard: TimeInterval) {
        let arrive = CABasicAnimation(keyPath: "transform.scale")
        arrive.fromValue = 0.2
        arrive.duration = 0.15
        arrive.beginTime = CACurrentMediaTime() + retard
        arrive.fillMode = .backwards
        calque.add(arrive, forKey: "arrive")
        decor.addSublayer(calque)
    }
}

private final class VueBande: NSView {
    var surClic: () -> Void = {}

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) n'est pas utilisé")
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { surClic() }
}
