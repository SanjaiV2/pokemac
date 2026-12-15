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

/// La créature (son dessin de face, ou une forme provisoire si elle n'est pas encore dessinée) qui bouge à la façon de son espèce. Faite de calques Core Animation
/// animés par le système : avec SwiftUI, six aperçus redessinés à chaque image coûtaient ~25 % de CPU.
private struct PetiteCreature: NSViewRepresentable {
    let espece: Espece
    let teinte: Couleur.Teinte

    func makeNSView(context: Context) -> VuePetiteCreature { VuePetiteCreature(espece: espece) }

    func updateNSView(_ vue: VuePetiteCreature, context: Context) {
        let (r, v, b) = teinte.rvb
        vue.teindre(CGColor(red: r, green: v, blue: b, alpha: 1))
    }
}

/// Les calques s'emboîtent : déplacement, puis rotation, puis étirement (pivots en bas au milieu).
private final class VuePetiteCreature: NSView {
    private let deplacement = Calque()
    private let rotation = Calque()
    private let etirement = Calque()
    private let corps = Calque()
    /// Avec un dessin : la lueur est un aplat de la teinte découpé par l'image de lueur.
    private let lueur = Calque()
    private var dessinee = false
    private let cote: CGFloat = 52

    init(espece: Espece) {
        super.init(frame: .zero)
        wantsLayer = true
        let cadre = CGRect(x: 0, y: 0, width: cote, height: cote)
        for calque in [deplacement, rotation, etirement] {
            calque.bounds = cadre
            calque.anchorPoint = CGPoint(x: 0.5, y: 0)
        }
        rotation.position = CGPoint(x: cote / 2, y: 0)
        etirement.position = CGPoint(x: cote / 2, y: 0)
        layer?.addSublayer(deplacement)
        deplacement.addSublayer(rotation)
        rotation.addSublayer(etirement)
        etirement.addSublayer(corps)
        if let apercu = Planche.apercu(espece: espece) {
            dessiner(apercu.corps, lueur: apercu.lueur)
        } else {
            corps.frame = cadre
            corps.cornerRadius = 12
            for x in [cote / 2 - 9, cote / 2 + 9] { corps.addSublayer(oeil(centre: CGPoint(x: x, y: cote - 20), espece: espece)) }
        }
        etirement.addSublayer(symbole(espece.symbole))
        animer(espece)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) n'est pas utilisé") }

    /// Le dessin de face, un peu plus grand que la forme provisoire (la grille déborde du carré),
    /// pieds en bas au milieu, pixels nets.
    private func dessiner(_ image: CGImage, lueur masque: CGImage?) {
        dessinee = true
        let largeur = cote * 1.25
        let hauteur = largeur * CGFloat(image.height) / CGFloat(image.width)
        let cadre = CGRect(x: (cote - largeur) / 2, y: 0, width: largeur, height: hauteur)
        corps.frame = cadre
        corps.contents = image
        corps.magnificationFilter = .nearest
        guard let masque else { return }
        let decoupe = Calque()
        decoupe.frame = CGRect(origin: .zero, size: cadre.size)
        decoupe.contents = masque
        decoupe.magnificationFilter = .nearest
        lueur.frame = cadre
        lueur.mask = decoupe
        etirement.addSublayer(lueur)
    }

    /// La teinte choisie : tout le corps de la forme provisoire, ou seulement la lueur du dessin.
    func teindre(_ couleur: CGColor) {
        if dessinee {
            lueur.backgroundColor = couleur
        } else {
            corps.backgroundColor = couleur
        }
    }

    override func layout() {
        super.layout()
        deplacement.position = CGPoint(x: bounds.midX, y: 0)
    }

    /// Œil blanc et pupille noire, qui clignent de temps en temps (décalé selon l'espèce).
    private func oeil(centre: CGPoint, espece: Espece) -> CALayer {
        let blanc = Calque()
        blanc.bounds = CGRect(x: 0, y: 0, width: 10, height: 12)
        blanc.cornerRadius = 5
        blanc.backgroundColor = .white
        blanc.position = centre
        let pupille = Calque()
        pupille.bounds = CGRect(x: 0, y: 0, width: 6, height: 6)
        pupille.cornerRadius = 3
        pupille.backgroundColor = .black
        pupille.position = CGPoint(x: 5, y: 6)
        blanc.addSublayer(pupille)
        let clignement = CAKeyframeAnimation(keyPath: "transform.scale.y")
        clignement.values = [1 / 6.0, 1, 1]
        clignement.keyTimes = [0, 0.03, 1]
        clignement.calculationMode = .discrete
        clignement.duration = 4
        clignement.repeatCount = .infinity
        clignement.timeOffset = Double(Espece.allCases.firstIndex(of: espece) ?? 0) * 0.7
        blanc.add(clignement, forKey: "clignement")
        return blanc
    }

