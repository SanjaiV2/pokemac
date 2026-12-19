// La fiche de la créature (SwiftUI) : son portrait et son identité en haut, puis quatre onglets
// (personnalité, garde-robe, amis, souvenirs). La couleur de la créature est le seul accent de la fenêtre.
// Les curseurs ne sont jamais montrés en chiffres.

import SwiftUI

enum OngletFiche: String, CaseIterable {
    case personnalite = "Personnalité"
    case garderobe = "Garde-robe"
    case amis = "Amis"
    case souvenirs = "Souvenirs"

    var icone: String {
        switch self {
        case .personnalite: "heart.text.square"
        case .garderobe: "tshirt"
        case .amis: "person.2.fill"
        case .souvenirs: "clock.arrow.circlepath"
        }
    }
}

struct VueFiche: View {
    static let taille = CGSize(width: 520, height: 600)
    let modele: ModeleFiche

    var body: some View {
        Group {
            if let c = modele.contenu {
                CorpsFiche(contenu: c, modele: modele)
            } else {
                vide
            }
        }
        .frame(width: Self.taille.width, height: Self.taille.height)
        .fondFenetreNuit()
    }

    private var vide: some View {
        VStack(spacing: 10) {
            Image(systemName: "pawprint").font(.system(size: 34)).foregroundStyle(StyleNuit.doux)
            Text("Pas encore de créature").font(StyleNuit.police(18, .bold))
            Text("Elle apparaît après l'écran d'accueil.")
                .font(StyleNuit.police(13))
                .foregroundStyle(StyleNuit.doux)
        }
    }
}

/// Le contenu de la fiche quand il y a une créature.
struct CorpsFiche: View {
    let contenu: ContenuFiche
    @Bindable var modele: ModeleFiche
    @State private var aJeter: Message?

