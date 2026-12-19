import AppKit
import SwiftUI

/// Les petites choses posées en bas de l'écran, juste au-dessus du Dock : le courrier qui attend, la carte
/// postale d'un voyage, le journal du dimanche, et sa plante quand elle l'a gagnée.
@MainActor
final class CourrierDock {
    var surMots: () -> Void = {}
    var surVoyage: () -> Void = {}
    var surJournal: () -> Void = {}

    private(set) var pile = PileDeCourrier()
    /// Taille de sa plante (1 à 3) ; nil = pas de plante.
    private var plante: Int?
    private var cache = false
    private var fenetre: FenetreScene?

    func changer(_ modifier: (inout PileDeCourrier) -> Void) {
        var nouvelle = pile
        modifier(&nouvelle)
        guard nouvelle != pile else { return }
        pile = nouvelle
        montrer()
    }

    func planter(_ taille: Int?) {
        guard taille != plante else { return }
        plante = taille
        montrer()
    }

    /// Plein écran, réunion, veille : rien ne reste à l'écran.
    func cacher(_ actif: Bool) {
        guard actif != cache else { return }
        cache = actif
        montrer()
    }

    /// Le Dock a bougé ou l'écran a changé.
    func replacer() {
        guard let fenetre, let ecran = NSScreen.screens.first else { return }
        let taille = fenetre.frame.size
        fenetre.setFrameOrigin(CGPoint(x: ecran.visibleFrame.maxX - taille.width - 24, y: ecran.visibleFrame.minY))
    }

    private func montrer() {
        fenetre?.orderOut(nil)
        fenetre = nil
        guard !cache, !pile.estVide || plante != nil else { return }
        let vue = VueClicDirect(rootView: VueCourrier(pile: pile, plante: plante, surMots: surMots,
                                                      surVoyage: surVoyage, surJournal: surJournal))
        let taille = vue.fittingSize
        vue.frame = CGRect(origin: .zero, size: taille)
        let panneau = FenetreScene(taille: taille)
        panneau.contentView = vue
        panneau.ignoresMouseEvents = pile.estVide   // la plante seule laisse passer les clics
        fenetre = panneau
        replacer()
        panneau.orderFrontRegardless()
    }
}

private struct VueCourrier: View {
    let pile: PileDeCourrier
    let plante: Int?
    let surMots: () -> Void
    let surVoyage: () -> Void
    let surJournal: () -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            if !pile.mots.isEmpty {
                Pose(aide: PileDeCourrier.titre(pile.mots), action: surMots) { enveloppes }
            }
            if pile.voyage != nil {
                Pose(aide: "Une carte postale de ton compagnon", action: surVoyage) { Pixels(PetitObjet.cartePostale.image) }
            }
            if pile.journal {
                Pose(aide: "Ton petit journal de la semaine", action: surJournal) { Pixels(PetitObjet.journal.image) }
            }
            if let plante {
                Pixels(TenueDessinee.vignette(.plante, taille: plante), echelle: 1).accessibilityLabel("Sa plante")
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 24)
    }

    private var enveloppes: some View {
        ZStack(alignment: .bottom) {
            ForEach(Array(pile.mots.prefix(4).enumerated()), id: \.element.id) { rang, mot in
                Pixels(PetitObjet(mot.papier).image)
                    .rotationEffect(.degrees(rang == 0 ? 0 : rang % 2 == 0 ? 5 : -6))
                    .offset(x: rang % 2 == 0 ? 0 : 2, y: -CGFloat(rang) * 5)
            }
        }
        .overlay(alignment: .topTrailing) {
            if pile.mots.count > 1 {
                Text("\(pile.mots.count)")
                    .font(StyleNuit.police(10, .heavy).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(Color(red: 0.85, green: 0.21, blue: 0.29), in: Capsule())
                    .offset(x: 8, y: -CGFloat(min(pile.mots.count, 4) - 1) * 5 - 8)
            }
        }
    }

    /// Posé là, il se soulève un peu sous la souris.
    private struct Pose<Contenu: View>: View {
        let aide: String
        let action: () -> Void
        @ViewBuilder let contenu: () -> Contenu
        @State private var survol = false
        @State private var la = false

        var body: some View {
            Button(action: action) {
                contenu()
                    .offset(y: survol ? -5 : 0)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { dedans in withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) { survol = dedans } }
            .offset(y: la ? 0 : -18)
            .onAppear { withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { la = true } }
            .help(aide)
            .accessibilityLabel(aide)
        }
    }
}

/// Un petit dessin en pixels nets.
struct Pixels: View {
    let image: CGImage?
    var echelle = ReglagesVisites.echelleCourrier

    init(_ image: CGImage?, echelle: CGFloat = ReglagesVisites.echelleCourrier) {
        self.image = image
        self.echelle = echelle
    }

    var body: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .frame(width: CGFloat(image.width) * echelle, height: CGFloat(image.height) * echelle)
        }
    }
}
