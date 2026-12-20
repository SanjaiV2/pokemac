import SwiftUI

/// Le papier d'un mot, en 480 × 320 : le même quand on l'écrit et quand on le lit.
struct FeuillePapier<Texte: View>: View {
    let papier: Papier
    var emoji: String?
    /// La petite ligne du bas : « Sanjai, aujourd'hui à 14:32 ».
    var signature: String?
    @ViewBuilder let texte: () -> Texte

    static var taille: CGSize { ReglagesVisites.tailleCarte }

    var body: some View {
        ZStack {
            fond
            contenu
        }
        .frame(width: Self.taille.width, height: Self.taille.height)
        .foregroundStyle(StylePapier.encre(papier))
        .environment(\.colorScheme, .light)
    }

    @ViewBuilder private var fond: some View {
        switch papier {
        case .lettre: FondLettre()
        case .postIt: FondPostIt()
        case .cartePostale: FondCartePostale()
        case .avion: FondAvion()
        case .bouteille: FondParchemin()
        }
    }

    private var contenu: some View {
        let marges = StylePapier.marges(papier)
        return VStack(alignment: .leading, spacing: 8) {
            texte()
                .font(StylePapier.police(papier))
                .lineSpacing(3)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            if let signature {
                Text(signature)
                    .font(StyleNuit.police(12, .semibold))
                    .opacity(0.65)
                    .lineLimit(1)
            }
        }
        .padding(marges)
        .overlay(alignment: .bottomTrailing) {
            if let emoji {
                Text(emoji)
                    .font(.system(size: 54))
                    .rotationEffect(.degrees(-8))
                    .padding(.trailing, papier == .postIt ? 78 : papier == .cartePostale ? 34 : 30)
                    .padding(.bottom, papier == .cartePostale ? 56 : 26)
                    .accessibilityLabel("Autocollant \(emoji)")
            }
        }
    }
}

/// Encre, écriture et marges de chaque papier.
enum StylePapier {
    static func nom(_ papier: Papier) -> String {
        switch papier {
        case .lettre: "Lettre"
        case .postIt: "Post-it"
        case .cartePostale: "Carte postale"
        case .avion: "Avion en papier"
        case .bouteille: "Bouteille à la mer"
        }
    }

    static func police(_ papier: Papier) -> Font {
        switch papier {
        case .lettre: .custom("Noteworthy-Light", size: 20)
        case .postIt: .custom("Noteworthy-Bold", size: 21)
        case .cartePostale: .custom("BradleyHandITCTT-Bold", size: 20)
        case .avion: .custom("ChalkboardSE-Regular", size: 18.5)
        case .bouteille: .custom("Baskerville-SemiBoldItalic", size: 21)
        }
    }

    static func encre(_ papier: Papier) -> Color {
        switch papier {
        case .lettre: Color(red: 0.15, green: 0.17, blue: 0.36)
        case .postIt: Color(red: 0.27, green: 0.19, blue: 0.05)
        case .cartePostale: Color(red: 0.12, green: 0.24, blue: 0.42)
        case .avion: Color(red: 0.16, green: 0.20, blue: 0.28)
        case .bouteille: Color(red: 0.30, green: 0.17, blue: 0.07)
        }
    }

    static func marges(_ papier: Papier) -> EdgeInsets {
        switch papier {
        case .lettre: EdgeInsets(top: 34, leading: 62, bottom: 22, trailing: 34)
        case .postIt: EdgeInsets(top: 44, leading: 84, bottom: 26, trailing: 84)
        case .cartePostale: EdgeInsets(top: 34, leading: 30, bottom: 24, trailing: 174)
        case .avion: EdgeInsets(top: 34, leading: 38, bottom: 22, trailing: 38)
        case .bouteille: EdgeInsets(top: 46, leading: 54, bottom: 40, trailing: 54)
        }
    }
}

// MARK: - Les cinq papiers

private struct FondLettre: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color(red: 0.985, green: 0.965, blue: 0.92))
            .overlay {
                Canvas { contexte, taille in
                    for y in stride(from: 65.0, to: taille.height - 34, by: 35) {
                        contexte.fill(Path(CGRect(x: 20, y: y, width: taille.width - 40, height: 1)),
                                      with: .color(Color(red: 0.36, green: 0.52, blue: 0.80).opacity(0.22)))
                    }
                    contexte.fill(Path(CGRect(x: 48, y: 0, width: 1.2, height: taille.height)),
                                  with: .color(Color(red: 0.85, green: 0.25, blue: 0.32).opacity(0.4)))
                }
            }
            .overlay(alignment: .topTrailing) {
                // Le cachet de cire, un peu de travers.
                Circle()
                    .fill(Color(red: 0.80, green: 0.17, blue: 0.25))
                    .overlay(Circle().inset(by: 5).stroke(Color(red: 0.60, green: 0.10, blue: 0.18), lineWidth: 1.5))
                    .overlay(Image(systemName: "pawprint.fill").font(.system(size: 13)).foregroundStyle(Color(red: 0.60, green: 0.10, blue: 0.18)))
                    .frame(width: 38, height: 38)
                    .rotationEffect(.degrees(12))
                    .offset(x: 10, y: -12)
            }
    }
}

