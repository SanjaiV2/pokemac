import AppKit
import QuartzCore

/// La bande de sol, au ras du Dock, où se retrouvent deux créatures pendant une visite en direct.
/// Elle ne montre que des positions (de 0 à 1 sur la largeur de l'écran) : chaque Mac dessine l'autre créature
/// à l'endroit que l'ami lui a dit, sans rien savoir de ce qu'il fait d'autre.
@MainActor
final class ScenePartagee {
    private final class Fantome {
        let apparence = Apparence()
        let etiquette: CALayer?
        var x: Double
        var cible: Double
        var sens = 1
        var marche = false
        var activite: ActiviteCommune?

        init(creature: CreatureAmie, depart: Double, etiquette: String?) {
            apparence.habiller(Planche.charger(espece: creature.espece))
            let (r, v, b) = creature.couleur.teinte.rvb
            apparence.teindre(NSColor(red: r, green: v, blue: b, alpha: 1), brillante: creature.couleur.brillante)
            apparence.adulte = creature.stade == .adulte || creature.stade == .ancienne
            apparence.tenue = Tenue(objets: creature.objetsPortes)
            self.etiquette = etiquette.map { Dessin.calque(image: Dessin.bulle($0), exacte: true) }
            (x, cible) = (depart, depart)
        }
    }

    private var fenetre: FenetreScene?
    private var minuteur: Timer?
    private var ami: Fantome?
    private var moi: Fantome?
    private var derniereImage: TimeInterval = 0
    private var largeur: CGFloat = 1
    private var cachee = false

    /// Un clic sur l'une des deux créatures : le menu des interactions.
    var surClic: () -> Void = {}

    var estLa: Bool { fenetre != nil }

