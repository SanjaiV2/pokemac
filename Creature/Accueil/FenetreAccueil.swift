import AppKit
import SwiftUI

/// Ce que l'utilisateur choisit à l'accueil. Le profil (curseurs, brillante, anniversaire)
/// est ensuite créé par la mémoire de B (`Memoire.creerProfil`).
struct ChoixNaissance: Equatable {
    var espece: Espece
    var nom: String
    var teinte: Couleur.Teinte
}

/// L'écran d'accueil du premier lancement : choisir une espèce (pas d'œuf), un nom et une couleur.
@MainActor
final class FenetreAccueil {
    private var fenetre: NSWindow?

    /// Ouvre l'accueil ; `fini` reçoit les choix quand on valide.
    func ouvrir(fini: @escaping (ChoixNaissance) -> Void) {
        let fenetre = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 640, height: 520),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        fenetre.title = "Bienvenue"
        fenetre.titlebarAppearsTransparent = true
        fenetre.isReleasedWhenClosed = false
        fenetre.contentView = NSHostingView(rootView: VueAccueil { [weak self] choix in
            self?.fenetre?.close()
            self?.fenetre = nil
            fini(choix)
        })
        fenetre.center()
        self.fenetre = fenetre
        NSApp.activate()
        fenetre.makeKeyAndOrderFront(nil)
    }
}

private struct VueAccueil: View {
    let valider: (ChoixNaissance) -> Void
    @State private var espece: Espece?
    @State private var nom = ""
    @State private var suggestions: [String] = []
    @State private var teinte = Couleur.Teinte.orange
    @State private var hasard = Hasard()

    var body: some View {
        VStack(spacing: 18) {
            if let espece {
                etapeNom(espece)
            } else {
                etapeEspece
            }
        }
        .padding(28)
        .frame(width: 640, height: 520)
        .onAppear { if suggestions.isEmpty { suggestions = Naissance.suggestions(hasard: &hasard) } }
    }

    // MARK: Étape 1 : l'espèce

    private var etapeEspece: some View {
        VStack(spacing: 18) {
            Text("Qui va vivre dans ton Mac ?").font(.title.bold())
            Text("Choisis ton compagnon. Il sera là pour longtemps.").foregroundStyle(.secondary)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 3), spacing: 16) {
                ForEach(Espece.allCases, id: \.self) { espece in
                    Button { withAnimation(.spring(duration: 0.35)) { self.espece = espece } } label: {
                        VStack(spacing: 6) {
                            PetiteCreature(espece: espece, teinte: teinte).frame(height: 90)
                            Text(espece.nom).font(.headline)
                            Text(espece.description).font(.caption).foregroundStyle(.secondary)
                                .multilineTextAlignment(.center).frame(height: 30)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Étape 2 : le nom et la couleur

    private func etapeNom(_ espece: Espece) -> some View {
        VStack(spacing: 16) {
            PetiteCreature(espece: espece, teinte: teinte).frame(height: 120)
            Text("Comment s'appelle ton \(espece.nom.lowercased()) ?").font(.title2.bold())
            HStack {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button(suggestion) { nom = suggestion }
                }
                Button { suggestions = Naissance.suggestions(hasard: &hasard) } label: { Image(systemName: "dice") }
                    .help("D'autres idées")
            }
            TextField("Ou écris un nom", text: $nom)
                .textFieldStyle(.roundedBorder)
                .frame(width: 260)
                .onSubmit(naitre)
            HStack(spacing: 10) {
                ForEach(Couleur.Teinte.allCases, id: \.self) { choix in
                    Circle()
                        .fill(couleur(choix))
                        .frame(width: 26, height: 26)
                        .overlay(Circle().stroke(.primary, lineWidth: choix == teinte ? 2.5 : 0).padding(-4))
                        .onTapGesture { teinte = choix }
                }
            }
            .padding(.vertical, 6)
            HStack {
                Button("Retour") { withAnimation { self.espece = nil } }
                Button("C'est parti !", action: naitre)
                    .keyboardShortcut(.defaultAction)
                    .disabled(Naissance.nomValide(nom) == nil)
            }
        }
    }

    private func naitre() {
        guard let espece, let nom = Naissance.nomValide(nom) else { return }
        valider(ChoixNaissance(espece: espece, nom: nom, teinte: teinte))
    }
}

func couleur(_ teinte: Couleur.Teinte) -> Color {
    let (r, v, b) = teinte.rvb
    return Color(red: r, green: v, blue: b)
}

/// Une créature provisoire qui bouge à la façon de son espèce (l'accueil est court : on peut animer en continu).
private struct PetiteCreature: View {
    let espece: Espece
    let teinte: Couleur.Teinte

    var body: some View {
        TimelineView(.animation) { contexte in
            let t = contexte.date.timeIntervalSinceReferenceDate
            let (dx, dy, angle, etire) = mouvement(t)
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(couleur(teinte))
                    .frame(width: 52, height: 52)
                    .overlay(alignment: .top) {
                        HStack(spacing: 8) { oeil(t); oeil(t) }.padding(.top, 14)
                    }
                Text(espece.symbole).font(.system(size: 18)).offset(x: 14, y: -12)
            }
            .scaleEffect(x: 1 / etire, y: etire, anchor: .bottom)
            .rotationEffect(.radians(angle), anchor: .bottom)
            .offset(x: dx, y: -dy)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
    }

    private func oeil(_ t: TimeInterval) -> some View {
        // Clignement de temps en temps, décalé selon l'espèce.
        let phase = (t + Double(espece.hashValue % 7)).truncatingRemainder(dividingBy: 4)
        return Capsule().fill(.white).frame(width: 10, height: phase < 0.12 ? 2 : 12)
            .overlay(Circle().fill(.black).frame(width: 5, height: phase < 0.12 ? 1 : 6))
    }

    /// Décalage x, hauteur, angle et étirement selon l'espèce.
    private func mouvement(_ t: TimeInterval) -> (CGFloat, CGFloat, Double, CGFloat) {
        switch espece {
        case .codeur: // petits sauts rapides
            let s = abs(sin(t * 6))
            return (0, s * 10, 0, 1 + 0.06 * s)
        case .reveur: // flotte lentement
            return (0, 8 + sin(t * 1.3) * 6, sin(t * 0.9) * 0.06, 1)
        case .gamer: // va et vient
            return (sin(t * 2.4) * 24, abs(sin(t * 4.8)) * 4, 0, 1)
        case .lecteur: // penche la tête comme pour lire
            return (0, 0, sin(t * 0.8) * 0.14, 1 + sin(t * 2) * 0.02)
        case .bavard: // se gonfle et se tasse en parlant
            return (0, 0, 0, 1 + sin(t * 9) * 0.08)
        case .toucheATout: // un peu de tout
            return (sin(t * 1.7) * 12, abs(sin(t * 3.4)) * 6, sin(t * 2.6) * 0.1, 1)
        }
    }
}
