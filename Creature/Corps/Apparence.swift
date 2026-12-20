import AppKit
import QuartzCore

/// Ce qu'on voit de la créature, en calques Core Animation : les dessins de son espèce (`habiller`),
/// ou une forme provisoire (un carré arrondi) si elle n'en a pas. Le calque racine est ancré
/// au milieu du bas : sa position = les pieds.
@MainActor
final class Apparence {
    let racine = Calque()
    /// Le corps est dans son propre calque pour l'écraser sans bouger le reste.
    let corps = Calque()
    private let taille = Reglages.tailleCreature
    private let forme = Calque()
    private let brasGauche = Calque()
    private let brasDroit = Calque()
    private var etoiles: Calque?
    private var couleur = NSColor.systemOrange
    private var grise = false
    private var pale = false
    private var accessoireCalque: Calque?
    private var accessoireActuel: Accessoire?
    private var postureActuelle = NiveauSommeil.eveillee
    private let yeux = [Calque(), Calque()]
    private let pupilles = [Calque(), Calque()]
    private var regardActuel = CGPoint.zero
    private var prochaineRespiration: TimeInterval = 0
    private var prochainClignement: TimeInterval = 0
    private var prochainBalancement: TimeInterval = 0
    private var dansant = false
    private var brillante = false
    private var prochainEclat: TimeInterval = 0
    private var marchant = false
    /// Les calques des dessins de l'espèce ; nil = forme provisoire.
    private var habit: CalquesPlanche?
    /// Ce qu'elle porte et ce qu'elle tient (rien sans dessins).
    var tenue = Tenue() { didSet { habit?.tenue = tenue } }
    /// Stade Adulte (ou Ancienne) : un liseré de sa teinte.
    var adulte = false { didSet { habit?.adulte = adulte } }
    /// « Réduire les animations » (Accessibilité) : plus de respiration, de danse ni de balancement.
    private var animationsReduites: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    init() {
        let cadre = CGRect(x: 0, y: 0, width: taille, height: taille)
        racine.bounds = cadre
        racine.anchorPoint = CGPoint(x: 0.5, y: 0)
        corps.bounds = cadre
        corps.anchorPoint = CGPoint(x: 0.5, y: 0)
        corps.position = CGPoint(x: taille / 2, y: 0)
        racine.addSublayer(corps)

        forme.anchorPoint = CGPoint(x: 0.5, y: 0)
        forme.frame = cadre
        forme.cornerRadius = taille * 0.22
        forme.backgroundColor = couleur.cgColor
        corps.addSublayer(forme)

        for (bras, cote) in [(brasGauche, -1.0), (brasDroit, 1.0)] {
            bras.bounds = CGRect(x: 0, y: 0, width: taille * 0.3, height: 5)
            bras.cornerRadius = 2.5
            bras.backgroundColor = couleur.cgColor
            bras.position = CGPoint(x: taille / 2 + cote * taille * 0.6, y: taille * 0.6)
            bras.isHidden = true
            corps.addSublayer(bras)
        }

        for (oeil, pupille) in zip(yeux, pupilles) {
            oeil.bounds = CGRect(x: 0, y: 0, width: 11, height: 13)
            oeil.cornerRadius = 5.5
            oeil.backgroundColor = NSColor.white.cgColor
            pupille.bounds = CGRect(x: 0, y: 0, width: 6, height: 7)
            pupille.cornerRadius = 3
            pupille.backgroundColor = NSColor.black.cgColor
            pupille.position = CGPoint(x: 5.5, y: 6.5)
            oeil.addSublayer(pupille)
            corps.addSublayer(oeil)
        }
        placerYeux(hauteur: 1)
    }

    private func placerYeux(hauteur: CGFloat) {
        let y = taille * hauteur * 0.62
        yeux[0].position = CGPoint(x: taille * 0.33, y: y)
        yeux[1].position = CGPoint(x: taille * 0.67, y: y)
    }

    // MARK: - Vivante (règle d'or n° 5 : jamais deux fois la même boucle)

