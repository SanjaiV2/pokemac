// Les réglages (SwiftUI), en quatre onglets dans le style de nuit de l'accueil. « Général » : à gauche,
// le son, le rythme, l'heure de coucher et l'ouverture au démarrage ; à droite, une ligne par famille
// de réactions. Les trois autres sont dans `VueReglages+Onglets.swift`. Tout s'applique tout de suite, sans bouton « Enregistrer ».

import SwiftUI

enum OngletReglages: String, CaseIterable {
    case general = "Général"
    case amis = "Amis"
    case sante = "Santé et météo"
    case bonus = "Bonus"
}

struct VueReglages: View {
    @Bindable var modele: ModeleReglages
    var modeleFiche: ModeleFiche? = nil
    @State private var confirmerEffacer = false
    @State private var confirmerReinitialiser = false
    @State var onglet = OngletReglages.general

    static let taille = CGSize(width: 700, height: 740)
    private var contenu: ContenuFiche? { modeleFiche?.contenu }
    var accent: Color {
        contenu.map { StyleNuit.couleur($0.teinte) } ?? StyleNuit.accent
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(alignment: .leading, spacing: 18) {
                entete
                SelecteurNuit(choix: $onglet, options: OngletReglages.allCases.map { ($0, $0.rawValue) }, accent: accent)
                switch onglet {
                case .general: general
                case .amis: amis
                case .sante: sante
                case .bonus: bonus
                }
                Spacer(minLength: 0)
                piedDePage
            }
            .padding(.horizontal, StyleNuit.margeFenetre)
            .padding(.top, 46)
            .padding(.bottom, 20)
        }
        .frame(width: Self.taille.width, height: Self.taille.height, alignment: .topLeading)
        .fondFenetreNuit()
        .confirmationDialog("Effacer le profil ?", isPresented: $confirmerEffacer) {
            Button("Effacer le profil", role: .destructive) { modele.effacerProfil() }
        } message: {
            Text("Son nom, ses curseurs, ses objets et ses souvenirs seront perdus. L'écran d'accueil s'ouvrira tout de suite pour en choisir une autre.")
        }
        .confirmationDialog("Réinitialiser les réglages ?", isPresented: $confirmerReinitialiser) {
            Button("Réinitialiser") { modele.reinitialiser() }
        } message: {
            Text("Les réactions, le volume, le rythme et l'heure de coucher reviennent comme au début. Les rappels, la météo et les bonus s'éteignent.")
        }
    }

    private var general: some View {
        HStack(alignment: .top, spacing: 22) {
            VStack(alignment: .leading, spacing: 18) {
                sonEtRythme
                demarrage
            }
            .frame(width: 262)
            reactions
        }
    }

    // MARK: En-tête

    private var entete: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Réglages").font(StyleNuit.police(26, .heavy))
                Text("Tout s'applique tout de suite à ton compagnon.")
                    .font(StyleNuit.police(13))
                    .foregroundStyle(StyleNuit.doux)
            }
            Spacer(minLength: 0)
            if let contenu { heros(contenu) }
        }
    }

    /// La créature en grand, qui dépasse un peu au-dessus de son socle (elle bouge avec ses poses).
    private func heros(_ c: ContenuFiche) -> some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 20)
                .fill(LinearGradient(colors: [accent.opacity(0.32), accent.opacity(0.05)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: 20).strokeBorder(accent.opacity(0.38), lineWidth: 1)
            HStack(alignment: .bottom, spacing: 8) {
                PortraitCreature(espece: c.espece, couleur: accent, taille: 156, anime: true, objets: c.objetsPortes, adulte: c.adulte)
                    .frame(width: 156, height: 104, alignment: .bottom)
                VStack(alignment: .leading, spacing: 3) {
                    Text(c.nom).font(StyleNuit.police(22, .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                    Text("\(c.espece.nom) · \(c.stade)")
                        .font(StyleNuit.police(12.5, .semibold))
                        .foregroundStyle(accent)
                    Text("\(c.joursActifs) \(c.joursActifs > 1 ? "jours actifs" : "jour actif")")
                        .font(StyleNuit.police(11))
                        .foregroundStyle(StyleNuit.doux)
                }
                .padding(.bottom, 28)
                Spacer(minLength: 0)
            }
            .padding(.leading, 8)
            .padding(.trailing, 14)
        }
        .frame(width: 338, height: 108)
        .accessibilityElement(children: .combine)
    }

    // MARK: Colonne de gauche

    private var sonEtRythme: some View {
        VStack(alignment: .leading, spacing: 8) {
            TitreSection("Son et rythme")
            PanneauNuit {
                ligne {
                    HStack {
                        Text("Volume").font(StyleNuit.police(13, .semibold))
                        Spacer()
                        Text("\(Int((modele.preferences.volume * 100).rounded())) %")
                            .font(StyleNuit.police(12, .semibold).monospacedDigit())
                            .foregroundStyle(StyleNuit.doux)
                    }
                    HStack(spacing: 8) {
                        Image(systemName: "speaker.fill").font(.system(size: 10)).foregroundStyle(StyleNuit.doux)
                        Slider(value: $modele.preferences.volume, in: 0...1)
                            .tint(accent)
                            .accessibilityLabel("Volume des sons")
                        Image(systemName: "speaker.wave.3.fill").font(.system(size: 10)).foregroundStyle(StyleNuit.doux)
                    }
                }
                FiletNuit()
                ligne {
                    Text("Rythme des réactions").font(StyleNuit.police(13, .semibold))
                    SelecteurNuit(
                        choix: $modele.preferences.frequence,
                        options: FrequenceReactions.allCases.map { ($0, $0.titre) },
                        accent: accent
                    )
                }
                FiletNuit()
                ligne {
                    Text("Heure de coucher").font(StyleNuit.police(13, .semibold))
                    SelecteurNuit(
                        choix: $modele.preferences.heureCoucher,
                        options: ReglagesPreferences.heuresCoucher.map { ($0, "\($0) h") },
                        accent: accent,
                        taille: 11.5
                    )
                }
            }
        }
    }

    private var demarrage: some View {
        let actif = modele.lancement == .actif || modele.lancement == .aValider
        return VStack(alignment: .leading, spacing: 8) {
            TitreSection("Au démarrage")
            PanneauNuit {
                ligne {
                    Toggle(isOn: Binding(get: { actif }, set: { modele.ouvrirAuDemarrage($0) })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Ouvrir avec le Mac").font(StyleNuit.police(13, .semibold))
                            Text("À l'ouverture de ta session")
                                .font(StyleNuit.police(11))
                                .foregroundStyle(StyleNuit.doux)
                        }
                    }
                    .toggleStyle(InterrupteurNuit(accent: accent))
                    if let message = modele.lancement.message {
                        Text(message)
                            .font(StyleNuit.police(11))
                            .foregroundStyle(StyleNuit.alerte)
                            .fixedSize(horizontal: false, vertical: true)
                        if modele.lancement == .aValider {
                            Button("Ouvrir Réglages Système…") { modele.ouvrirReglagesSysteme() }
                                .buttonStyle(BoutonNuit())
                        }
                    }
                }
            }
        }
    }

    // MARK: Colonne de droite

    private var reactions: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                TitreSection("Réactions")
                Spacer()
                Text("Sommeil et caresses : toujours actifs")
                    .font(StyleNuit.police(11))
                    .foregroundStyle(StyleNuit.doux.opacity(0.85))
            }
            PanneauNuit {
                ForEach(Array(FamilleReactions.allCases.enumerated()), id: \.element) { rang, famille in
                    if rang > 0 { FiletNuit() }
                    ligneReaction(famille)
                }
            }
        }
    }

    private func ligneReaction(_ famille: FamilleReactions) -> some View {
        let actif = modele.estActive(famille)
        return ligne(vertical: 10) {
            Toggle(isOn: Binding(get: { actif }, set: { modele.activer(famille, $0) })) {
                HStack(spacing: 11) {
                    Image(systemName: Self.icone(famille))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(actif ? StyleNuit.texteSur(accent) : StyleNuit.doux)
                        .frame(width: 30, height: 30)
                        .background(actif ? accent : StyleNuit.fond.opacity(0.9), in: RoundedRectangle(cornerRadius: StyleNuit.rayonControle))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(famille.titre)
                            .font(StyleNuit.police(13, .semibold))
                            .foregroundStyle(actif ? StyleNuit.texte : StyleNuit.doux)
                        Text(famille.detail)
                            .font(StyleNuit.police(11))
                            .foregroundStyle(StyleNuit.doux.opacity(actif ? 1 : 0.7))
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .toggleStyle(InterrupteurNuit(accent: accent))
        }
    }

    // MARK: Pied de page

    private var piedDePage: some View {
        HStack(alignment: .center, spacing: 16) {
            Label {
                Text("Ce que tu fais reste sur ton Mac : aucun nom d'app enregistré, aucune capture d'écran.")
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "lock.fill")
            }
            .font(StyleNuit.police(11))
            .foregroundStyle(StyleNuit.doux.opacity(0.85))
            Spacer(minLength: 0)
            // Seulement ici : à côté de « Supprimer mon compte », on les confondrait.
            if onglet == .general {
                Button { confirmerReinitialiser = true } label: {
                    Label("Réinitialiser", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(BoutonNuit())
                Button { confirmerEffacer = true } label: {
                    Label("Effacer le profil…", systemImage: "trash")
                }
                .buttonStyle(BoutonNuit(ton: .danger))
            }
        }
        .frame(minHeight: 28)
        .padding(.top, 14)
        .overlay(alignment: .top) { FiletNuit() }
    }

    // MARK: Outils

    func ligne<Contenu: View>(vertical: CGFloat = 13, @ViewBuilder _ contenu: () -> Contenu) -> some View {
        VStack(alignment: .leading, spacing: 9, content: contenu)
            .padding(.horizontal, 14)
            .padding(.vertical, vertical)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private static func icone(_ f: FamilleReactions) -> String {
        switch f {
        case .video: "popcorn.fill"
        case .musique: "music.note"
        case .reunion: "video.fill"
        case .batterie: "battery.50"
        case .heure: "clock.fill"
        case .microReactions: "sparkles"
        }
    }
}
