import AppKit

/// Gère la fenêtre de la créature et les calques de debug qui dessinent les plateformes.
/// La fenêtre est une « zone de jeu » autour d'elle : elle reste fixe pendant que la créature
/// bouge dedans, et ne se recentre que quand la créature approche du bord.
/// (Déplacer une fenêtre à chaque image coûtait environ 5 % de CPU.)
@MainActor
final class GestionnaireFenetres {
    let fenetre: FenetreScene
    let vue: VueCreature
    /// Appelé quand les écrans changent (branchement, résolution).
    var surChangementEcrans: (() -> Void)?
    /// Appelé quand la fenêtre capte un clic sur la créature.
    var surSouris: ((EvenementSouris) -> Void)? {
        didSet { vue.surSouris = surSouris }
    }
    /// Appelé quand on lâche un fichier sur la créature.
    var surFichier: ((FichierDepose) -> Void)? {
        didSet { vue.surFichier = surFichier }
    }
    /// Appelé à chaque image (horloge synchronisée avec l'écran).
    var surImage: ((TimeInterval) -> Void)? {
        didSet { vue.surImage = surImage }
    }
    /// Le calque où dessiner la créature.
    var calque: CALayer { vue.layer! }
    private var calques: [NSWindow] = []
    private var observateur: NSObjectProtocol?

    init() {
        let taille = CGSize(width: Reglages.tailleCreature * Reglages.facteurLargeurZone,
                            height: Reglages.tailleCreature * Reglages.facteurHauteurZone)
        fenetre = FenetreScene(taille: taille)
        vue = VueCreature(frame: CGRect(origin: .zero, size: taille))
        fenetre.contentView = vue
    }

    func demarrer() {
        fenetre.orderFrontRegardless()
        vue.demarrerHorloge(imagesParSeconde: Reglages.imagesParSeconde)
        observateur = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.surChangementEcrans?() }
        }
    }

    /// Renvoie où dessiner la créature dans la vue pour que ses pieds soient à ce point
    /// (coordonnées globales). Recentre la zone de jeu si elle approche du bord.
    func placer(pieds point: CGPoint) -> CGPoint {
        let taille = fenetre.frame.size
        let marge = Reglages.tailleCreature * Reglages.margeZone
        var local = CGPoint(x: point.x - fenetre.frame.minX, y: point.y - fenetre.frame.minY)
        let horsZone = local.x < marge || local.x > taille.width - marge
            || local.y < Reglages.margeBasFenetre || local.y > taille.height - marge * 1.5
        if horsZone {
            let origine = CarteMonde.origineZone(pieds: point, taille: taille, ecrans: NSScreen.screens.map(\.frame))
            if origine != fenetre.frame.origin { fenetre.setFrameOrigin(origine) }
            local = CGPoint(x: point.x - origine.x, y: point.y - origine.y)
        }
        return local
    }

    /// Un point global en coordonnées de la vue ; nil s'il est hors de la zone de jeu actuelle.
    func localement(_ global: CGPoint) -> CGPoint? {
        let local = CGPoint(x: global.x - fenetre.frame.minX, y: global.y - fenetre.frame.minY)
        return CGRect(origin: .zero, size: fenetre.frame.size).contains(local) ? local : nil
    }

    /// Capte les clics seulement quand la souris est sur la créature ; sinon tout passe à travers.
    func capter(_ actif: Bool) {
        if fenetre.ignoresMouseEvents == actif { fenetre.ignoresMouseEvents = !actif }
    }

    /// Un fichier est juste au-dessus d'elle : la fenêtre l'accepte (sinon il passe à travers).
    func accepterDepot(_ actif: Bool) {
        vue.accepteDepot = actif
        capter(actif)
    }

    /// Pause complète : plus aucune image calculée (0 % de CPU).
    func mettreEnPause(_ pause: Bool) {
        vue.enPause = pause
    }

    func changerImagesParSeconde(_ images: Int) {
        vue.changerImagesParSeconde(images)
    }

    // MARK: - Debug : plateformes dessinées en vert

    func dessinerPlateformes(_ carte: CarteMonde?) {
        calques.forEach { $0.orderOut(nil) }
        calques = []
        guard let carte else { return }
        for ecran in carte.ecrans {
            let morceaux = carte.plateformes.filter { ecran.cadre.contains(CGPoint(x: $0.xMin + 1, y: $0.y)) }
            let calque = NSWindow(contentRect: ecran.cadre, styleMask: .borderless, backing: .buffered, defer: false)
            calque.isOpaque = false
            calque.backgroundColor = .clear
            calque.ignoresMouseEvents = true
            calque.level = .floating
            calque.isReleasedWhenClosed = false
            calque.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            calque.contentView = VuePlateformes(plateformes: morceaux, origine: ecran.cadre.origin)
            calque.orderFrontRegardless()
            calques.append(calque)
        }
    }
}

/// Dessin fixe des plateformes (vert) et des zones interdites (rouge). Debug seulement.
private final class VuePlateformes: NSView {
    private let plateformes: [Plateforme]
    private let origine: CGPoint

    init(plateformes: [Plateforme], origine: CGPoint) {
        self.plateformes = plateformes
        self.origine = origine
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) n'est pas utilisé")
    }

    override func draw(_ dirtyRect: NSRect) {
        for p in plateformes {
            trait(de: p.xMin, a: p.xMax, y: p.y, couleur: .systemGreen)
            if let fin = p.finZoneInterdite { trait(de: p.xMin, a: min(fin, p.xMax), y: p.y, couleur: .systemRed) }
        }
    }

    private func trait(de xMin: CGFloat, a xMax: CGFloat, y: CGFloat, couleur: NSColor) {
        couleur.setStroke()
        let chemin = NSBezierPath()
        chemin.lineWidth = 3
        chemin.move(to: CGPoint(x: xMin - origine.x, y: y - origine.y))
        chemin.line(to: CGPoint(x: xMax - origine.x, y: y - origine.y))
        chemin.stroke()
    }
}