    /// `moi` : ma créature, seulement quand c'est moi qui suis en visite (chez l'ami, je la vois avec la sienne).
    func montrer(sur ecran: EcranMonde, ami creatureAmie: CreatureAmie, pseudo: String, moi creatureMoi: CreatureAmie?, departMoi: Double) {
        arreter()
        largeur = ecran.cadre.width
        let zone = CGRect(x: ecran.cadre.minX, y: ecran.hauteurSol, width: largeur, height: ReglagesVisites.hauteurBande)
        let fenetre = FenetreScene(taille: zone.size)
        let vue = VueScene(frame: CGRect(origin: .zero, size: zone.size))
        vue.surClic = { [weak self] in self?.surClic() }
        fenetre.contentView = vue
        fenetre.setFrameOrigin(zone.origin)
        self.fenetre = fenetre

        let fantomeAmi = Fantome(creature: creatureAmie, depart: moiOuAmiDepart(visiteuse: creatureMoi == nil), etiquette: pseudo)
        ami = fantomeAmi
        moi = creatureMoi.map { Fantome(creature: $0, depart: departMoi, etiquette: nil) }
        for f in [fantomeAmi, moi].compactMap(\.self) {
            vue.layer?.addSublayer(f.apparence.racine)
            if let e = f.etiquette { vue.layer?.addSublayer(e) }
        }
        cachee = false
        fenetre.orderFrontRegardless()
        derniereImage = CACurrentMediaTime()
        let minuteur = Timer(timeInterval: 1 / ReglagesVisites.imagesParSeconde, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.image() }
        }
        RunLoop.main.add(minuteur, forMode: .common)
        self.minuteur = minuteur
        image()
    }

    /// La créature de la maison, quand elle n'a pas encore donné de nouvelles : au milieu, tranquille.
    private func moiOuAmiDepart(visiteuse: Bool) -> Double { visiteuse ? 0.5 : -0.05 }

    func arreter() {
        minuteur?.invalidate()
        minuteur = nil
        fenetre?.orderOut(nil)
        fenetre = nil
        (ami, moi) = (nil, nil)
    }

    /// Plein écran, réunion : la bande se cache le temps qu'il faut.
    func cacher(_ oui: Bool) {
        guard oui != cachee, let fenetre else { return }
        cachee = oui
        if oui { fenetre.orderOut(nil) } else { fenetre.orderFrontRegardless() }
    }

    /// Ce que l'ami fait : il va là-bas, dans ce sens.
    func viser(ami etat: EtatVisite) { viser(ami, etat) }

    /// Ma propre créature (la visiteuse) : elle marche d'elle-même, la scène la montre.
    func placer(moi etat: EtatVisite) { viser(moi, etat) }

    private func viser(_ fantome: Fantome?, _ etat: EtatVisite) {
        guard let fantome else { return }
        fantome.cible = etat.x
        fantome.sens = etat.sens >= 0 ? 1 : -1
        fantome.marche = etat.anim == "marche"
        let activite = ActiviteCommune(anim: etat.anim)
        if activite != fantome.activite, let activite {
            fantome.apparence.envol(activite.emoji, nombre: activite == .calin ? 5 : 3)
            if activite == .selfie { flasher() }
        }
        fantome.activite = activite
    }

    /// Le flash du selfie : toute la bande s'éclaire un instant.
    func flasher() {
        guard let calque = fenetre?.contentView?.layer, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let flash = CALayer()
        flash.frame = calque.bounds
        flash.backgroundColor = NSColor.white.withAlphaComponent(0.55).cgColor
        calque.addSublayer(flash)
        let fondu = CABasicAnimation(keyPath: "opacity")
        fondu.fromValue = 1
        fondu.toValue = 0
        fondu.duration = 0.5
        fondu.delegate = FinFlash(flash)
        flash.opacity = 0
        flash.add(fondu, forKey: "flash")
    }

    private final class FinFlash: NSObject, CAAnimationDelegate {
        let calque: CALayer
        init(_ calque: CALayer) { self.calque = calque }
        func animationDidStop(_ anim: CAAnimation, finished flag: Bool) { calque.removeFromSuperlayer() }
    }

    private func image() {
        guard let fenetre else { return }
        let t = CACurrentMediaTime()
        let dt = min(t - derniereImage, 0.1)
        derniereImage = t
        for f in [ami, moi].compactMap(\.self) { avancer(f, dt: dt, t: t) }
        // Elle ne capte la souris que sur l'une des deux créatures.
        let souris = NSEvent.mouseLocation
        let cote = Reglages.tailleCreature
        let capte = [ami, moi].compactMap(\.self).contains { f in
            CGRect(x: fenetre.frame.minX + CGFloat(f.x) * largeur - cote / 2, y: fenetre.frame.minY, width: cote, height: cote * 1.3)
                .insetBy(dx: -6, dy: 0).contains(souris)
        }
        if fenetre.ignoresMouseEvents == capte { fenetre.ignoresMouseEvents = !capte }
    }

    private func avancer(_ f: Fantome, dt: TimeInterval, t: TimeInterval) {
        // Ils se donnent des nouvelles 2 à 3 fois par seconde : on glisse vers la dernière.
        let reste = f.cible - f.x
        f.x += reste * min(1, dt * 7)
        let enChemin = abs(reste) * Double(largeur) > 4 || (f.marche && abs(reste) * Double(largeur) > 1)
        let px = CGFloat(f.x) * largeur
        f.apparence.position = CGPoint(x: px, y: 0)
        f.apparence.marcher(enChemin)
        let pas = Int(t * Reglages.imagesDeMarcheParSeconde)
        if !enChemin, let activite = f.activite {
            // Ensemble : les poses qu'elle a déjà, une image sur trois.
            f.apparence.montrer(activite.poses[Int(t * 3) % activite.poses.count], versLaDroite: f.sens > 0)
        } else {
            f.apparence.montrer(enChemin ? [Pose.marche1, .marche3, .marche2, .marche4][pas % 4] : .face, versLaDroite: f.sens > 0)
        }
        f.apparence.vivre(t: t, auRepos: !enChemin && f.activite == nil)
        if let e = f.etiquette {
            let haut = Reglages.tailleCreature + 8 + f.apparence.tenue.depassement
            let demi = e.bounds.width / 2 + 6
            e.position = CGPoint(x: min(max(px, demi), largeur - demi), y: haut + 18)
        }
    }
}

private final class VueScene: NSView {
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
