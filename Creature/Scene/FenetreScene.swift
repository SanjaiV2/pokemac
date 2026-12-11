import AppKit

/// Fenêtre transparente autour de la créature (sa « zone de jeu »), au-dessus de tout.
/// Elle laisse passer tous les clics, sauf quand la souris est sur la créature
/// (règle d'or n° 1 : elle ne gêne jamais).
/// C'est un panneau « non activant » : même quand il capte un clic, il ne vole pas le focus.
final class FenetreScene: NSPanel {
    init(taille: CGSize) {
        super.init(
            contentRect: CGRect(origin: .zero, size: taille),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        isFloatingPanel = true
        becomesKeyOnlyIfNeeded = true
        ignoresMouseEvents = true
        // Au niveau de la barre de menu : la créature peut s'y promener.
        level = .statusBar
        // Sur tous les Bureaux, immobile pendant Mission Control, absente de Cmd+`.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    }

    // Ne vole jamais le focus clavier ni la fenêtre active.
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    // Laisse la fenêtre aller sur la barre de menu et l'encoche (macOS l'en empêche par défaut).
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}
