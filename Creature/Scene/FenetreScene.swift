import AppKit

/// Fenêtre transparente qui couvre tout un écran, au-dessus de tout,
/// et laisse passer tous les clics (règle d'or n° 1 : elle ne gêne jamais).
final class FenetreScene: NSWindow {
    init(ecran: NSScreen) {
        super.init(
            contentRect: ecran.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        // Au niveau de la barre de menu : la créature pourra s'y promener.
        level = .statusBar
        // Sur tous les Bureaux, immobile pendant Mission Control, absente de Cmd+`.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        setFrame(ecran.frame, display: false)
    }

    // Ne vole jamais le focus clavier ni la fenêtre active.
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
