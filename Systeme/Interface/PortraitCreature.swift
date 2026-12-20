// Le portrait de la créature pour la fiche et le menu : animé avec les vraies poses
// propres à chaque espèce (`code1`/`code2`, `joue1`/`joue2`, `lit1`/`lit2`, `baille`,
// `plane`…) et lueur dans la teinte choisie. L'animation est jouée par macOS (`CalquesPortrait`).

import ImageIO
import SwiftUI

struct PortraitCreature: View {
    let espece: Espece
    let couleur: Color
    var taille: CGFloat = 120
    var anime = true
    /// Ce qu'elle porte, et le liseré du stade Adulte.
    var objets: [Objet] = []
    var adulte = false

    /// « Réduire les animations » (Accessibilité) : elle pose, immobile.
    @Environment(\.accessibilityReduceMotion) private var animationsReduites

    var body: some View {
        let bouge = anime && !animationsReduites
        let images = Self.poses(pour: espece, anime: bouge).compactMap(images)
        ZStack(alignment: .bottom) {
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
            if images.isEmpty {
                Text(espece.symbole)
                    .font(.system(size: taille * 0.36))
                    .frame(width: taille * 0.62, height: taille * 0.62)
                    .background(couleur, in: RoundedRectangle(cornerRadius: taille * 0.14))
                    .padding(.bottom, taille * 0.08)
            } else {
                CalquesPortrait(images: images, teinte: NSColor(couleur).cgColor,
                                flottement: images.count > 1 ? (espece == .bavard ? [3, -1] : [1.5, -0.5]) : [])
                    .frame(width: taille * 0.9, height: taille * 0.9)
                    .padding(.bottom, taille * 0.05)
            }
        }
        .frame(width: taille, height: taille)
        .accessibilityHidden(true)
    }

    private func images(_ pose: String) -> ImagesPortrait? {
        guard let dessin = Self.dessin(espece, pose: pose) ?? Self.dessin(espece, pose: "face") else { return nil }
        let habits = Pose(rawValue: dessin.pose).flatMap {
            TenueDessinee.image(Tenue(objets: objets), espece: espece, pose: $0)
        }
        return ImagesPortrait(corps: dessin.corps, lueur: dessin.lueur, contour: adulte ? dessin.contour : nil, habits: habits)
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
        let pose: String
        let contour: CGImage?
    }

    private static var cache: [String: Dessin?] = [:]

    private static func dessin(_ espece: Espece, pose: String) -> Dessin? {
        let nomEspece = espece.rawValue.prefix(1).uppercased() + espece.rawValue.dropFirst()
        let cle = "\(nomEspece)-\(pose)"
        if let connu = cache[cle] { return connu }
        let trouve = lire(cle).map { Dessin(corps: $0, lueur: lire("\(cle)-lueur"), pose: pose, contour: TenueDessinee.contour($0)) }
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
