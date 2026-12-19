import AppKit
import SwiftUI

/// « Écrire un mot » : un panneau à côté de la créature. On écrit directement sur le papier choisi.
@MainActor
final class FenetreEcriture {
    private var fenetre: FenetreClavier?
    private let modele = ModeleEcriture()

    var estOuverte: Bool { fenetre != nil }

    func suivre(amis: [Ami]) { modele.changer(amis: amis) }

    func garder(_ brouillon: Brouillon) { modele.garder(brouillon) }

    /// `pres` : le cadre de la créature ; `brouillon` : un mot qui n'est pas parti, à reprendre.
    func ouvrir(amis: [Ami], a destinataire: UUID?, pres creature: CGRect, brouillon: Brouillon? = nil,
                envoyer: @escaping (Brouillon, Ami) -> Void) {
        fermer()
        modele.preparer(amis: amis, destinataire: destinataire, brouillon: brouillon)
        let vue = VueClicDirect(rootView: VueEcriture(modele: modele, annuler: { [weak self] in self?.fermer() }, envoyer: { [weak self] in
            guard let self, let pret = self.modele.brouillonPret else { return }
            self.fermer()
            envoyer(pret.brouillon, pret.ami)
        }))
        let taille = VueEcriture.taille
        let fenetre = FenetreClavier(cadre: CGRect(origin: Self.origine(taille: taille, pres: creature), size: taille))
        vue.sizingOptions = []
        fenetre.contentView = vue
        fenetre.hasShadow = true
        fenetre.isMovableByWindowBackground = true
        fenetre.surEchap = { [weak self] in self?.fermer() }
        self.fenetre = fenetre
        fenetre.makeKeyAndOrderFront(nil)
        Son.tink.jouer()
    }

    func fermer() {
        fenetre?.orderOut(nil)
        fenetre = nil
    }

    /// À droite de la créature, sinon à gauche, toujours entier dans l'écran.
    static func origine(taille: CGSize, pres creature: CGRect) -> CGPoint {
        let centre = CGPoint(x: creature.midX, y: creature.midY)
        guard let zone = (NSScreen.screens.first { $0.frame.contains(centre) } ?? NSScreen.main)?.visibleFrame else { return creature.origin }
        let droite = creature.maxX + 16
        let x = droite + taille.width <= zone.maxX ? droite : creature.minX - 16 - taille.width
        return CGPoint(x: min(max(x, zone.minX + 8), zone.maxX - taille.width - 8),
                       y: min(max(creature.minY, zone.minY + 8), zone.maxY - taille.height - 8))
    }
}

@Observable
final class ModeleEcriture {
    private(set) var amis: [Ami] = []
    var destinataire: UUID?
    var texte = "" {
        didSet { if texte.count > ReglagesPartages.longueurMaxMot { texte = String(texte.prefix(ReglagesPartages.longueurMaxMot)) } }
    }
    var papier = Papier.lettre
    var emoji: String?
    private var id = UUID()

    static let emojis = ["❤️", "😂", "🥳", "😴", "☕️", "🍕", "🎮", "📚", "🌙", "✨"]

    func preparer(amis: [Ami], destinataire: UUID?, brouillon: Brouillon?) {
        self.amis = amis
        if let brouillon {
            (id, texte, papier, emoji) = (brouillon.id, brouillon.texte, brouillon.papier, brouillon.emoji)
        } else if texte.isEmpty {
            (id, emoji) = (UUID(), nil)
        }
        let voulu = brouillon?.destinataire ?? destinataire ?? self.destinataire
        self.destinataire = amis.contains { $0.id == voulu } ? voulu : (amis.first(where: \.estLa) ?? amis.first)?.id
    }

    /// Un mot qui n'a pas pu partir : il attend ici.
    func garder(_ b: Brouillon) {
        guard texte.isEmpty else { return }
        (id, texte, papier, emoji, destinataire) = (b.id, b.texte, b.papier, b.emoji, b.destinataire)
    }

    func changer(amis nouveaux: [Ami]) {
        amis = nouveaux
        if !nouveaux.contains(where: { $0.id == destinataire }) { destinataire = nouveaux.first?.id }
    }

    var ami: Ami? { amis.first { $0.id == destinataire } }

    /// Un mot prêt à partir : un ami, et un texte ou un autocollant. Le panneau est vide pour le suivant.
    var peutEnvoyer: Bool { ami != nil && (!texteNet.isEmpty || emoji != nil) }
    private var texteNet: String { texte.trimmingCharacters(in: .whitespacesAndNewlines) }

    var brouillonPret: (brouillon: Brouillon, ami: Ami)? {
        guard peutEnvoyer, let ami else { return nil }
        let brouillon = Brouillon(id: id, destinataire: ami.id, texte: texteNet, papier: papier, emoji: emoji)
        (id, texte, emoji) = (UUID(), "", nil)
        return (brouillon, ami)
    }
}

struct VueEcriture: View {
    @Bindable var modele: ModeleEcriture
    let annuler: () -> Void
    let envoyer: () -> Void
    @FocusState private var ecrit: Bool

    static let taille = CGSize(width: 452, height: 500)
    private static let reduction: CGFloat = 0.85