    /// Appelé quelques fois par seconde : respiration, clignements et balancements à des moments variés.
    func vivre(t: TimeInterval, auRepos: Bool) {
        let endormie = postureActuelle == .dort
        if t >= prochaineRespiration {
            let duree = endormie ? Double.random(in: 4...5.5) : Double.random(in: 2.6...4.2)
            prochaineRespiration = t + duree
            if !animationsReduites {
                let souffle = CAKeyframeAnimation(keyPath: "transform.scale.y")
                let ampleur = endormie ? 0.07 : Double.random(in: 0.03...0.05)
                souffle.values = [1, 1 + ampleur, 1]
                souffle.keyTimes = [0, 0.45, 1]
                souffle.duration = duree
                souffle.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                (habit?.dessin ?? forme).add(souffle, forKey: "souffle")
            }
        }
        if t >= prochainClignement {
            prochainClignement = t + Double.random(in: 2...7)
            if !endormie { cligner(double: Double.random(in: 0...1) < 0.2) }
        }
        if brillante, t >= prochainEclat {
            prochainEclat = t + Double.random(in: 8...16)
            envol("✦", nombre: 2, couleur: .systemYellow)
        }
        if auRepos, t >= prochainBalancement {
            prochainBalancement = t + Double.random(in: 6...14)
            if !animationsReduites, !endormie, !dansant {
                let balance = CAKeyframeAnimation(keyPath: "transform.rotation.z")
                let angle = Double.random(in: 0.04...0.08)
                balance.values = [0, angle, -angle, 0]
                balance.duration = Double.random(in: 1.6...2.4)
                balance.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                corps.add(balance, forKey: "balance")
            }
        }
    }

    private func cligner(double: Bool) {
        let clignement = CAKeyframeAnimation(keyPath: "transform.scale.y")
        clignement.values = double ? [1, 0.1, 1, 0.1, 1] : [1, 0.1, 1]
        clignement.duration = double ? 0.32 : 0.15
        if let habit {
            habit.cligner(clignement)
        } else {
            yeux.forEach { $0.add(clignement, forKey: "clignement") }
        }
    }

    /// Les pupilles suivent un point (relatif au centre de la créature), ou regardent devant elle.
    func regarder(_ direction: CGVector) {
        if let habit {
            habit.regarder(direction)
            return
        }
        let longueur = max(hypot(direction.dx, direction.dy), 0.001)
        let cible = CGPoint(x: (direction.dx / longueur * 2.5).rounded(), y: (direction.dy / longueur * 3).rounded())
        guard cible != regardActuel else { return }
        regardActuel = cible
        pupilles.forEach { $0.position = CGPoint(x: 5.5 + cible.x, y: 6.5 + cible.y) }
    }

    /// Petit rebond à chaque pas.
    func marcher(_ actif: Bool) {
        guard actif != marchant else { return }
        marchant = actif
        guard actif, !animationsReduites else {
            corps.removeAnimation(forKey: "pas")
            return
        }
        let pas = CAKeyframeAnimation(keyPath: "position.y")
        pas.values = [0, 2, 0]
        pas.duration = 0.3
        pas.repeatCount = .infinity
        pas.isAdditive = true
        corps.add(pas, forKey: "pas")
    }

    /// Danse en rythme (110 battements par minute : on ne lit pas le son, juste le tempo).
    func danser(_ actif: Bool) {
        guard actif != dansant else { return }
        dansant = actif
        guard actif, !animationsReduites else {
            corps.removeAnimation(forKey: "danse")
            return
        }
        let battement = 60.0 / Reglages.tempoDanse
        let saut = CAKeyframeAnimation(keyPath: "position.y")
        saut.values = [0, 5, 0]
        saut.timingFunctions = [CAMediaTimingFunction(name: .easeOut), CAMediaTimingFunction(name: .easeIn)]
        saut.duration = battement
        saut.repeatCount = .infinity
        saut.isAdditive = true
        let balance = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        balance.values = [-0.12, 0.12, -0.12]
        balance.duration = battement * 2
        balance.repeatCount = .infinity
        let groupe = CAAnimationGroup()
        groupe.animations = [saut, balance]
        groupe.duration = .infinity
        corps.add(groupe, forKey: "danse")
    }

