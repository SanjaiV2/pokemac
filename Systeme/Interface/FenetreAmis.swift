// La fenêtre « Amis » : un troisième écran, à côté de la fiche et des réglages. « Mes amis » : la liste,
// les demandes, son code, l'ajout d'un ami. « Mon compte » : pseudo, petit panneau, mode fantôme, code de secours.
// Avant le compte, il n'y a qu'un écran : choisir son pseudo.

import AppKit
import SwiftUI

enum OngletAmis: String, CaseIterable {
    case amis = "Mes amis"
    case compte = "Mon compte"

    var icone: String {
        switch self {
        case .amis: "person.2.fill"
        case .compte: "person.crop.circle"
        }
    }
}

struct VueFenetreAmis: View {
    static let taille = CGSize(width: 700, height: 680)
    @Bindable var modele: ModeleReglages
    let modeleFiche: ModeleFiche
    let social: ServiceSocial
    @State private var onglet = OngletAmis.amis

    private var contenu: ContenuFiche? { modeleFiche.contenu }
    private var accent: Color { contenu.map { StyleNuit.couleur($0.teinte) } ?? StyleNuit.accent }
    private var nom: String { contenu?.nom ?? "Ta créature" }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            entete
            if social.compte != nil {
                SelecteurNuit(
                    choix: $onglet,
                    options: OngletAmis.allCases.map { ($0, $0.rawValue) },
                    accent: accent,
                    icones: Dictionary(uniqueKeysWithValues: OngletAmis.allCases.map { ($0, $0.icone) }),
                    pastilles: social.demandes.isEmpty ? [:] : [.amis: social.demandes.count],
                    taille: 12
                )
            }
            ScrollView(.vertical) {
                Group {
                    if social.compte != nil, onglet == .compte {
                        ReglagesAmis(modele: modele, modeleFiche: modeleFiche, social: social, accent: accent)
                    } else {
                        VueAmis(modele: modeleFiche, social: social, accent: accent, nom: nom)
                    }
                }
                .padding(.bottom, 18)
            }
            .scrollIndicators(.never)
            .mask(VStack(spacing: 0) {
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 18)
            })
        }
        .padding(.horizontal, StyleNuit.margeFenetre)
        .padding(.top, 46)
        .padding(.bottom, 14)
        .overlay(alignment: .bottom) { avis }
        .animation(Mouvement.doux(.spring(response: 0.3, dampingFraction: 0.8)), value: modeleFiche.avis)
        .onChange(of: onglet) { modeleFiche.taire() }
        .frame(width: Self.taille.width, height: Self.taille.height, alignment: .topLeading)
        .fondFenetreNuit()
    }

    private var entete: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Amis").font(StyleNuit.police(30, .heavy))
                Text(social.compte.map { "Tu es \($0.pseudo)." } ?? "Écris des mots, fais coucou : \(nom) rend visite à tes amis.")
                    .font(StyleNuit.police(13))
                    .foregroundStyle(StyleNuit.doux)
            }
            Spacer(minLength: 0)
            if let c = contenu {
                PortraitCreature(espece: c.espece, couleur: accent, taille: 76, objets: c.objetsPortes, adulte: c.adulte)
            }
        }
    }

    @ViewBuilder private var avis: some View {
        if let avis = modeleFiche.avis {
            HStack(spacing: 8) {
                Image(systemName: avis.erreur ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                    .foregroundStyle(avis.erreur ? StyleNuit.alerte : accent)
                Text(avis.texte).fixedSize(horizontal: false, vertical: true)
            }
            .font(StyleNuit.police(12.5, .semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(StyleNuit.relief, in: RoundedRectangle(cornerRadius: StyleNuit.rayonPanneau))
            .overlay(RoundedRectangle(cornerRadius: StyleNuit.rayonPanneau).strokeBorder((avis.erreur ? StyleNuit.alerte : accent).opacity(0.5), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 14, y: 5)
            .padding(.horizontal, StyleNuit.margeFenetre)
            .padding(.bottom, 16)
            .onTapGesture { modeleFiche.taire() }
            .transition(Mouvement.reduit ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            .accessibilityElement(children: .combine)
        }
    }
}

final class FenetreAmis {
    private let modele: ModeleReglages
    private let modeleFiche: ModeleFiche
    private let social: ServiceSocial
    private var fenetre: NSWindow?

    init(modele: ModeleReglages, modeleFiche: ModeleFiche, social: ServiceSocial) {
        self.modele = modele
        self.modeleFiche = modeleFiche
        self.social = social
    }

    func ouvrir() {
        let fenetre = self.fenetre ?? creerFenetre()
        self.fenetre = fenetre
        if !fenetre.isVisible { fenetre.center() }
        // Sans icône dans le Dock (LSUIElement), l'app n'est pas active : sans ça, la fenêtre
        // s'ouvrirait derrière les autres apps.
        NSApp.activate()
        fenetre.makeKeyAndOrderFront(nil)
    }

    var estOuverte: Bool { fenetre?.isVisible ?? false }

    private func creerFenetre() -> NSWindow {
        let fenetre = NSWindow(
            contentRect: CGRect(origin: .zero, size: VueFenetreAmis.taille),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        fenetre.title = "Amis"
        fenetre.isReleasedWhenClosed = false
        StyleNuit.configurerFenetre(fenetre, taille: VueFenetreAmis.taille)
        fenetre.contentView = StyleNuit.contenu(VueFenetreAmis(modele: modele, modeleFiche: modeleFiche, social: social))
        return fenetre
    }
}