    /// L'emoji de l'espèce, en haut à droite du corps.
    private func symbole(_ texte: String) -> CALayer {
        let taille = CGSize(width: 26, height: 26)
        let image = NSImage(size: taille, flipped: false) { cadre in
            let attributs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 18)]
            let chaine = NSAttributedString(string: texte, attributes: attributs)
            let mesure = chaine.size()
            chaine.draw(at: CGPoint(x: (cadre.width - mesure.width) / 2, y: (cadre.height - mesure.height) / 2))
            return true
        }
        let calque = Calque()
        calque.frame = CGRect(origin: CGPoint(x: cote - taille.width / 2 + 1, y: cote - taille.height / 2 + 3), size: taille)
        calque.contents = image
        return calque
    }

    /// Une valeur qui varie en boucle : clé animée, période en secondes et valeur à l'instant t.
    private struct Oscillation {
        let calque: CALayer
        let cle: String
        let periode: Double
        let valeur: (Double) -> Double
    }

    private func animer(_ espece: Espece) {
        func x(_ p: Double, _ f: @escaping (Double) -> Double) -> Oscillation { Oscillation(calque: deplacement, cle: "transform.translation.x", periode: p, valeur: f) }
        func y(_ p: Double, _ f: @escaping (Double) -> Double) -> Oscillation { Oscillation(calque: deplacement, cle: "transform.translation.y", periode: p, valeur: f) }
        func angle(_ p: Double, _ f: @escaping (Double) -> Double) -> Oscillation { Oscillation(calque: rotation, cle: "transform.rotation.z", periode: p, valeur: { -f($0) }) }
        func etire(_ p: Double, _ f: @escaping (Double) -> Double) -> [Oscillation] {
            [Oscillation(calque: etirement, cle: "transform.scale.y", periode: p, valeur: f),
             Oscillation(calque: etirement, cle: "transform.scale.x", periode: p, valeur: { 1 / f($0) })]
        }
        let tour = 2 * Double.pi
        let oscillations: [Oscillation]
        switch espece {
        case .codeur: // petits sauts rapides
            oscillations = [y(.pi / 6) { abs(sin($0 * 6)) * 10 }] + etire(.pi / 6) { 1 + 0.06 * abs(sin($0 * 6)) }
        case .reveur: // flotte lentement
            oscillations = [y(tour / 1.3) { 8 + sin($0 * 1.3) * 6 }, angle(tour / 0.9) { sin($0 * 0.9) * 0.06 }]
        case .gamer: // va et vient
            oscillations = [x(tour / 2.4) { sin($0 * 2.4) * 24 }, y(.pi / 4.8) { abs(sin($0 * 4.8)) * 4 }]
        case .lecteur: // penche la tête comme pour lire
            oscillations = [angle(tour / 0.8) { sin($0 * 0.8) * 0.14 }] + etire(tour / 2) { 1 + sin($0 * 2) * 0.02 }
        case .bavard: // se gonfle et se tasse en parlant
            oscillations = etire(tour / 9) { 1 + sin($0 * 9) * 0.08 }
        case .toucheATout: // un peu de tout
            oscillations = [x(tour / 1.7) { sin($0 * 1.7) * 12 }, y(.pi / 3.4) { abs(sin($0 * 3.4)) * 6 },
                            angle(tour / 2.6) { sin($0 * 2.6) * 0.1 }]
        }
        let points = 48
        for oscillation in oscillations {
            let animation = CAKeyframeAnimation(keyPath: oscillation.cle)
            animation.values = (0...points).map { oscillation.valeur(oscillation.periode * Double($0) / Double(points)) }
            animation.duration = oscillation.periode
            animation.repeatCount = .infinity
            oscillation.calque.add(animation, forKey: oscillation.cle)
        }
    }
}