    /// Ne montre que la partie entre deux x locaux (le reste est « derrière » une fenêtre) ; nil = tout.
    func montrerSeulement(xMin: CGFloat?, xMax: CGFloat?) {
        guard xMin != nil || xMax != nil else {
            racine.mask = nil
            return
        }
        let masque = Calque()
        masque.backgroundColor = NSColor.black.cgColor
        let gauche = xMin ?? -taille
        let droite = xMax ?? taille * 2
        masque.frame = CGRect(x: gauche, y: -taille, width: max(0, droite - gauche), height: taille * 4)
        racine.mask = masque
    }

    var position: CGPoint {
        get { racine.position }
        set { racine.position = newValue }
    }

    // MARK: - Animations ponctuelles (jouées par macOS, sans coût CPU pour l'app)

    /// Petit écrasement à l'atterrissage (plus fort si la chute est haute).
    func ecraser(force: CGFloat = 1) {
        let f = min(max(force, 0.3), 1)
        let x = CAKeyframeAnimation(keyPath: "transform.scale.x")
        x.values = [1, 1 + 0.3 * f, 1]
        let y = CAKeyframeAnimation(keyPath: "transform.scale.y")
        y.values = [1, 1 - 0.3 * f, 1]
        let groupe = CAAnimationGroup()
        groupe.animations = [x, y]
        groupe.duration = 0.25
        groupe.timingFunction = CAMediaTimingFunction(name: .easeOut)
        corps.add(groupe, forKey: "ecrasement")
    }

    /// Petit bond de surprise (clic).
    func sursaut() {
        let saut = CAKeyframeAnimation(keyPath: "position.y")
        saut.values = [0, 10, 0]
        saut.keyTimes = [0, 0.35, 1]
        saut.duration = 0.18
        saut.isAdditive = true
        corps.add(saut, forKey: "sursaut")
    }

    /// Petit tremblement (bouderie, panique, peur).
    func trembler(duree: TimeInterval = 0.4) {
        let tremble = CAKeyframeAnimation(keyPath: "position.x")
        tremble.values = [0, 2, -2, 2, -2, 0]
        tremble.duration = 0.16
        tremble.repeatCount = Float(max(1, duree / 0.16))
        tremble.isAdditive = true
        corps.add(tremble, forKey: "tremble")
    }

