import AppKit
import SwiftUI

/// Une fenêtre qui prend le clavier sans activer l'app : on ferme ou on envoie, et l'app d'avant reprend la main.
class FenetreClavier: NSPanel {
    var surEchap: () -> Void = {}

    init(cadre: CGRect) {
        super.init(contentRect: cadre, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { surEchap() }
}

/// Une carte ouverte en grand au milieu de l'écran, le reste assombri : un mot d'ami ou la carte postale d'un voyage.
/// Échap ou un clic à côté la ferme.
@MainActor
final class FenetreCarte {
    private var fenetre: FenetreClavier?
    private var surFermeture: () -> Void = {}

    var estOuverte: Bool { fenetre != nil }

    /// `suite` : les mots qui attendent derrière celui-ci.
    func montrer(_ message: Message, garde: Bool, peutRepondre: Bool, suite: Int, surAction: @escaping (ActionCarte) -> Void,
                 surFermeture: @escaping () -> Void) {
        ouvrir(surFermeture: surFermeture) { fermer in
            VueMot(message: message, dejaGarde: garde, peutRepondre: peutRepondre, suite: suite, action: surAction, fermer: fermer)
        }
    }

    func montrer(_ voyage: Voyage, creature: [CGImage], surFermeture: @escaping () -> Void) {
        ouvrir(surFermeture: surFermeture) { fermer in VueVoyage(voyage: voyage, creatures: creature, fermer: fermer) }
    }

    func fermer() { fondre()() }

    /// Efface la carte ouverte et rend ce qu'il fallait faire à sa fermeture.
    private func fondre() -> () -> Void {
        guard let fenetre else { return {} }
        self.fenetre = nil
        NSAnimationContext.runAnimationGroup { contexte in
            contexte.duration = 0.15
            fenetre.animator().alphaValue = 0
        } completionHandler: {
            MainActor.assumeIsolated { fenetre.orderOut(nil) }
        }
        let fin = surFermeture
        surFermeture = {}
        return fin
    }

    private func ouvrir<V: View>(surFermeture: @escaping () -> Void, @ViewBuilder _ vue: (@escaping () -> Void) -> V) {
        // La suite d'une carte attend que la nouvelle soit là : sinon une visite commencerait entre les deux.
        let fin = fondre()
        defer { fin() }
        self.surFermeture = surFermeture
        let souris = NSEvent.mouseLocation
        guard let ecran = NSScreen.screens.first(where: { $0.frame.contains(souris) }) ?? NSScreen.main else { return }
        let fenetre = FenetreClavier(cadre: ecran.frame)
        fenetre.surEchap = { [weak self] in self?.fermer() }
        let fermer: () -> Void = { [weak self] in self?.fermer() }
        let carte = vue(fermer)
        let contenu = VueClicDirect(rootView: FondCarte(fermer: fermer) { carte })
        contenu.sizingOptions = []
        fenetre.contentView = contenu
        fenetre.setFrame(ecran.frame, display: false)
        self.fenetre = fenetre
        fenetre.makeKeyAndOrderFront(nil)
    }
}

/// Le reste de l'écran s'assombrit ; un clic dessus ferme la carte.
private struct FondCarte<Contenu: View>: View {
    let fermer: () -> Void
    @ViewBuilder let contenu: () -> Contenu
    @State private var la = false

    var body: some View {
        ZStack {
            Color.black.opacity(la ? ReglagesVisites.opaciteFondCarte : 0)
                .contentShape(Rectangle())
                .onTapGesture(perform: fermer)
                .accessibilityLabel("Fermer")
                .accessibilityAddTraits(.isButton)
            contenu()
        }
        .ignoresSafeArea()
        .onAppear { withAnimation(.easeOut(duration: 0.25)) { la = true } }
    }
}

// MARK: - Un mot d'ami

enum ActionCarte {
    case repondre, garder, signaler, bloquer, suivant
    case reagir(ReactionRapide)
}

extension ReactionRapide {
    var emoji: String {
        switch self {
        case .coeur: "❤️"
        case .rire: "😂"
        case .wow: "😮"
        case .triste: "😢"
        case .pouce: "👍"
        }
    }

    var nom: String {
        switch self {
        case .coeur: "J'adore"
        case .rire: "Ça me fait rire"
        case .wow: "Waouh"
        case .triste: "Triste"
        case .pouce: "Super"
        }
    }
}

struct VueMot: View {
    let message: Message
    let dejaGarde: Bool
    let peutRepondre: Bool
    var suite = 0
    let action: (ActionCarte) -> Void
    let fermer: () -> Void
    /// Pour les captures : la carte est déjà ouverte.
    var ouverte = false

    @State private var deplie = false
    @State private var barre = false
    @State private var garde = false
    @State private var reaction: ReactionRapide?
    @State private var note: String?

    private var accent: Color { StyleNuit.couleur(message.expediteur.creature.couleur.teinte) }

    var body: some View {
        VStack(spacing: 18) {
            OuvertureCarte(papier: message.papier, deplie: deplie || ouverte) {
                FeuillePapier(papier: message.papier, emoji: message.emoji, signature: signature) {
                    Text(message.texte).minimumScaleFactor(0.6).textSelection(.enabled)
                }
            }
            .compositingGroup()
            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
            actions
                .opacity(barre || ouverte ? 1 : 0)
                .offset(y: barre || ouverte ? 0 : 14)
        }
        .onAppear {
            garde = dejaGarde
            Son.pop.jouer()
            deplie = true
            withAnimation(.easeOut(duration: 0.25).delay(OuvertureCarte<EmptyView>.duree)) { barre = true }
        }
    }

    private var signature: String {
        let jour = message.envoyeLe.formatted(.relative(presentation: .named, unitsStyle: .wide).locale(Locale(identifier: "fr_FR")))
        return "\(message.expediteur.pseudo), \(jour)"
    }

    private var actions: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                if peutRepondre {
                    Button("Répondre") { action(.repondre) }
                        .buttonStyle(BoutonNuit(ton: .accent(accent)))
                        .keyboardShortcut(.defaultAction)
                    reactions
                }
                Button {
                    garde = true
                    note = "Gardé dans les souvenirs de sa fiche"
                    action(.garder)
                } label: {
                    Label(garde ? "Gardé" : "Garder", systemImage: garde ? "bookmark.fill" : "bookmark")
                }
                .buttonStyle(BoutonNuit())
                .disabled(garde)
                if peutRepondre {
                    Menu {
                        Button("Signaler ce mot") {
                            note = "Merci, c'est signalé. Tu peux aussi bloquer \(message.expediteur.pseudo)."
                            action(.signaler)
                        }
                        Button("Bloquer \(message.expediteur.pseudo)", role: .destructive) { action(.bloquer) }
                    } label: {
                        Image(systemName: "ellipsis").font(.system(size: 13, weight: .bold)).frame(width: 18, height: 16)
                    }
                    .menuStyle(.button)
                    .menuIndicator(.hidden)
                    .buttonStyle(BoutonNuit())
                    .fixedSize()
                    .accessibilityLabel("Plus")
                }
                Button("Fermer", action: fermer).buttonStyle(BoutonNuit())
                if suite > 0 {
                    Button { action(.suivant) } label: {
                        Label(suite == 1 ? "Encore un mot" : "Encore \(suite) mots", systemImage: "envelope.fill")
                    }
                    .buttonStyle(BoutonNuit())
                    .keyboardShortcut(.rightArrow, modifiers: [])
                }
            }
            .padding(8)
            .background(StyleNuit.fond.opacity(0.94), in: Capsule())
            .overlay(Capsule().strokeBorder(StyleNuit.filet, lineWidth: 1))
            Text(note ?? " ").font(StyleNuit.police(12, .medium)).foregroundStyle(.white.opacity(0.85))
        }
        .environment(\.colorScheme, .dark)
    }

    private var reactions: some View {
        HStack(spacing: 2) {
            ForEach(ReactionRapide.allCases, id: \.self) { choix in
                Button {
                    guard reaction == nil else { return }
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) { reaction = choix }
                    note = "\(message.expediteur.pseudo) va le voir"
                    action(.reagir(choix))
                } label: {
                    Text(choix.emoji)
                        .font(.system(size: 17))
                        .scaleEffect(reaction == choix ? 1.45 : 1)
                        .opacity(reaction == nil || reaction == choix ? 1 : 0.3)
                        .frame(width: 30, height: 26)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(choix.nom)
                .accessibilityLabel(choix.nom)
            }
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - Les cinq façons de s'ouvrir

/// L'enveloppe s'ouvre, le post-it se décolle, la carte postale se retourne, l'avion atterrit et se déplie,
/// la bouteille arrive et son parchemin se déroule.
private struct OuvertureCarte<Feuille: View>: View {
    let papier: Papier
    let deplie: Bool
    @ViewBuilder let feuille: () -> Feuille

    static var duree: Double { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0.2 : 0.95 }

    var body: some View {
        Group {
            if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                feuille().opacity(deplie ? 1 : 0).animation(.easeOut(duration: 0.2), value: deplie)
            } else {
                animee
            }
        }
        .frame(width: ReglagesVisites.tailleCarte.width, height: ReglagesVisites.tailleCarte.height)
    }

    @ViewBuilder private var animee: some View {
        switch papier {
        case .lettre:
            ZStack {
                feuille()
                    .scaleEffect(x: deplie ? 1 : 0.55, y: deplie ? 1 : 0.3)
                    .offset(y: deplie ? 0 : 60)
                    .opacity(deplie ? 1 : 0)
                    .animation(.spring(response: 0.5, dampingFraction: 0.75).delay(0.35), value: deplie)
                emballage(.lettre, 18)
                    .offset(y: deplie ? 420 : 0)
                    .opacity(deplie ? 0 : 1)
                    .animation(.easeIn(duration: 0.4).delay(0.3), value: deplie)
            }
        case .postIt:
            feuille()
                .rotation3DEffect(.degrees(deplie ? 0 : -110), axis: (x: 1, y: 0, z: 0), anchor: .top, perspective: 0.5)
                .opacity(deplie ? 1 : 0)
                .animation(.spring(response: 0.6, dampingFraction: 0.5), value: deplie)
        case .cartePostale:
            ZStack {
                Image(decorative: PaysageVoyage.image(.plage) ?? PetitObjet.cartePostale.image!, scale: 1)
                    .interpolation(.none).resizable()
                    .padding(8).background(.white, in: RoundedRectangle(cornerRadius: 6))
                    .modifier(Retournement(angle: deplie ? 180 : 0, montreLeDos: false))
                feuille()
                    .modifier(Retournement(angle: deplie ? 180 : 0, montreLeDos: true))
            }
            .animation(.easeInOut(duration: 0.7).delay(0.25), value: deplie)
        case .avion:
            ZStack {
                feuille()
                    .scaleEffect(x: deplie ? 1 : 0.5, y: deplie ? 1 : 0.06)
                    .rotationEffect(.degrees(deplie ? 0 : -14))
                    .opacity(deplie ? 1 : 0)
                    .animation(.spring(response: 0.42, dampingFraction: 0.65).delay(0.5), value: deplie)
                emballage(.avion, 13)
                    .rotationEffect(.degrees(deplie ? 4 : -22))
                    .offset(x: deplie ? 0 : -900, y: deplie ? 0 : 260)
                    .animation(.easeOut(duration: 0.5), value: deplie)
                    .opacity(deplie ? 0 : 1)
                    .animation(.linear(duration: 0.1).delay(0.5), value: deplie)
            }
        case .bouteille:
            ZStack {
                feuille()
                    .mask(Rectangle().scaleEffect(y: deplie ? 1 : 0.04))
                    .opacity(deplie ? 1 : 0)
                    .animation(.easeInOut(duration: 0.45).delay(0.5), value: deplie)
                emballage(.bouteille, 16)
                    .rotationEffect(.degrees(deplie ? 78 : 8))
                    .offset(y: deplie ? 0 : 520)
                    .animation(.spring(response: 0.5, dampingFraction: 0.6), value: deplie)
                    .opacity(deplie ? 0 : 1)
                    .animation(.linear(duration: 0.12).delay(0.48), value: deplie)
            }
        }
    }

    private func emballage(_ objet: PetitObjet, _ echelle: CGFloat) -> some View {
        Pixels(objet.image, echelle: echelle).accessibilityHidden(true)
    }
}

/// Les deux faces d'une carte qu'on retourne : chacune n'est visible que de son côté.
private struct Retournement: ViewModifier, Animatable {
    var angle: Double
    let montreLeDos: Bool
    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(montreLeDos ? angle - 180 : angle), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            .opacity((angle > 90) == montreLeDos ? 1 : 0)
    }
}

