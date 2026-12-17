// Le portrait de la créature pour la fiche et le menu : animé avec les vraies poses
// propres à chaque espèce (`code1`/`code2`, `joue1`/`joue2`, `lit1`/`lit2`, `baille`,
// `plane`…) et lueur dans la teinte choisie. Zéro travail quand la fenêtre est fermée.

import ImageIO
import SwiftUI

struct PortraitCreature: View {
    let espece: Espece
    let couleur: Color
    var taille: CGFloat = 120
    var anime = true

    var body: some View {
        if anime {
            TimelineView(.periodic(from: .now, by: 0.38)) { contexte in
                let pas = Int(contexte.date.timeIntervalSinceReferenceDate / 0.38)
                rendu(pas: pas)
            }
        } else {
            rendu(pas: 0)
        }
    }

    private func rendu(pas: Int) -> some View {
        let poses = Self.poses(pour: espece, anime: anime)
        let pose = poses[abs(pas) % poses.count]
        let flotte: CGFloat = anime && poses.count > 1 ? (pas.isMultiple(of: 2) ? -1.5 : 0.5) : 0
        let battement: CGFloat = anime && espece == .bavard ? (pas.isMultiple(of: 2) ? -3 : 1) : flotte

        return ZStack(alignment: .bottom) {
            Ellipse()
                .fill(couleur.opacity(0.24))
                .frame(width: taille * 0.72, height: taille * 0.14)
                .blur(radius: 4)
                .offset(y: -taille * 0.02)
            Ellipse()
                .fill(.black.opacity(0.3))
                .frame(width: taille * 0.56, height: taille * 0.09)
                .blur(radius: 2)
                .offset(y: -taille * 0.02)
            if let dessin = Self.dessin(espece, pose: pose) ?? Self.dessin(espece, pose: "face") {
                ZStack {
                    Image(decorative: dessin.corps, scale: 1)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                    if let lueur = dessin.lueur {
                        couleur.mask(
                            Image(decorative: lueur, scale: 1)
                                .resizable()
                                .interpolation(.none)
                                .scaledToFit()
                        )
                    }
                }
                .frame(width: taille * 0.9, height: taille * 0.9)
                .padding(.bottom, taille * 0.05)
                .offset(y: battement)
                .animation(.easeInOut(duration: 0.32), value: pas)
            } else {
                Text(espece.symbole)
                    .font(.system(size: taille * 0.36))
                    .frame(width: taille * 0.62, height: taille * 0.62)
                    .background(couleur, in: RoundedRectangle(cornerRadius: taille * 0.14))
                    .padding(.bottom, taille * 0.08)
                    .offset(y: battement)
                    .animation(.easeInOut(duration: 0.32), value: pas)
            }
        }
        .frame(width: taille, height: taille)
        .accessibilityHidden(true)
    }

    // MARK: Poses propres à chaque espèce

    private static func poses(pour espece: Espece, anime: Bool) -> [String] {
        guard anime else { return ["face"] }
        switch espece {
        case .codeur: return ["code1", "code2"]
        case .gamer: return ["joue1", "joue2"]
        case .lecteur: return ["lit1", "lit1", "lit2", "lit2"]
        case .reveur: return ["face", "face", "baille1", "baille2", "baille2", "baille1"]
        case .bavard: return ["plane", "atterrit"]
        case .toucheATout: return ["face"]
        }
    }

    // MARK: Lecture des images (mise en cache une seule fois par pose)

    private struct Dessin {
        let corps: CGImage
        let lueur: CGImage?
    }

    private static var cache: [String: Dessin?] = [:]

    private static func dessin(_ espece: Espece, pose: String) -> Dessin? {
        let nomEspece = espece.rawValue.prefix(1).uppercased() + espece.rawValue.dropFirst()
        let cle = "\(nomEspece)-\(pose)"
        if let connu = cache[cle] { return connu }
        let trouve = lire(cle).map { Dessin(corps: $0, lueur: lire("\(cle)-lueur")) }
        cache[cle] = .some(trouve)
        return trouve
    }

    private static func lire(_ nom: String) -> CGImage? {
        guard let url = Bundle.main.url(forResource: nom, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil)
        else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }
}
