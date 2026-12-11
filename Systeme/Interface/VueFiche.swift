// Le contenu de la fiche (SwiftUI). Couleurs système : suit le mode clair et le mode sombre.

import SwiftUI

struct VueFiche: View {
    let modele: ModeleFiche

    var body: some View {
        if let c = modele.contenu {
            ScrollView { CorpsFiche(contenu: c, modele: modele) }
        } else {
            ContentUnavailableView("Pas encore de créature", systemImage: "pawprint",
                                   description: Text("Elle apparaît après l'écran d'accueil."))
        }
    }
}

/// Le contenu de la fiche, sans le défilement.
struct CorpsFiche: View {
    let contenu: ContenuFiche
    let modele: ModeleFiche

    var body: some View {
        let c = contenu
        VStack(alignment: .leading, spacing: 16) {
            entete(c)
            section("Personnalité") { personnalite(c) }
            section("Objets") { objets(c) }
            section("Souvenirs") { souvenirs(c) }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: En-tête : nom, espèce, couleur, stade, jours actifs, anniversaire

    private func entete(_ c: ContenuFiche) -> some View {
        HStack(alignment: .top, spacing: 16) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Self.couleur(c.teinte))
                    .frame(width: 64, height: 64)
                    .overlay(Text(c.espece.symbole).font(.system(size: 28)))
                if c.brillante { Text("✨").offset(x: 8, y: -8) }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(c.nom).font(.title.bold())
                Text("\(c.espece.nom) · \(c.stade)").font(.headline).foregroundStyle(.secondary)
                Group {
                    Text("Couleur : \(c.teinte.rawValue.capitalized)\(c.brillante ? " (brillante)" : "")")
                    Text("Jours actifs : \(c.joursActifs)")
                    Text("Anniversaire : \(Self.date(c.anniversaire))")
                }
                .font(.callout)
                .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Personnalité (lecture seule, jamais en chiffres)

    private func personnalite(_ c: ContenuFiche) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(c.curseurs) { curseur in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(curseur.nom).font(.subheadline.weight(.medium))
                        Spacer()
                        Text(curseur.phrase).font(.caption).foregroundStyle(.secondary)
                    }
                    barre(curseur.valeur)
                        .accessibilityElement()
                        .accessibilityLabel(curseur.nom)
                        .accessibilityValue(curseur.phrase)
                }
            }
        }
    }

    // MARK: Objets : gagnés (avec leur condition) et portés

    private func objets(_ c: ContenuFiche) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(c.objets) { ligne in
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: ligne.gagne ? (ligne.porte ? "checkmark.circle.fill" : "circle") : "lock")
                        .foregroundStyle(ligne.porte ? Color.accentColor : .secondary)
                        .frame(width: 18)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(ligne.nom) · \(ligne.emplacement.rawValue)")
                            .font(.subheadline.weight(ligne.gagne ? .medium : .regular))
                            .foregroundStyle(ligne.gagne ? .primary : .secondary)
                        Text(ligne.condition).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if ligne.gagne {
                        if ligne.porte {
                            Button("Retirer") { modele.retirer(ligne.objet) }
                        } else {
                            Button("Porter") { modele.porter(ligne.objet) }
                                .help("Remplace l'objet déjà porté au même emplacement")
                        }
                    }
                }
            }
            Text("Elle porte 1 objet de tête et 1 accessoire (2 dès le stade Adulte).")
                .font(.caption).foregroundStyle(.tertiary)
        }
    }

    // MARK: Souvenirs, du plus récent au plus ancien

    private func souvenirs(_ c: ContenuFiche) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if c.souvenirs.isEmpty {
                Text("Pas encore de souvenir.").font(.callout).foregroundStyle(.secondary)
            }
            ForEach(Array(c.souvenirs.enumerated()), id: \.offset) { _, souvenir in
                HStack(alignment: .firstTextBaseline) {
                    Text(Self.date(souvenir.date)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        .frame(width: 110, alignment: .leading)
                    Text(souvenir.texte).font(.callout)
                }
            }
        }
    }

    // MARK: Outils

    private func section<Contenu: View>(_ titre: String, @ViewBuilder _ contenu: () -> Contenu) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(titre).font(.headline)
            contenu()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
        }
    }

    /// Une barre sans chiffres (les curseurs ne sont jamais montrés en nombres).
    private func barre(_ valeur: Int) -> some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule().fill(Color.accentColor)
                    .frame(width: g.size.width * CGFloat(min(100, max(0, valeur))) / 100)
            }
        }
        .frame(height: 6)
    }

    static func couleur(_ teinte: Couleur.Teinte) -> Color {
        let (r, v, b) = teinte.rvb
        return Color(red: r, green: v, blue: b)
    }

    static func date(_ d: Date) -> String {
        d.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "fr_FR")))
    }
}