    /// Tenue au bout du curseur : elle se balance.
    func gigoter(_ actif: Bool) {
        guard actif else {
            corps.removeAnimation(forKey: "gigote")
            return
        }
        // Tenue par le haut : elle se balance comme un pendule autour du haut de sa tête.
        let angle = Reglages.balancementTenue
        let balance = CAKeyframeAnimation(keyPath: "transform")
        balance.values = [0, angle, 0, -angle, 0].map { NSValue(caTransform3D: pivoter(angle: $0, autourDeY: taille)) }
        balance.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: 4)
        balance.duration = Reglages.dureeBalancementTenue
        balance.repeatCount = .infinity
        corps.add(balance, forKey: "gigote")
    }

    /// Une rotation autour du point (milieu, y) du corps (le point d'ancrage est en bas au milieu).
    private func pivoter(angle: CGFloat, autourDeY y: CGFloat) -> CATransform3D {
        CATransform3DTranslate(CATransform3DRotate(CATransform3DMakeTranslation(0, y, 0), angle, 0, 0, 1), 0, -y, 0)
    }

    /// Bras provisoires (suspendue, embarquée) ; avec des dessins, la pose suffit.
    func montrerBras(_ visibles: Bool) {
        let montres = visibles && habit == nil
        brasGauche.isHidden = !montres
        brasDroit.isHidden = !montres
    }

    /// Couleur grisée (bouderie) ou normale.
    func griser(_ actif: Bool) {
        grise = actif
        appliquerCouleur()
    }

    /// La couleur choisie à l'accueil ; « brillante » = petits éclats de temps en temps.
    func teindre(_ nouvelle: NSColor, brillante: Bool) {
        couleur = nouvelle
        self.brillante = brillante
        appliquerCouleur()
    }

    /// Pâle quand la batterie est presque vide.
    func palir(_ actif: Bool) {
        guard actif != pale else { return }
        pale = actif
        appliquerCouleur()
    }

    /// La couleur à montrer : grise si elle boude, pâle si la batterie est faible.
    var teinte: NSColor {
        grise ? .systemGray : pale ? (couleur.blended(withFraction: 0.5, of: .white) ?? couleur) : couleur
    }

    private func appliquerCouleur() {
        let cible = teinte.cgColor
        habit?.teindre(cible, animer: true)
        for calque in [forme, brasGauche, brasDroit] {
            let transition = CABasicAnimation(keyPath: "backgroundColor")
            transition.fromValue = calque.backgroundColor
            transition.toValue = cible
            transition.duration = 0.3
            calque.backgroundColor = cible
            calque.add(transition, forKey: "couleur")
        }
    }

    /// Debout, assise, allongée, endormie. Avec des dessins, la pose suffit (choisie par `montrer`) ;
    /// sinon la forme provisoire se tasse.
    func posture(_ niveau: NiveauSommeil) {
        guard niveau != postureActuelle else { return }
        postureActuelle = niveau
        if let habit {
            habit.fermerYeux(niveau == .dort)
        } else {
            tasser(niveau)
        }
    }

    private func tasser(_ niveau: NiveauSommeil) {
        let (hauteur, largeur): (CGFloat, CGFloat) = switch niveau {
        case .eveillee: (1, 1)
        case .assise: (0.82, 1)
        case .allongee: (0.6, 1.15)
        case .dort: (0.55, 1.2)
        }
        let cadre = CGRect(x: taille * (1 - largeur) / 2, y: 0, width: taille * largeur, height: taille * hauteur)
        let transition = CABasicAnimation(keyPath: "bounds")
        transition.fromValue = forme.bounds
        transition.duration = 0.4
        forme.frame = cadre
        forme.add(transition, forKey: "posture")
        placerYeux(hauteur: hauteur)
        yeux.forEach { $0.transform = niveau == .dort ? CATransform3DMakeScale(1, 0.12, 1) : CATransform3DIdentity }
    }

    /// Un petit objet à côté d'elle (le dessin de son activité, sinon un emoji), ou rien.
    func accessoire(_ accessoire: Accessoire?) {
        guard accessoire != accessoireActuel else { return }
        accessoireActuel = accessoire
        accessoireCalque?.removeFromSuperlayer()
        accessoireCalque = nil
        let calque: Calque
        switch accessoire {
        case nil: return
        case .objet(let objet):
            if let dessin = Planche.objetActivite(objet) {
                calque = calqueObjet(dessin)
            } else {
                calque = calqueEmoji(objet.emoji)
            }
        case .emoji(let texte):
            calque = calqueEmoji(texte)
        }
        racine.addSublayer(calque)
        accessoireCalque = calque
    }

    private func calqueEmoji(_ texte: String) -> Calque {
        let calque = Dessin.calque(image: Dessin.symbole(texte, taille: 18))
        calque.position = texte == "💤" ? CGPoint(x: taille * 0.85, y: taille * 0.9) : CGPoint(x: taille + 8, y: taille * 0.35)
        return calque
    }

    /// L'objet posé au sol à côté d'elle (ses parties lumineuses dans sa teinte), qui se balance doucement.
    private func calqueObjet(_ dessin: (corps: CGImage, lueur: CGImage?)) -> Calque {
        let echelle = Reglages.pointsParPixelDessin
        let cadre = CGRect(x: 0, y: 0, width: CGFloat(dessin.corps.width) * echelle, height: CGFloat(dessin.corps.height) * echelle)
        let calque = Calque()
        calque.bounds = cadre
        calque.anchorPoint = CGPoint(x: 0.5, y: 0)
        calque.position = CGPoint(x: taille + Reglages.ecartObjetActivite, y: 0)
        let corps = Calque()
        corps.frame = cadre
        corps.contents = dessin.corps
        corps.magnificationFilter = .nearest
        calque.addSublayer(corps)
        if let lueur = dessin.lueur {
            let lumiere = Calque()
            lumiere.frame = cadre
            lumiere.backgroundColor = teinte.cgColor
            let masque = Calque()
            masque.frame = cadre
            masque.contents = lueur
            masque.magnificationFilter = .nearest
            lumiere.mask = masque
            calque.addSublayer(lumiere)
        }
        if !animationsReduites {
            let balance = CABasicAnimation(keyPath: "transform.rotation.z")
            balance.fromValue = -Reglages.balancementObjetActivite
            balance.toValue = Reglages.balancementObjetActivite
            balance.duration = Reglages.dureeBalancementObjet
            balance.autoreverses = true
            balance.repeatCount = .infinity
            balance.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            calque.add(balance, forKey: "balance")
        }
        return calque
    }

    /// Trois étoiles qui tournent au-dessus de la tête (étourdie, tournis).
    func montrerEtoiles(_ visibles: Bool) {
        etoiles?.removeFromSuperlayer()
        etoiles = nil
        guard visibles else { return }
        let ronde = Calque()
        ronde.position = CGPoint(x: taille / 2, y: taille + 8 + tenue.depassement)
        let chemin = CGPath(ellipseIn: CGRect(x: -16, y: -5, width: 32, height: 10), transform: nil)
        for i in 0..<3 {
            let etoile = Dessin.calque(image: Dessin.symbole("★", taille: 12, couleur: .systemYellow))
            let orbite = CAKeyframeAnimation(keyPath: "position")
            orbite.path = chemin
            orbite.calculationMode = .paced
            orbite.duration = 1
            orbite.repeatCount = .infinity
            orbite.timeOffset = Double(i) / 3
            etoile.add(orbite, forKey: "orbite")
            ronde.addSublayer(etoile)
        }
        racine.addSublayer(ronde)
        etoiles = ronde
    }

    /// Bulle au-dessus de la tête : un symbole (le langage de la créature) qui apparaît puis s'efface.
    func bulle(_ texte: String, duree: TimeInterval = 2) {
        racine.sublayers?.filter { $0.name == "bulle" }.forEach { $0.removeFromSuperlayer() }
        let bulle = Dessin.calque(image: Dessin.bulle(texte))
        bulle.name = "bulle"
        bulle.position = CGPoint(x: taille / 2, y: taille + 32 + tenue.depassement)
        let apparition = CABasicAnimation(keyPath: "transform.scale")
        apparition.fromValue = 0.3
        apparition.toValue = 1
        apparition.duration = 0.12
        let disparition = CABasicAnimation(keyPath: "opacity")
        disparition.fromValue = 1
        disparition.toValue = 0
        disparition.beginTime = duree
        disparition.duration = 0.3
        disparition.fillMode = .forwards
        let groupe = CAAnimationGroup()
        groupe.animations = [apparition, disparition]
        groupe.duration = duree + 0.3
        groupe.fillMode = .forwards
        groupe.isRemovedOnCompletion = false
        bulle.add(groupe, forKey: "vie")
        racine.addSublayer(bulle)
        retirer(bulle, apres: duree + 0.3)
    }

    /// Quelques symboles qui montent et s'envolent (cœurs, notes…).
    func envol(_ symbole: String, nombre: Int = 3, couleur: NSColor = .systemPink) {
        let maintenant = CACurrentMediaTime()
        for i in 0..<nombre {
            let s = Dessin.calque(image: Dessin.symbole(symbole, taille: 14, couleur: couleur))
            s.position = CGPoint(x: taille / 2 + CGFloat(i - nombre / 2) * 12, y: taille * 0.8)
            s.opacity = 0
            let monte = CABasicAnimation(keyPath: "position")
            monte.toValue = CGPoint(x: s.position.x + CGFloat.random(in: -8...8), y: s.position.y + 36)
            let fondu = CAKeyframeAnimation(keyPath: "opacity")
            fondu.values = [0, 1, 1, 0]
            fondu.keyTimes = [0, 0.1, 0.7, 1]
            let groupe = CAAnimationGroup()
            groupe.animations = [monte, fondu]
            groupe.duration = 1.3
            groupe.beginTime = maintenant + Double(i) * 0.15
            s.add(groupe, forKey: "envol")
            racine.addSublayer(s)
            retirer(s, apres: 1.3 + Double(i) * 0.15)
        }
    }

    /// Petit nuage de fumée à un endroit d'un calque (téléportation).
    static func fumee(dans parent: CALayer, a point: CGPoint) {
        for i in 0..<6 {
            let bouffee = Calque()
            bouffee.bounds = CGRect(x: 0, y: 0, width: 16, height: 16)
            bouffee.cornerRadius = 8
            bouffee.backgroundColor = NSColor(white: 0.92, alpha: 0.9).cgColor
            bouffee.position = CGPoint(x: point.x, y: point.y + 20)
            bouffee.opacity = 0
            let angle = CGFloat(i) * .pi / 3
            let part = CABasicAnimation(keyPath: "position")
            part.toValue = CGPoint(x: point.x + cos(angle) * 28, y: point.y + 20 + sin(angle) * 28)
            let grossit = CABasicAnimation(keyPath: "transform.scale")
            grossit.toValue = 2
            let fondu = CABasicAnimation(keyPath: "opacity")
            fondu.fromValue = 1
            fondu.toValue = 0
            let groupe = CAAnimationGroup()
            groupe.animations = [part, grossit, fondu]
            groupe.duration = 0.45
            bouffee.add(groupe, forKey: "fumee")
            parent.addSublayer(bouffee)
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(0.45))
                bouffee.removeFromSuperlayer()
            }
        }
    }

    /// Fente lumineuse verticale qui s'ouvre puis se referme à un endroit d'un calque (téléportation de l'espèce dessinée).
    static func faille(dans parent: CALayer, a point: CGPoint, couleur: NSColor) {
        let duree = Reglages.dureeFaille
        let fente = Calque()
        let taille = Reglages.tailleFaille
        fente.bounds = CGRect(origin: .zero, size: taille)
        fente.cornerRadius = taille.width / 2
        fente.backgroundColor = couleur.withAlphaComponent(Reglages.opaciteFaille).cgColor
        fente.borderColor = couleur.cgColor
        fente.borderWidth = Reglages.bordFaille
        fente.position = CGPoint(x: point.x, y: point.y + taille.height / 2)
        fente.opacity = 0
        let animation: CAAnimation
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            let fondu = CAKeyframeAnimation(keyPath: "opacity")
            fondu.values = [0, 1, 0]
            animation = fondu
        } else {
            let ouvre = CAKeyframeAnimation(keyPath: "transform.scale.y")
            ouvre.values = [0, 1, 0]
            let visible = CAKeyframeAnimation(keyPath: "opacity")
            visible.values = [1, 1, 1]
            let groupe = CAAnimationGroup()
            groupe.animations = [ouvre, visible]
            animation = groupe
        }
        animation.duration = duree
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        fente.add(animation, forKey: "faille")
        parent.addSublayer(fente)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(duree))
            fente.removeFromSuperlayer()
        }
    }

    /// Téléportation éclair (le Lecteur) : un éclair blanc à la taille de la créature et des traits de
    /// vitesse verticaux dans la teinte, qui filent vers le haut ou vers le bas. Tout est dans le calque
    /// rendu (placé aux pieds) : on peut le déplacer si la zone de jeu bouge pendant l'effet.
    @discardableResult
    static func transmission(dans parent: CALayer, a point: CGPoint, couleur: NSColor, versLeHaut: Bool) -> CALayer {
        let duree = Reglages.dureeTransmission
        let taille = Reglages.tailleCreature
        let reduit = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let effet = Calque()
        effet.position = point
        let eclair = Calque()
        eclair.bounds = CGRect(x: 0, y: 0, width: taille * 0.6, height: taille)
        eclair.cornerRadius = taille * 0.3
        eclair.backgroundColor = NSColor.white.withAlphaComponent(0.9).cgColor
        eclair.shadowColor = couleur.cgColor
        eclair.shadowOpacity = 1
        eclair.shadowRadius = 8
        eclair.shadowOffset = .zero
        eclair.position = CGPoint(x: 0, y: taille / 2)
        eclair.opacity = 0
        let fondu = CAKeyframeAnimation(keyPath: "opacity")
        fondu.values = [1, 0.8, 0]
        let affine = CAKeyframeAnimation(keyPath: "transform.scale.x")
        affine.values = reduit ? [1, 1, 1] : [1, 0.4, 0.05]
        let groupe = CAAnimationGroup()
        groupe.animations = [fondu, affine]
        groupe.duration = duree
        eclair.add(groupe, forKey: "eclair")
        effet.addSublayer(eclair)
        if !reduit {
            let sens: CGFloat = versLeHaut ? 1 : -1
            for i in 0..<6 {
                let trait = Calque()
                let longueur = taille * (0.4 + 0.12 * CGFloat(i % 3))
                trait.bounds = CGRect(x: 0, y: 0, width: 2, height: longueur)
                trait.backgroundColor = couleur.cgColor
                let x = (CGFloat(i) - 2.5) * taille * 0.12
                let y = taille * (0.2 + 0.13 * CGFloat((i * 2) % 5))
                trait.position = CGPoint(x: x, y: y)
                trait.opacity = 0
                let file = CABasicAnimation(keyPath: "position")
                file.toValue = CGPoint(x: x, y: y + sens * taille)
                let disparait = CABasicAnimation(keyPath: "opacity")
                disparait.fromValue = 1
                disparait.toValue = 0
                let traits = CAAnimationGroup()
                traits.animations = [file, disparait]
                traits.duration = duree
                traits.timingFunction = CAMediaTimingFunction(name: .easeOut)
                trait.add(traits, forKey: "trait")
                effet.addSublayer(trait)
            }
        }
        parent.addSublayer(effet)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(duree))
            effet.removeFromSuperlayer()
        }
        return effet
    }

    private func retirer(_ calque: CALayer, apres duree: TimeInterval) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(duree))
            calque.removeFromSuperlayer()
        }
    }
}

