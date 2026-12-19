import AppKit
import QuartzCore

/// Ce que la vue transmet quand elle capte la souris.
enum EvenementSouris {
    case appui(nombreDeClics: Int)
    case glisse
    case relache
    case clicDroit
}

/// La vue de la zone de jeu : des calques Core Animation (rendu fait par macOS, presque gratuit
/// pour le CPU) et une horloge synchronisée avec l'écran qui appelle `surImage` à chaque image.
/// Elle transmet aussi les clics quand la fenêtre les capte.
final class VueCreature: NSView {
    var surImage: ((TimeInterval) -> Void)?
    var surSouris: ((EvenementSouris) -> Void)?
    var surFichier: ((FichierDepose) -> Void)?
    var accepteDepot = false
    private var horloge: CADisplayLink?
    private var imagesParSeconde = 0
    private lazy var relais = RelaisHorloge { [weak self] lien in self?.surImage?(lien.timestamp) }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = .clear
        registerForDraggedTypes([.fileURL])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) n'est pas utilisé")
    }

    /// Démarre l'horloge (à appeler une fois la vue dans sa fenêtre).
    func demarrerHorloge(imagesParSeconde: Int) {
        guard horloge == nil else { return }
        let lien = displayLink(target: relais, selector: #selector(RelaisHorloge.tic(_:)))
        lien.add(to: .main, forMode: .common)
        horloge = lien
        changerImagesParSeconde(imagesParSeconde)
    }

    func changerImagesParSeconde(_ images: Int) {
        guard images != imagesParSeconde else { return }
        imagesParSeconde = images
        let f = Float(images)
        horloge?.preferredFrameRateRange = CAFrameRateRange(minimum: f / 2, maximum: f, preferred: f)
    }

    var enPause: Bool {
        get { horloge?.isPaused ?? true }
        set { horloge?.isPaused = newValue }
    }

    // Le premier clic agit directement, sans d'abord « activer » la fenêtre.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // Fichier glissé sur elle : on ne regarde que son type et sa taille.
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { accepteDepot ? .generic : [] }
    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation { accepteDepot ? .generic : [] }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard accepteDepot, let url = NSURL(from: sender.draggingPasteboard) as URL? else { return false }
        surFichier?(FichierDepose(url))
        return true
    }

    override func mouseDown(with event: NSEvent) { surSouris?(.appui(nombreDeClics: event.clickCount)) }
    override func mouseDragged(with event: NSEvent) { surSouris?(.glisse) }
    override func mouseUp(with event: NSEvent) { surSouris?(.relache) }
    override func rightMouseDown(with event: NSEvent) { surSouris?(.clicDroit) }
}

/// `CADisplayLink` a besoin d'une cible Objective-C : ce petit objet relaie vers une fermeture.
private final class RelaisHorloge: NSObject {
    private let action: (CADisplayLink) -> Void

    init(action: @escaping (CADisplayLink) -> Void) {
        self.action = action
    }

    @objc func tic(_ lien: CADisplayLink) {
        action(lien)
    }
}
