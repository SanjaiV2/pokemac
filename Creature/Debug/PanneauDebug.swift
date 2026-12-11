import AppKit
import SwiftUI

// Outil de test : absent de l'app distribuée (build Release).
#if DEBUG
/// PROVISOIRE (simulation de la partie de B) : un panneau de boutons qui envoie à la créature
/// les événements du Contrat, pour tester sans attendre les capteurs de B.
@MainActor
final class PanneauDebug {
    private var fenetre: NSPanel?
    private let envoyer: (EvenementSysteme) -> Void

    init(envoyer: @escaping (EvenementSysteme) -> Void) {
        self.envoyer = envoyer
    }

    func ouvrir() {
        if fenetre == nil {
            let panneau = NSPanel(
                contentRect: CGRect(x: 0, y: 0, width: 520, height: 560),
                styleMask: [.titled, .closable, .utilityWindow],
                backing: .buffered,
                defer: false
            )
            panneau.title = "PokéMac — panneau de test (simule B)"
            panneau.isFloatingPanel = true
            panneau.hidesOnDeactivate = false
            panneau.isReleasedWhenClosed = false
            panneau.contentView = NSHostingView(rootView: VuePanneauDebug(envoyer: envoyer))
            panneau.center()
            fenetre = panneau
        }
        NSApp.activate()
        fenetre?.makeKeyAndOrderFront(nil)
    }
}

private struct VuePanneauDebug: View {
    let envoyer: (EvenementSysteme) -> Void
    @State private var pleinEcran = false
    @State private var reunion = false
    @State private var nePasDeranger = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                section("App au premier plan") {
                    ForEach(CategorieApp.allCases, id: \.self) { categorie in
                        bouton(categorie.rawValue, .appActive(categorie: categorie))
                    }
                }
                section("Batterie") {
                    bouton("18 %", .batterie(niveau: 18, branche: false))
                    bouton("9 %", .batterie(niveau: 9, branche: false))
                    bouton("4 %", .batterie(niveau: 4, branche: false))
                    bouton("Chargeur branché", .batterie(niveau: 40, branche: true))
                    bouton("100 % secteur", .batterie(niveau: 100, branche: true))
                }
                section("Heure") {
                    ForEach(Creneau.allCases, id: \.self) { creneau in
                        bouton(creneau.rawValue, .creneauHoraire(creneau))
                    }
                }
                section("Inactivité") {
                    bouton("2 min", .inactivite(secondes: 120))
                    bouton("5 min", .inactivite(secondes: 300))
                    bouton("10 min", .inactivite(secondes: 600))
                    bouton("Retour", .retourUtilisateur(apresLongueAbsence: false))
                    bouton("Retour après 4 h", .retourUtilisateur(apresLongueAbsence: true))
                }
                section("Système") {
                    bouton("Veille", .veille)
                    bouton("Réveil", .reveil)
                    bouton("Verrouillage", .verrouillage)
                    bouton("Déverrouillage", .deverrouillage)
                }
                section("Modes") {
                    Toggle("Plein écran", isOn: $pleinEcran)
                        .onChange(of: pleinEcran) { envoyer(.pleinEcran(actif: pleinEcran)) }
                    Toggle("Réunion", isOn: $reunion)
                        .onChange(of: reunion) { envoyer(.reunion(actif: reunion)) }
                    Toggle("Ne pas déranger", isOn: $nePasDeranger)
                        .onChange(of: nePasDeranger) { envoyer(.nePasDeranger(actif: nePasDeranger)) }
                }
                section("Micro-réactions") {
                    ForEach(MicroReaction.allCases, id: \.self) { micro in
                        bouton(micro.rawValue, .microReaction(micro))
                    }
                    bouton("frappe rapide", .frappeRapide)
                    bouton("rage clavier", .rageClavier)
                }
            }
            .padding()
        }
        .frame(minWidth: 520, minHeight: 560)
    }

    private func section(_ titre: String, @ViewBuilder contenu: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titre).font(.headline)
            DisposeEnLignes(espacement: 6) { contenu() }
        }
    }

    private func bouton(_ titre: String, _ evenement: EvenementSysteme) -> some View {
        Button(titre) { envoyer(evenement) }
    }
}

/// Range les boutons en lignes qui passent à la ligne quand il n'y a plus de place.
private struct DisposeEnLignes: Layout {
    let espacement: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let largeurMax = proposal.width ?? 480
        var x: CGFloat = 0, y: CGFloat = 0, hauteurLigne: CGFloat = 0
        for vue in subviews {
            let taille = vue.sizeThatFits(.unspecified)
            if x + taille.width > largeurMax, x > 0 {
                x = 0
                y += hauteurLigne + espacement
                hauteurLigne = 0
            }
            x += taille.width + espacement
            hauteurLigne = max(hauteurLigne, taille.height)
        }
        return CGSize(width: largeurMax, height: y + hauteurLigne)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, hauteurLigne: CGFloat = 0
        for vue in subviews {
            let taille = vue.sizeThatFits(.unspecified)
            if x + taille.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += hauteurLigne + espacement
                hauteurLigne = 0
            }
            vue.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(taille))
            x += taille.width + espacement
            hauteurLigne = max(hauteurLigne, taille.height)
        }
    }
}
#endif