private struct FondPostIt: View {
    var body: some View {
        UnevenRoundedRectangle(cornerRadii: .init(topLeading: 2, bottomLeading: 2, bottomTrailing: 34, topTrailing: 2))
            .fill(LinearGradient(colors: [Color(red: 1, green: 0.91, blue: 0.50), Color(red: 1, green: 0.85, blue: 0.36)],
                                 startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .top) {
                Rectangle().fill(.black.opacity(0.05)).frame(height: 30)
            }
            .frame(width: 372)
            .rotationEffect(.degrees(-1.5))
    }
}

private struct FondCartePostale: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(Color(red: 0.97, green: 0.96, blue: 0.93))
            .overlay(alignment: .trailing) {
                VStack(alignment: .trailing, spacing: 0) {
                    timbre
                    Spacer()
                    VStack(spacing: 24) {
                        ForEach(0..<3, id: \.self) { _ in Rectangle().frame(height: 1) }
                    }
                    .foregroundStyle(Color(red: 0.12, green: 0.24, blue: 0.42).opacity(0.25))
                    .padding(.bottom, 46)
                }
                .frame(width: 112)
                .padding(.trailing, 24)
                .padding(.top, 22)
            }
            .overlay(alignment: .trailing) {
                Rectangle().fill(Color(red: 0.12, green: 0.24, blue: 0.42).opacity(0.25))
                    .frame(width: 1).padding(.vertical, 26).padding(.trailing, 154)
            }
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.white, lineWidth: 5))
    }

    private var timbre: some View {
        ZStack {
            Rectangle().fill(.white)
            Rectangle().fill(Color(red: 0.50, green: 0.77, blue: 0.95)).padding(4)
            Pixels(PetitObjet.avion.image, echelle: 2)
        }
        .frame(width: 58, height: 66)
        .overlay(Rectangle().strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [3, 3])).foregroundStyle(Color(red: 0.97, green: 0.96, blue: 0.93)))
        .overlay {
            // Le tampon de la poste.
            Circle().stroke(Color(red: 0.75, green: 0.25, blue: 0.30).opacity(0.55), lineWidth: 2)
                .frame(width: 46, height: 46).offset(x: -30, y: 18)
        }
    }
}

private struct FondAvion: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(Color(red: 0.975, green: 0.98, blue: 1))
            .overlay {
                // Les plis de l'avion se voient encore.
                Canvas { contexte, taille in
                    let (l, h) = (taille.width, taille.height)
                    func pli(_ a: CGPoint, _ b: CGPoint, _ force: Double) {
                        var chemin = Path()
                        chemin.move(to: a)
                        chemin.addLine(to: b)
                        contexte.stroke(chemin, with: .color(.black.opacity(force)), lineWidth: 1)
                        contexte.stroke(chemin.offsetBy(dx: 0, dy: 1.2), with: .color(.white), lineWidth: 1)
                    }
                    pli(CGPoint(x: 0, y: h / 2), CGPoint(x: l, y: h / 2), 0.10)
                    pli(CGPoint(x: l, y: h / 2), CGPoint(x: l - h / 2, y: 0), 0.08)
                    pli(CGPoint(x: l, y: h / 2), CGPoint(x: l - h / 2, y: h), 0.08)
                    pli(CGPoint(x: l, y: h / 2), CGPoint(x: 0, y: h * 0.14), 0.07)
                    pli(CGPoint(x: l, y: h / 2), CGPoint(x: 0, y: h * 0.86), 0.07)
                }
            }
    }
}

private struct FondParchemin: View {
    var body: some View {
        BordsDechires()
            .fill(RadialGradient(colors: [Color(red: 0.96, green: 0.88, blue: 0.69), Color(red: 0.87, green: 0.73, blue: 0.49)],
                                 center: .center, startRadius: 60, endRadius: 300))
            .overlay(BordsDechires().stroke(Color(red: 0.60, green: 0.42, blue: 0.22).opacity(0.6), lineWidth: 1.5))
    }
}

/// Un vieux papier aux bords irréguliers (toujours les mêmes, pour ne pas trembler).
nonisolated private struct BordsDechires: Shape {
    func path(in r: CGRect) -> Path {
        func creux(_ i: Int) -> CGFloat { CGFloat((i * 37 + 11) % 9) }
        var points: [CGPoint] = []
        let pas: CGFloat = 16
        for i in 0...Int(r.width / pas) { points.append(CGPoint(x: r.minX + CGFloat(i) * pas, y: r.minY + creux(i))) }
        for i in 0...Int(r.height / pas) { points.append(CGPoint(x: r.maxX - creux(i + 3), y: r.minY + 8 + CGFloat(i) * pas)) }
        for i in 0...Int(r.width / pas) { points.append(CGPoint(x: r.maxX - 4 - CGFloat(i) * pas, y: r.maxY - creux(i + 5))) }
        for i in 0...Int(r.height / pas) { points.append(CGPoint(x: r.minX + creux(i + 7), y: r.maxY - 8 - CGFloat(i) * pas)) }
        var chemin = Path()
        chemin.addLines(points.map { CGPoint(x: min(max($0.x, r.minX), r.maxX), y: min(max($0.y, r.minY), r.maxY)) })
        chemin.closeSubpath()
        return chemin
    }
}
