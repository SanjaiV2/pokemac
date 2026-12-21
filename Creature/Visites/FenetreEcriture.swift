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

    /// `pres` : le cadre de la créature ; `reponseA` : la carte qu'on vient de lire ; `brouillon` : un mot qui n'est pas parti, à reprendre.
    func ouvrir(amis: [Ami], a destinataire: UUID?, pres creature: CGRect, reponseA message: Message? = nil, brouillon: Brouillon? = nil,
                envoyer: @escaping (Brouillon, Ami, Date?) -> Void) {
        fermer()
        modele.preparer(amis: amis, destinataire: destinataire, reponseA: message, brouillon: brouillon)
        let vue = VueClicDirect(rootView: VueEcriture(modele: modele, annuler: { [weak self] in self?.fermer() }, envoyer: { [weak self] in
            guard let self, let pret = self.modele.brouillonPret else { return }
            self.fermer()
            envoyer(pret.brouillon, pret.ami, pret.quand)
        }))
        let taille = VueEcriture.taille(reponse: modele.reponse != nil)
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
    /// V3 : le mot part à cette heure-là au lieu de partir tout de suite.
    var programmer = false
    var quand = Date().addingTimeInterval(3600)
    /// Le mot auquel on répond, pour l'avoir sous les yeux.
    private var question: Message?
    private var id = UUID()

    static let emojis = ["❤️", "😂", "🥳", "😴", "☕️", "🍕", "🎮", "📚", "🌙", "✨"]

    func preparer(amis: [Ami], destinataire: UUID?, reponseA message: Message? = nil, brouillon: Brouillon?) {
        self.amis = amis
        question = message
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

    /// Ce qu'on rappelle au-dessus de la feuille, sur une ligne.
    var reponse: String? {
        guard let question else { return nil }
        return question.texte.isEmpty ? question.emoji : question.texte.replacingOccurrences(of: "\n", with: " ")
    }
    /// Faux si on choisit finalement un autre ami.
    var repondALui: Bool { question?.expediteur.id == destinataire }

    /// Un mot prêt à partir : un ami, et un texte ou un autocollant. Le panneau est vide pour le suivant.
    var peutEnvoyer: Bool { ami != nil && (!texteNet.isEmpty || emoji != nil) }
    private var texteNet: String { texte.trimmingCharacters(in: .whitespacesAndNewlines) }

    var brouillonPret: (brouillon: Brouillon, ami: Ami, quand: Date?)? {
        guard peutEnvoyer, let ami else { return nil }
        let brouillon = Brouillon(id: id, destinataire: ami.id, texte: texteNet, papier: papier, emoji: emoji)
        let heure = programmer && quand > Date() ? quand : nil
        (id, texte, emoji, programmer) = (UUID(), "", nil, false)
        return (brouillon, ami, heure)
    }
}

struct VueEcriture: View {
    @Bindable var modele: ModeleEcriture
    let annuler: () -> Void
    let envoyer: () -> Void
    @FocusState private var ecrit: Bool

    static func taille(reponse: Bool) -> CGSize { CGSize(width: 452, height: reponse ? 570 : 540) }
    private static let reduction: CGFloat = 0.85

    private var accent: Color { modele.ami.map { StyleNuit.couleur($0.creature.couleur.teinte) } ?? StyleNuit.accent }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            destinataires
            if let reponse = modele.reponse { rappel(reponse) }
            feuille
            papiers
            autocollants
            programmation
            Spacer(minLength: 0)
            pied
        }
        .padding(20)
        .frame(width: Self.taille(reponse: false).width, height: Self.taille(reponse: modele.reponse != nil).height, alignment: .top)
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
                            PortraitCreature(ami.creature, taille: 26)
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

    /// « Programmer » : le mot part à l'heure choisie, si l'app est ouverte ; sinon à l'ouverture suivante.
    private var programmation: some View {
        HStack(spacing: 10) {
            Toggle("Programmer", isOn: $modele.programmer)
                .toggleStyle(.checkbox)
                .font(StyleNuit.police(12.5, .semibold))
            if modele.programmer {
                DatePicker("", selection: $modele.quand, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                    .labelsHidden()
                    .datePickerStyle(.compact)
            }
            Spacer()
        }
    }

    private func rappel(_ texte: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "arrowshape.turn.up.left.fill").font(.system(size: 10))
            Text("« \(texte) »").font(StyleNuit.police(12)).lineLimit(1).truncationMode(.tail)
        }
        .foregroundStyle(StyleNuit.doux)
        .frame(height: 16)
        .opacity(modele.repondALui ? 1 : 0)   // on écrit finalement à quelqu'un d'autre
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tu réponds à : \(texte)")
        .accessibilityHidden(!modele.repondALui)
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
            // Le compte n'apparaît que quand la place commence à manquer.
            Text(reste <= 80 ? "\(reste) restants" : "")
                .font(StyleNuit.police(12, .semibold).monospacedDigit())
                .foregroundStyle(reste <= 20 ? StyleNuit.alerte : StyleNuit.doux)
            Spacer()
            Button("Annuler", action: annuler).buttonStyle(BoutonNuit())
            Button(action: envoyer) {
                Label(modele.programmer ? "Programmer" : "Envoyer", systemImage: modele.programmer ? "clock.fill" : "paperplane.fill").font(StyleNuit.police(13, .bold))
            }
            .buttonStyle(BoutonNuit(ton: .accent(accent)))
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(!modele.peutEnvoyer)
            .help("⌘↩")
        }
    }
}