// MARK: - Dessins de l'espèce

extension Apparence {
    /// Met les dessins de l'espèce à la place de la forme provisoire ; nil = retour au carré provisoire.
    func habiller(_ planche: Planche?) {
        let etaitHabillee = habit != nil
        habit?.dessin.removeFromSuperlayer()
        habit = planche.map { CalquesPlanche(planche: $0, taille: taille) }
        if let habit {
            corps.addSublayer(habit.dessin)
            habit.tenue = tenue
            habit.adulte = adulte
            habit.teindre(teinte.cgColor, animer: false)
            habit.fermerYeux(postureActuelle == .dort)
            habit.montrer(.face, versLaDroite: true)
        } else if etaitHabillee {
            tasser(postureActuelle)
        }
        let provisoire = habit == nil
        forme.isHidden = !provisoire
        yeux.forEach { $0.isHidden = !provisoire }
        if !provisoire { montrerBras(false) }
    }

    /// La pose à montrer (remplacée par une autre si elle n'est pas dessinée). Ne fait rien
    /// si la pose et le sens n'ont pas changé : l'image n'est remplacée qu'au besoin.
    func montrer(_ pose: Pose, versLaDroite: Bool) {
        // « Réduire les animations » : une seule image par pose (pas d'alternance des pas, de gigotement).
        let pose = animationsReduites ? pose.base : pose
        habit?.montrer(pose, versLaDroite: versLaDroite)
    }

