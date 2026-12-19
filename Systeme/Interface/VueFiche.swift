// La fiche de la créature (SwiftUI) : son portrait et son identité en haut, puis trois onglets
// (personnalité, garde-robe, souvenirs). La couleur de la créature est le seul accent de la fenêtre.
// Les curseurs ne sont jamais montrés en chiffres.

import SwiftUI

enum OngletFiche: String, CaseIterable {
    case personnalite = "Personnalité"
    case garderobe = "Garde-robe"
    case souvenirs = "Souvenirs"

    var icone: String {
        switch self {
        case .personnalite: "heart.text.square"
        case .garderobe: "tshirt"
        case .souvenirs: "clock.arrow.circlepath"
        }
    }
}

struct VueFiche: View {
    static let taille = CGSize(width: 520, height: 600)
    let modele: ModeleFiche
    /// L'onglet montré à l'ouverture (changeable par l'utilisateur ensuite).
    var onglet = OngletFiche.personnalite

    var body: some View {
        Group {
            if let c = modele.contenu {
                CorpsFiche(contenu: c, modele: modele, onglet: onglet)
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
    let modele: ModeleFiche
    @State private var onglet: OngletFiche

    init(contenu: ContenuFiche, modele: ModeleFiche, onglet: OngletFiche = .personnalite) {
        self.contenu = contenu
        self.modele = modele
        _onglet = State(initialValue: onglet)
    }

    private var accent: Color { StyleNuit.couleur(contenu.teinte) }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            entete
            SelecteurNuit(
                choix: $onglet,
                options: OngletFiche.allCases.map { ($0, $0.rawValue) },
                accent: accent,
                icones: Dictionary(uniqueKeysWithValues: OngletFiche.allCases.map { ($0, $0.icone) }),
                taille: 12.5
            )
            ScrollView(.vertical) {
                Group {
                    switch onglet {
                    case .personnalite: personnalite
                    case .garderobe: garderobe
                    case .souvenirs: souvenirs
                    }
                }
                .padding(.bottom, 4)
            }
            .scrollIndicators(.never)
        }
        .padding(.horizontal, StyleNuit.margeFenetre)
        .padding(.top, 44)
        .padding(.bottom, 24)
    }

    // MARK: En-tête : portrait, nom, étiquettes

    private var entete: some View {
        HStack(alignment: .center, spacing: 20) {
            PortraitCreature(espece: contenu.espece, couleur: accent, taille: 116)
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
            Image(systemName: ligne.gagne ? Self.icone(ligne.objet) : "lock.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(ligne.porte ? StyleNuit.texteSur(accent) : StyleNuit.doux)
                .frame(width: 36, height: 36)
                .background(ligne.porte ? accent : StyleNuit.fond.opacity(0.9), in: RoundedRectangle(cornerRadius: 10))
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

    /// Un symbole par objet, avec un repli si le système ne le connaît pas.
    private static func icone(_ objet: Objet) -> String {
        let voulu: String = switch objet {
        case .bonnetDeNuit: "moon.zzz.fill"
        case .lunettesDeSoleil: "sunglasses.fill"
        case .echarpe: "wind"
        case .badgeAmi: "person.2.fill"
        case .ballon: "balloon.fill"
        case .casqueAudio: "headphones"
        case .couronne: "crown.fill"
        case .plante: "leaf.fill"
        case .bonnetDeNoel: "snowflake"
        case .citrouille: "theatermasks.fill"
        }
        return NSImage(systemSymbolName: voulu, accessibilityDescription: nil) != nil ? voulu : "sparkles"
    }

    static func date(_ d: Date) -> String {
        d.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "fr_FR")))
    }
}
