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
            contentRect: CGRect(x: 0, y: 0, width: 720, height: 530),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        fenetre.title = "Bienvenue"
        fenetre.titlebarAppearsTransparent = true
        fenetre.titleVisibility = .hidden
        fenetre.appearance = NSAppearance(named: .darkAqua)
        fenetre.isMovableByWindowBackground = true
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

/// L'accueil est une scène de nuit : fond indigo, et la seule couleur vive est celle choisie pour la créature.
private enum Nuit {
    static let ciel = Color(red: 0.141, green: 0.118, blue: 0.294)
    static let fond = Color(red: 0.106, green: 0.114, blue: 0.227)
    static let scene = Color(red: 0.157, green: 0.165, blue: 0.314)
    static let etagere = Color(red: 0.227, green: 0.216, blue: 0.400)
    static let texte = Color(red: 0.949, green: 0.941, blue: 1.0)
    static let doux = Color(red: 0.690, green: 0.675, blue: 0.820)

    static func police(_ taille: CGFloat, _ graisse: Font.Weight = .regular) -> Font {
        .system(size: taille, weight: graisse, design: .rounded)
    }
}

/// Un seul écran : la créature choisie en grand sur scène, les autres sur l'étagère, le nom et la couleur à côté.
/// Une espèce et un nom sont déjà choisis : deux clics suffisent pour commencer.
private struct VueAccueil: View {
    let valider: (ChoixNaissance) -> Void
    @State private var espece = Espece.allCases[0]
    @State private var nom = ""
    @State private var suggestions: [String] = []
    @State private var teinte = Couleur.Teinte.orange
    @State private var hasard = Hasard()

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Qui va vivre dans ton Mac ?")
                .font(Nuit.police(28, .heavy))
            HStack(alignment: .top, spacing: 24) {
                scene
                reglages
            }
            etagere
        }
        .foregroundStyle(Nuit.texte)
        .padding(.horizontal, 32)
        .padding(.top, 38)
        .padding(.bottom, 24)
        .frame(width: 720, height: 530, alignment: .topLeading)
        .background(LinearGradient(colors: [Nuit.ciel, Nuit.fond], startPoint: .top, endPoint: .bottom))
        .environment(\.colorScheme, .dark)
        .onAppear {
            guard suggestions.isEmpty else { return }
            suggestions = Naissance.suggestions(hasard: &hasard)
            nom = suggestions.first ?? ""
        }
    }

    // MARK: La scène : la créature choisie, en grand, dans un rond de lumière de sa couleur

    private var scene: some View {
        VStack(spacing: 4) {
            PetiteCreature(espece: espece, teinte: teinte, echelle: 2.5, anime: true)
                .frame(width: 340, height: 196)
                .background(alignment: .bottom) {
                    // Un disque de lumière aplati : ses bords restent doux tout autour.
                    Circle()
                        .fill(RadialGradient(colors: [couleur(teinte).opacity(0.55), couleur(teinte).opacity(0)],
                                             center: .center, startRadius: 0, endRadius: 120))
                        .frame(width: 240, height: 240)
                        .scaleEffect(x: 1, y: 0.22, anchor: .center)
                        .frame(height: 60)
                        .offset(y: 16)
                }
                .id(espece)
                .accessibilityHidden(true)
            Text(espece.nom)
                .font(Nuit.police(24, .bold))
                .padding(.top, 18)
            Text(espece.description)
                .font(Nuit.police(14))
                .foregroundStyle(Nuit.doux)
        }
        .frame(width: 380, height: 306)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Nuit.scene))
        .animation(.snappy(duration: 0.25), value: teinte)
    }

    // MARK: Le nom, la couleur, et le bouton pour commencer

    private var reglages: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Son nom").font(Nuit.police(13, .semibold)).foregroundStyle(Nuit.doux)
            HStack(spacing: 8) {
                TextField("Nom", text: $nom, prompt: Text("Écris un nom").foregroundStyle(Nuit.doux))
                    .textFieldStyle(.plain)
                    .font(Nuit.police(20, .bold))
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Nuit.scene))
                    .onSubmit(naitre)
                Button {
                    suggestions = Naissance.suggestions(hasard: &hasard)
                    nom = suggestions.first ?? nom
                } label: {
                    Image(systemName: "dice.fill")
                        .font(.system(size: 17))
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Nuit.scene))
                }
                .buttonStyle(.plain)
                .help("D'autres idées de noms")
                .accessibilityLabel("D'autres idées de noms")
            }
            HStack(spacing: 6) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button(suggestion) { nom = suggestion }
                        .buttonStyle(.plain)
                        .font(Nuit.police(13, .medium))
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .background(Capsule().fill(suggestion == nom ? Nuit.etagere : Nuit.scene))
                }
            }

            Text("Sa couleur").font(Nuit.police(13, .semibold)).foregroundStyle(Nuit.doux).padding(.top, 10)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(36), spacing: 12), count: 4), alignment: .leading, spacing: 12) {
                ForEach(Couleur.Teinte.allCases, id: \.self) { choix in
                    Button { teinte = choix } label: {
                        Circle()
                            .fill(couleur(choix))
                            .frame(width: 30, height: 30)
                            .padding(3)
                            .overlay(Circle().strokeBorder(Nuit.texte, lineWidth: choix == teinte ? 2.5 : 0))
                    }
                    .buttonStyle(.plain)
                    .help(choix.rawValue.capitalized)
                    .accessibilityLabel(choix.rawValue.capitalized)
                    .accessibilityAddTraits(choix == teinte ? .isSelected : [])
                }
            }

            Spacer(minLength: 0)
            Button(action: naitre) {
                Text(Naissance.nomValide(nom).map { "Adopter \($0)" } ?? "Choisis un nom")
                    .font(Nuit.police(17, .bold))
                    .foregroundStyle(texteSur(teinte))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(Capsule().fill(couleur(teinte)))
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.defaultAction)
            .disabled(Naissance.nomValide(nom) == nil)
            .opacity(Naissance.nomValide(nom) == nil ? 0.5 : 1)
        }
        .frame(width: 252, height: 306)
    }

    // MARK: L'étagère : toutes les espèces, en petit

    private var etagere: some View {
        HStack(spacing: 6) {
            ForEach(Espece.allCases, id: \.self) { choix in
                Button { espece = choix } label: {
                    VStack(spacing: 4) {
                        PetiteCreature(espece: choix, teinte: teinte, echelle: 1, anime: false)
                            .frame(width: 64, height: 58)
                        Text(choix.nom)
                            .font(Nuit.police(12, .semibold))
                            .foregroundStyle(choix == espece ? Nuit.texte : Nuit.doux)
                            .lineLimit(1)
                    }
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(choix == espece ? Nuit.scene : .clear))
                    .overlay(alignment: .bottom) {
                        Capsule().fill(couleur(teinte)).frame(width: 24, height: 3).opacity(choix == espece ? 1 : 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(choix.nom)
                .accessibilityAddTraits(choix == espece ? .isSelected : [])
            }
        }
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Nuit.etagere.opacity(0.35)))
    }

    private func naitre() {
        guard let nom = Naissance.nomValide(nom) else { return }
        valider(ChoixNaissance(espece: espece, nom: nom, teinte: teinte))
    }
}