    private var accent: Color { StyleNuit.couleur(contenu.teinte) }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            entete
            SelecteurNuit(
                choix: $modele.onglet,
                options: onglets.map { ($0, $0.rawValue) },
                accent: accent,
                icones: Dictionary(uniqueKeysWithValues: onglets.map { ($0, $0.icone) }),
                pastilles: (modele.social?.demandes.count ?? 0) > 0 ? [.amis: modele.social?.demandes.count ?? 0] : [:],
                taille: 12
            )
            ScrollView(.vertical) {
                Group {
                    switch modele.onglet {
                    case .personnalite: personnalite
                    case .garderobe: garderobe
                    case .amis:
                        if let social = modele.social {
                            VueAmis(modele: modele, social: social, accent: accent, nom: contenu.nom)
                        }
                    case .souvenirs:
                        VStack(alignment: .leading, spacing: 18) {
                            if let social = modele.social {
                                if !social.voyages.isEmpty { etagere(social.voyages) }
                                if !social.motsGardes.isEmpty { motsGardes(social) }
                                if !social.voyages.isEmpty || !social.motsGardes.isEmpty { TitreSection("Son histoire").padding(.bottom, -10) }
                            }
                            souvenirs
                        }
                    }
                }
                .padding(.bottom, 18)
            }
            .scrollIndicators(.never)
            // La liste s'efface au bord au lieu d'être coupée net : on voit qu'il y a une suite.
            .mask(VStack(spacing: 0) {
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 18)
            })
        }
        .padding(.horizontal, StyleNuit.margeFenetre)
        .padding(.top, 44)
        .padding(.bottom, 14)
        .overlay(alignment: .bottom) { avis }
        .animation(Mouvement.doux(.spring(response: 0.3, dampingFraction: 0.8)), value: modele.avis)
        .onChange(of: modele.onglet) { modele.taire() }
    }

    @ViewBuilder private var avis: some View {
        if let avis = modele.avis {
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
            .onTapGesture { modele.taire() }
            .transition(Mouvement.reduit ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            .accessibilityElement(children: .combine)
        }
    }

    private var onglets: [OngletFiche] { OngletFiche.allCases.filter { $0 != .amis || modele.social != nil } }

    // MARK: En-tête : portrait, nom, étiquettes

    private var entete: some View {
        HStack(alignment: .center, spacing: 20) {
            PortraitCreature(espece: contenu.espece, couleur: accent, taille: 116, objets: contenu.objetsPortes, adulte: contenu.adulte)
                .background(
                    RoundedRectangle(cornerRadius: 22)
                        .fill(LinearGradient(colors: [accent.opacity(0.28), accent.opacity(0.05)], startPoint: .top, endPoint: .bottom))
                )
                .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(accent.opacity(0.35), lineWidth: 1))
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(contenu.nom)
                            .font(StyleNuit.police(32, .heavy))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        if contenu.brillante {
                            Image(systemName: "sparkles").foregroundStyle(accent).accessibilityLabel("Brillante")
                        }
                    }
                    Text("\(contenu.espece.nom) · \(contenu.stade)")
                        .font(StyleNuit.police(14, .medium))
                        .foregroundStyle(StyleNuit.doux)
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        EtiquetteNuit(texte: "\(contenu.joursActifs) \(contenu.joursActifs > 1 ? "jours actifs" : "jour actif")",
                                      icone: "sun.max")
                        EtiquetteNuit(texte: contenu.teinte.rawValue.capitalized + (contenu.brillante ? " brillante" : ""),
                                      pastille: accent)
                    }
                    EtiquetteNuit(texte: "Née le \(Self.date(contenu.anniversaire))", icone: "gift")
                }
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: Personnalité

    private var personnalite: some View {
        PanneauNuit {
            ForEach(Array(contenu.curseurs.enumerated()), id: \.element.id) { rang, curseur in
                if rang > 0 { FiletNuit() }
                VStack(alignment: .leading, spacing: 9) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(curseur.nom).font(StyleNuit.police(14, .bold))
                        Spacer(minLength: 12)
                        Text(curseur.phrase)
                            .font(StyleNuit.police(12))
                            .foregroundStyle(StyleNuit.doux)
                            .multilineTextAlignment(.trailing)
                    }
                    JaugeNuit(valeur: Double(curseur.valeur) / 100, accent: accent)
                }
                .padding(16)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(curseur.nom)
                .accessibilityValue(curseur.phrase)
            }
        }
    }

    // MARK: Garde-robe

    private var garderobe: some View {
        VStack(alignment: .leading, spacing: 10) {
            PanneauNuit {
                ForEach(Array(contenu.objets.enumerated()), id: \.element.id) { rang, ligne in
                    if rang > 0 { FiletNuit() }
                    ligneObjet(ligne)
                }
            }
            Text("Elle porte 1 objet de tête et 1 accessoire (2 dès le stade Adulte).")
                .font(StyleNuit.police(11))
                .foregroundStyle(StyleNuit.doux.opacity(0.85))
                .padding(.leading, 2)
        }
    }

    private func ligneObjet(_ ligne: ContenuFiche.LigneObjet) -> some View {
        HStack(spacing: 12) {
            VignetteObjet(objet: ligne.objet, gagne: ligne.gagne)
                .frame(width: 46, height: 46)
                .background(ligne.porte ? accent.opacity(0.35) : ligne.gagne ? StyleNuit.doux.opacity(0.55) : StyleNuit.fond.opacity(0.9), in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(ligne.porte ? accent : .clear, lineWidth: 1.5))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(ligne.nom)
                        .font(StyleNuit.police(13.5, .semibold))
                        .foregroundStyle(ligne.gagne ? StyleNuit.texte : StyleNuit.doux)
                    Text(ligne.emplacement.rawValue.uppercased())
                        .font(StyleNuit.police(9.5, .bold))
                        .tracking(0.6)
                        .foregroundStyle(StyleNuit.doux.opacity(0.85))
                }
                Text(ligne.gagne ? (ligne.porte ? "Elle le porte." : "Gagné, dans ton placard.") : ligne.condition)
                    .font(StyleNuit.police(11))
                    .foregroundStyle(StyleNuit.doux.opacity(ligne.gagne ? 1 : 0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if ligne.gagne {
                if ligne.porte {
                    Button("Retirer") { modele.retirer(ligne.objet) }
                        .buttonStyle(BoutonNuit())
                } else {
                    Button("Porter") { modele.porter(ligne.objet) }
                        .buttonStyle(BoutonNuit(ton: .accent(accent)))
                        .help("Remplace l'objet déjà porté au même emplacement")
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .accessibilityElement(children: .contain)
    }

    // MARK: Ses voyages et les mots gardés

    /// Un souvenir par destination visitée ; un clic revoit la dernière carte postale.
    private func etagere(_ voyages: [Voyage]) -> some View {
        let visites = Destination.allCases.compactMap { d in voyages.first { $0.destination == d } }
        return VStack(alignment: .leading, spacing: 8) {
            TitreSection("Son étagère de voyages")
            VStack(spacing: 0) {
                HStack(spacing: 2) {
                    ForEach(visites, id: \.destination) { voyage in
                        Button { modele.actions.revoir(voyage) } label: {
                            Text(voyage.destination.souvenir.emoji).font(.system(size: 28)).frame(width: 54, height: 46, alignment: .bottom)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help("\(voyage.destination.souvenir.nom.capitalized(with: nil)), rapporté \(voyage.destination.depuis)")
                        .accessibilityLabel("Carte postale \(voyage.destination.depuis)")
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                RoundedRectangle(cornerRadius: 3)
                    .fill(LinearGradient(colors: [Color(red: 0.62, green: 0.42, blue: 0.26), Color(red: 0.44, green: 0.28, blue: 0.17)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(height: 10)
            }
            Text("\(visites.count) endroit\(visites.count > 1 ? "s" : "") sur \(Destination.allCases.count). Elle part quand ton Mac dort plus de 8 heures.")
                .font(StyleNuit.police(11))
                .foregroundStyle(StyleNuit.doux)
        }
    }

    private func motsGardes(_ social: ServiceSocial) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TitreSection("Les mots que tu as gardés")
                .confirmationDialog("Jeter ce mot de \(aJeter?.expediteur.pseudo ?? "") ?", isPresented: jeteUnMot, presenting: aJeter) { mot in
                    Button("Jeter", role: .destructive) { social.jeterMot(mot.id) }
                } message: { _ in Text("Il n'existe plus que sur ton Mac : tu ne pourras pas le retrouver.") }
            PanneauNuit {
                ForEach(Array(social.motsGardes.enumerated()), id: \.element.id) { rang, mot in
                    if rang > 0 { FiletNuit() }
                    HStack(spacing: 12) {
                        Button { modele.actions.relire(mot) } label: {
                            HStack(spacing: 12) {
                                Pixels(PetitObjet(mot.papier).image).frame(width: 36)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mot.expediteur.pseudo).font(StyleNuit.police(13.5, .semibold))
                                    Text(mot.texte.isEmpty ? mot.emoji ?? "" : mot.texte)
                                        .font(StyleNuit.police(11.5)).foregroundStyle(StyleNuit.doux).lineLimit(1)
                                }
                                Spacer(minLength: 0)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Button { aJeter = mot } label: { Image(systemName: "trash").font(.system(size: 12)) }
                            .buttonStyle(.plain)
                            .foregroundStyle(StyleNuit.doux)
                            .help("Jeter ce mot")
                            .accessibilityLabel("Jeter le mot de \(mot.expediteur.pseudo)")
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                }
            }
        }
    }

    /// Un mot jeté ne revient pas : le serveur ne l'a plus.
    private var jeteUnMot: Binding<Bool> { Binding(get: { aJeter != nil }, set: { if !$0 { aJeter = nil } }) }

    // MARK: Souvenirs, du plus récent au plus ancien

    private var souvenirs: some View {
        PanneauNuit {
            if contenu.souvenirs.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "moon.stars").foregroundStyle(StyleNuit.doux)
                    Text("Pas encore de souvenir. Ça viendra avec le temps passé ensemble.")
                        .font(StyleNuit.police(13))
                        .foregroundStyle(StyleNuit.doux)
                }
                .padding(18)
            }
            ForEach(Array(contenu.souvenirs.enumerated()), id: \.offset) { rang, souvenir in
                let dernier = rang == contenu.souvenirs.count - 1
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        Circle().fill(rang == 0 ? accent : StyleNuit.doux.opacity(0.55)).frame(width: 9, height: 9)
                            .padding(.top, 5)
                        if !dernier {
                            Rectangle().fill(StyleNuit.filet).frame(width: 2).frame(maxHeight: .infinity)
                        }
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(souvenir.texte).font(StyleNuit.police(13.5, .semibold))
                        Text(Self.date(souvenir.date)).font(StyleNuit.police(11)).foregroundStyle(StyleNuit.doux)
                    }
                    .padding(.bottom, dernier ? 0 : 16)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 18)
                .padding(.top, rang == 0 ? 18 : 0)
                .padding(.bottom, dernier ? 18 : 0)
                .accessibilityElement(children: .combine)
            }
        }
    }

    // MARK: Outils

    static func date(_ d: Date) -> String {
        d.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "fr_FR")))
    }
}

/// L'objet tel qu'elle le porte ; une ombre tant qu'il n'est pas gagné.
private struct VignetteObjet: View {
    let objet: Objet
    let gagne: Bool

    var body: some View {
        if let image = TenueDessinee.vignette(objet) {
            let echelle = min(36 / CGFloat(image.width), 36 / CGFloat(image.height))
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .frame(width: CGFloat(image.width) * echelle, height: CGFloat(image.height) * echelle)
                .brightness(gagne ? 0 : -1)
                .opacity(gagne ? 1 : 0.45)
        }
    }
}
