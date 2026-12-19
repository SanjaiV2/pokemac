import AppKit
import SwiftUI

/// Ce que la créature dit avec des mots : « Sanjai est là », « Tu as 3 mots »… avec, parfois, un ou deux boutons.
struct Phrase {
    struct Bouton {
        let titre: String
        let action: () -> Void
    }

    var texte: String
    var petitObjet: PetitObjet?
    var boutons: [Bouton] = []
    var duree: TimeInterval = ReglagesVisites.dureePhrase
}

/// Une bulle de texte au-dessus de la créature. Une phrase à la fois : les suivantes attendent leur tour.
@MainActor
final class BullePhrase {
    private var fenetre: NSPanel?
    private var enAttente: [Phrase] = []
    private var fin: Task<Void, Never>?
    /// La dernière place demandée (le haut de la tête de la créature).
    private var tete = CGPoint.zero

    var estVisible: Bool { fenetre != nil }

    func dire(_ phrase: Phrase) {
        enAttente.append(phrase)
        if fenetre == nil { suivante() }
    }

    /// Elle se tait tout de suite, et oublie ce qu'elle allait dire.
    func taire() {
        enAttente = []
        fermer()
    }

    /// À chaque image : la bulle suit la créature.
    func suivre(tete point: CGPoint) {
        guard point != tete else { return }
        tete = point
        placer()
    }

    private func suivante() {
        fermer()
        guard !enAttente.isEmpty else { return }
        let phrase = enAttente.removeFirst()
        let vue = VueClicDirect(rootView: VuePhrase(phrase: phrase) { [weak self] action in
            self?.suivante()
            action()
        })
        let taille = vue.fittingSize
        let panneau = FenetreScene(taille: taille)
        vue.frame = CGRect(origin: .zero, size: taille)
        panneau.contentView = vue
        panneau.ignoresMouseEvents = phrase.boutons.isEmpty
        fenetre = panneau
        placer()
        panneau.orderFrontRegardless()
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: phrase.texte, .priority: NSAccessibilityPriorityLevel.medium.rawValue,
        ])
        fin = Task { [weak self] in
            try? await Task.sleep(for: .seconds(phrase.duree))
            guard !Task.isCancelled else { return }
            self?.suivante()
        }
    }

    private func fermer() {
        fin?.cancel()
        fin = nil
        fenetre?.orderOut(nil)
        fenetre = nil
    }

    private func placer() {
        guard let fenetre else { return }
        let taille = fenetre.frame.size
        var origine = CGPoint(x: tete.x - taille.width / 2, y: tete.y)
        if let zone = (NSScreen.screens.first { $0.frame.contains(tete) } ?? NSScreen.main)?.frame {
            origine.x = min(max(origine.x, zone.minX + 4), zone.maxX - taille.width - 4)
            origine.y = min(origine.y, zone.maxY - taille.height - 4)
        }
        fenetre.setFrameOrigin(origine)
    }
}

/// Une vue SwiftUI dont les boutons marchent dès le premier clic, sans activer l'app.
final class VueClicDirect<Contenu: View>: NSHostingView<Contenu> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

private struct VuePhrase: View {
    let phrase: Phrase
    let choisir: (@escaping () -> Void) -> Void
    @State private var la = false

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                if let image = phrase.petitObjet?.image {
                    Image(decorative: image, scale: 1).interpolation(.none)
                }
                Text(phrase.texte)
                    .font(StyleNuit.police(13, .bold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !phrase.boutons.isEmpty {
                HStack(spacing: 6) {
                    ForEach(Array(phrase.boutons.enumerated()), id: \.offset) { rang, bouton in
                        Button(bouton.titre) { choisir(bouton.action) }
                            .buttonStyle(BoutonNuit(ton: rang == 0 ? .accent(StyleNuit.accent) : .normal))
                    }
                }
            }
        }
        .foregroundStyle(StyleNuit.texte)
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .frame(maxWidth: 300)
        .background(StyleNuit.panneau.opacity(0.97), in: BulleForme())
        .overlay(BulleForme().stroke(Color.white.opacity(0.14), lineWidth: 1))
        .padding(.bottom, BulleForme.pointe)
        .scaleEffect(la ? 1 : 0.4, anchor: .bottom)
        .opacity(la ? 1 : 0)
        .onAppear { withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) { la = true } }
        .padding(6)
        .environment(\.colorScheme, .dark)
    }
}

/// Un rectangle arrondi avec une petite pointe en dessous, vers la créature.
nonisolated private struct BulleForme: Shape {
    static let pointe: CGFloat = 7

    func path(in rect: CGRect) -> Path {
        var chemin = Path(roundedRect: rect, cornerRadius: 14)
        chemin.move(to: CGPoint(x: rect.midX - 7, y: rect.maxY))
        chemin.addLine(to: CGPoint(x: rect.midX, y: rect.maxY + Self.pointe))
        chemin.addLine(to: CGPoint(x: rect.midX + 7, y: rect.maxY))
        return chemin
    }
}