/// Texte noir sur les teintes claires (jaune, vert…), blanc sur les foncées.
private func texteSur(_ teinte: Couleur.Teinte) -> Color {
    let (r, v, b) = teinte.rvb
    return 0.299 * r + 0.587 * v + 0.114 * b > 0.6 ? Color(red: 0.08, green: 0.08, blue: 0.16) : .white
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
    /// 1 : un pixel du dessin = un point, comme sur le bureau ; 2,5 : en grand, pixels toujours nets sur Retina.
    let echelle: CGFloat
    let anime: Bool

    func makeNSView(context: Context) -> VuePetiteCreature { VuePetiteCreature(espece: espece, echelle: echelle, anime: anime) }

    func updateNSView(_ vue: VuePetiteCreature, context: Context) {
        let (r, v, b) = teinte.rvb
        vue.teindre(CGColor(red: r, green: v, blue: b, alpha: 1))
    }
}

/// Les calques s'emboîtent : zoom, déplacement, puis rotation, puis étirement (pivots en bas au milieu).
private final class VuePetiteCreature: NSView {
    private let zoom = Calque()
    private let deplacement = Calque()
    private let rotation = Calque()
    private let etirement = Calque()
    private let corps = Calque()
    /// Avec un dessin : la lueur est un aplat de la teinte découpé par l'image de lueur.
    private let lueur = Calque()
    private var dessinee = false
    private let cote: CGFloat = 52

    init(espece: Espece, echelle: CGFloat, anime: Bool) {
        super.init(frame: .zero)
        wantsLayer = true
        // Le zoom n'a pas de taille : il grossit tout autour de son point d'ancrage, les pieds.
        zoom.transform = CATransform3DMakeScale(echelle, echelle, 1)
        let cadre = CGRect(x: 0, y: 0, width: cote, height: cote)
        for calque in [deplacement, rotation, etirement] {
            calque.bounds = cadre
            calque.anchorPoint = CGPoint(x: 0.5, y: 0)
        }
        rotation.position = CGPoint(x: cote / 2, y: 0)
        etirement.position = CGPoint(x: cote / 2, y: 0)
        layer?.addSublayer(zoom)
        zoom.addSublayer(deplacement)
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
        if anime && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { animer(espece) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) n'est pas utilisé") }

    /// Le dessin de face à la taille du bureau (un pixel du dessin = un point ; la grille déborde un peu
    /// du carré), pieds en bas au milieu, pixels nets.
    private func dessiner(_ image: CGImage, lueur masque: CGImage?) {
        dessinee = true
        let largeur = CGFloat(image.width) * Reglages.pointsParPixelDessin
        let hauteur = CGFloat(image.height) * Reglages.pointsParPixelDessin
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
        zoom.position = CGPoint(x: bounds.midX, y: 0)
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