    var aUnePlanche: Bool { habit != nil }

    /// Respawn (la gameuse) : son dessin vole en éclats de pixels qui s'envolent et s'éteignent.
    /// Tout est dans le calque rendu, placé aux pieds (`point`, dans `parent`).
    func desintegrer(dans parent: CALayer, a point: CGPoint) -> CALayer {
        let effet = Calque()
        effet.position = point
        let duree = Reglages.dureeDesintegration
        let reduit = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let pas = 3
        let cote = CGFloat(pas) * Reglages.pointsParPixelDessin
        for (i, pixel) in (habit?.pixelsVisibles(pas: pas) ?? []).enumerated() {
            let eclat = Calque()
            eclat.bounds = CGRect(x: 0, y: 0, width: cote, height: cote)
            eclat.backgroundColor = pixel.couleur
            eclat.position = pixel.point
            eclat.opacity = 0
            // Chaque éclat part un peu plus tard du bas vers le haut, vers l'extérieur et le haut.
            let retard = duree * 0.4 * Double(pixel.point.y / taille)
            let envol = CABasicAnimation(keyPath: "position")
            envol.toValue = CGPoint(x: pixel.point.x * 1.6 + CGFloat(i % 5 - 2) * 3,
                                    y: pixel.point.y + (reduit ? 0 : taille * 0.5 + CGFloat(i % 7) * 2))
            let eteint = CABasicAnimation(keyPath: "opacity")
            eteint.fromValue = 1
            eteint.toValue = 0
            let groupe = CAAnimationGroup()
            groupe.animations = [envol, eteint]
            groupe.beginTime = CACurrentMediaTime() + retard
            groupe.duration = duree * 0.6
            groupe.fillMode = .backwards
            groupe.timingFunction = CAMediaTimingFunction(name: .easeOut)
            eclat.add(groupe, forKey: "eclat")
            effet.addSublayer(eclat)
        }
        parent.addSublayer(effet)
        retirer(effet, apres: duree)
        return effet
    }