    private var accent: Color { modele.ami.map { StyleNuit.couleur($0.creature.couleur.teinte) } ?? StyleNuit.accent }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            destinataires
            feuille
            papiers
            autocollants
            Spacer(minLength: 0)
            pied
        }
        .padding(20)
        .frame(width: Self.taille.width, height: Self.taille.height, alignment: .top)
        .fondFenetreNuit()
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(StyleNuit.filet, lineWidth: 1))
        .onAppear { ecrit = true }
    }

    private var destinataires: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                Text("Pour").font(StyleNuit.police(14, .heavy))
                ForEach(modele.amis) { ami in
                    let choisi = ami.id == modele.destinataire
                    Button { modele.destinataire = ami.id } label: {
                        HStack(spacing: 5) {
                            PortraitCreature(espece: ami.creature.espece, couleur: StyleNuit.couleur(ami.creature.couleur.teinte),
                                             taille: 26, anime: false)
                            Text(ami.pseudo).font(StyleNuit.police(12.5, .bold)).lineLimit(1)
                            PastillePresence(presence: ami.presence)
                        }
                        .foregroundStyle(choisi ? StyleNuit.texteSur(accent) : StyleNuit.texte)
                        .padding(.leading, 5)
                        .padding(.trailing, 10)
                        .frame(height: 32)
                        .background(choisi ? accent : StyleNuit.panneau, in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(choisi ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
        .scrollIndicators(.never)
        .frame(height: 32)
    }

    private var feuille: some View {
        FeuillePapier(papier: modele.papier, emoji: modele.emoji) {
            ZStack(alignment: .topLeading) {
                if modele.texte.isEmpty {
                    Text("Écris ton mot…").opacity(0.4).padding(.leading, 5).allowsHitTesting(false)
                }
                TextEditor(text: $modele.texte)
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.never)
                    .focused($ecrit)
                    .accessibilityLabel("Ton mot")
            }
        }
        .scaleEffect(Self.reduction, anchor: .topLeading)
        .frame(width: ReglagesVisites.tailleCarte.width * Self.reduction,
               height: ReglagesVisites.tailleCarte.height * Self.reduction, alignment: .topLeading)
        .frame(maxWidth: .infinity)
    }

    private var papiers: some View {
        HStack(spacing: 8) {
            ForEach(Papier.allCases, id: \.self) { papier in
                let choisi = papier == modele.papier
                Button {
                    modele.papier = papier
                    ecrit = true
                } label: {
                    Pixels(PetitObjet(papier).image, echelle: 1.5)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(choisi ? accent.opacity(0.28) : StyleNuit.panneau.opacity(0.8), in: RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(choisi ? accent : .clear, lineWidth: 2))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(StylePapier.nom(papier))
                .accessibilityLabel(StylePapier.nom(papier))
                .accessibilityAddTraits(choisi ? [.isButton, .isSelected] : .isButton)
            }
        }
    }

    private var autocollants: some View {
        HStack(spacing: 0) {
            ForEach(ModeleEcriture.emojis, id: \.self) { emoji in
                let choisi = emoji == modele.emoji
                Button {
                    modele.emoji = choisi ? nil : emoji
                    ecrit = true
                } label: {
                    Text(emoji)
                        .font(.system(size: 19))
                        .scaleEffect(choisi ? 1.25 : 1)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .background(choisi ? accent.opacity(0.3) : .clear, in: RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Autocollant \(emoji)")
                .accessibilityAddTraits(choisi ? [.isButton, .isSelected] : .isButton)
            }
        }
    }

    private var pied: some View {
        let reste = ReglagesPartages.longueurMaxMot - modele.texte.count
        return HStack(spacing: 10) {
            Text("\(reste)")
                .font(StyleNuit.police(12, .semibold).monospacedDigit())
                .foregroundStyle(reste <= 20 ? StyleNuit.alerte : StyleNuit.doux)
                .accessibilityLabel("\(reste) caractères restants")
            Spacer()
            Button("Annuler", action: annuler).buttonStyle(BoutonNuit())
            Button(action: envoyer) {
                Label("Envoyer", systemImage: "paperplane.fill").font(StyleNuit.police(13, .bold))
            }
            .buttonStyle(BoutonNuit(ton: .accent(accent)))
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(!modele.peutEnvoyer)
            .opacity(modele.peutEnvoyer ? 1 : 0.45)
            .help("⌘↩")
        }
    }
}

/// Le petit point de présence : vert s'il est là, jaune s'il est absent, rouge s'il ne veut pas être dérangé.
struct PastillePresence: View {
    let presence: Presence

    var body: some View {
        Circle()
            .fill(couleur)
            .frame(width: 8, height: 8)
            .overlay(Circle().strokeBorder(.black.opacity(0.25), lineWidth: 0.5))
            .accessibilityLabel(presence.nom)
    }

    private var couleur: Color {
        switch presence {
        case .enLigne: Color(red: 0.35, green: 0.85, blue: 0.48)
        case .absent: Color(red: 1, green: 0.78, blue: 0.30)
        case .nePasDeranger: Color(red: 1, green: 0.40, blue: 0.42)
        case .horsLigne: Color(white: 0.55)
        }
    }
}

extension Presence {
    var nom: String {
        switch self {
        case .enLigne: "En ligne"
        case .absent: "Absent"
        case .nePasDeranger: "Ne pas déranger"
        case .horsLigne: "Hors ligne"
        }
    }
}
