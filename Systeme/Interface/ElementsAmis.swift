// Petites vues partagées par la fiche, les réglages et les visites : présence d'un ami, dessin en pixels,
// créature d'un ami.

import SwiftUI

/// Le petit point de présence : vert s'il est là, jaune s'il est absent, rouge s'il ne veut pas être dérangé.
struct PastillePresence: View {
    let presence: Presence

    var body: some View {
        Circle()
            .fill(couleur)
            .frame(width: 8, height: 8)
            .overlay(Circle().strokeBorder(.black.opacity(0.25), lineWidth: 0.5))
            .accessibilityLabel(presence.nom)
    }

    private var couleur: Color {
        switch presence {
        case .enLigne: Color(red: 0.35, green: 0.85, blue: 0.48)
        case .absent: Color(red: 1, green: 0.78, blue: 0.30)
        case .nePasDeranger: Color(red: 1, green: 0.40, blue: 0.42)
        case .horsLigne: Color(white: 0.55)
        }
    }
}

extension Presence {
    var nom: String {
        switch self {
        case .enLigne: "En ligne"
        case .absent: "Absent"
        case .nePasDeranger: "Ne pas déranger"
        case .horsLigne: "Hors ligne"
        }
    }
}

/// Un petit dessin en pixels nets.
struct Pixels: View {
    let image: CGImage?
    var echelle = ReglagesVisites.echelleCourrier

    init(_ image: CGImage?, echelle: CGFloat = ReglagesVisites.echelleCourrier) {
        self.image = image
        self.echelle = echelle
    }

    var body: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .frame(width: CGFloat(image.width) * echelle, height: CGFloat(image.height) * echelle)
        }
    }
}

extension PortraitCreature {
    /// La créature d'un ami, avec ses objets.
    init(_ c: CreatureAmie, taille: CGFloat, anime: Bool = false) {
        self.init(espece: c.espece, couleur: StyleNuit.couleur(c.couleur.teinte), taille: taille, anime: anime,
                  objets: c.objetsPortes, adulte: c.stade == .adulte || c.stade == .ancienne)
    }
}