// MARK: - La carte postale d'un voyage

struct VueVoyage: View {
    let voyage: Voyage
    let creatures: [CGImage]
    let fermer: () -> Void
    var ouverte = false
    @State private var la = false

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 0) {
                if let image = PaysageVoyage.image(voyage.destination, devant: creatures) {
                    Image(decorative: image, scale: 1).interpolation(.none).resizable()
                        .frame(width: CGFloat(PaysageVoyage.largeur) * 3, height: CGFloat(PaysageVoyage.hauteur) * 3)
                        .accessibilityLabel("Ton compagnon devant \(voyage.destination.nom)")
                }
                VStack(spacing: 3) {
                    Text("Bons baisers \(voyage.destination.depuis) !")
                        .font(.custom("BradleyHandITCTT-Bold", size: 23))
                    if let croise = voyage.amiCroise {
                        Text("J'y ai croisé \(croise.nom).").font(.custom("BradleyHandITCTT-Bold", size: 17)).opacity(0.75)
                    }
                }
                .foregroundStyle(StylePapier.encre(.cartePostale))
                .padding(.vertical, 12)
            }
            .padding([.horizontal, .top], 12)
            .background(Color(red: 0.985, green: 0.975, blue: 0.95), in: RoundedRectangle(cornerRadius: 5))
            .compositingGroup()
            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
            .rotationEffect(.degrees(la || ouverte || Mouvement.reduit ? -2 : 9))
            .scaleEffect(la || ouverte || Mouvement.reduit ? 1 : 0.3)
            .offset(y: la || ouverte || Mouvement.reduit ? 0 : 320)
            .opacity(la || ouverte ? 1 : 0)
            Button("Fermer", action: fermer)
                .buttonStyle(BoutonNuit())
                .keyboardShortcut(.defaultAction)
                .environment(\.colorScheme, .dark)
        }
        .onAppear {
            Son.pop.jouer()
            withAnimation(Mouvement.doux(.spring(response: 0.5, dampingFraction: 0.7))) { la = true }
        }
    }
}