    /// Respawn : elle clignote quelques fois en réapparaissant (invincible, comme dans un jeu).
    func clignoterRespawn() {
        let clignote = CAKeyframeAnimation(keyPath: "opacity")
        let n = Reglages.clignotementsRespawn
        clignote.values = (0...(2 * n)).map { $0 % 2 == 0 ? 1 : 0.15 }
        clignote.calculationMode = .discrete
        clignote.duration = Reglages.dureeRespawn
        racine.add(clignote, forKey: "clignote")
    }

    /// Le phénix qui tombe : une plume se détache et descend en se balançant, puis s'efface.
    /// Dans le calque rendu, placé à l'endroit du départ (`point`, dans `parent`).
    static func plume(dans parent: CALayer, a point: CGPoint, image: CGImage, sens: CGFloat) -> CALayer {
        let effet = Calque()
        effet.position = point
        let plume = Calque()
        let echelle = Reglages.pointsParPixelDessin * Reglages.echellePlume
        plume.bounds = CGRect(x: 0, y: 0, width: CGFloat(image.width) * echelle, height: CGFloat(image.height) * echelle)
        plume.contents = image
        plume.magnificationFilter = .nearest
        plume.minificationFilter = .nearest
        plume.opacity = 0
        let duree = Reglages.dureePlume
        let chute = Reglages.chutePlume
        let balance = CAKeyframeAnimation(keyPath: "position")
        balance.values = [CGPoint.zero, CGPoint(x: 10 * sens, y: -chute * 0.3), CGPoint(x: -8 * sens, y: -chute * 0.65),
                          CGPoint(x: 6 * sens, y: -chute)]
        let tourne = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        tourne.values = [0, 0.5 * sens, -0.4 * sens, 0.3 * sens]
        let efface = CAKeyframeAnimation(keyPath: "opacity")
        efface.values = [1, 1, 0]
        efface.keyTimes = [0, 0.6, 1]
        let groupe = CAAnimationGroup()
        groupe.animations = [balance, tourne, efface]
        groupe.duration = duree
        groupe.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        plume.add(groupe, forKey: "plume")
        effet.addSublayer(plume)
        parent.addSublayer(effet)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(duree))
            effet.removeFromSuperlayer()
        }
        return effet
    }

    /// Un petit symbole de sa teinte monte et s'efface : du code quand elle tape, des notes quand elle danse,
    /// des braises quand on tient le phénix. Dans le calque rendu, placé au départ (`point`, dans `parent`).
    static func symboleMontant(dans parent: CALayer, a point: CGPoint, couleur: NSColor, textes: [String],
                               taille: CGFloat = 9) -> CALayer {
        let effet = Calque()
        effet.position = point
        let texte = CATextLayer()
        texte.string = textes.randomElement()
        texte.font = NSFont.monospacedSystemFont(ofSize: taille, weight: .bold)
        texte.fontSize = taille
        texte.alignmentMode = .center
        texte.foregroundColor = couleur.cgColor
        texte.shadowColor = couleur.cgColor
        texte.shadowOpacity = 0.9
        texte.shadowRadius = 3
        texte.shadowOffset = .zero
        texte.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        texte.bounds = CGRect(x: 0, y: 0, width: 28, height: taille + 4)
        texte.opacity = 0
        let duree = Reglages.dureeSymboleCode
        let monte = CABasicAnimation(keyPath: "position")
        monte.fromValue = CGPoint.zero
        monte.toValue = CGPoint(x: CGFloat.random(in: -6...6), y: 26)
        let efface = CAKeyframeAnimation(keyPath: "opacity")
        efface.values = [0, 1, 1, 0]
        efface.keyTimes = [0, 0.15, 0.6, 1]
        let groupe = CAAnimationGroup()
        groupe.animations = [monte, efface]
        groupe.duration = duree
        groupe.timingFunction = CAMediaTimingFunction(name: .easeOut)
        texte.add(groupe, forKey: "monte")
        effet.addSublayer(texte)
        parent.addSublayer(effet)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(duree))
            effet.removeFromSuperlayer()
        }
        return effet
    }
}
