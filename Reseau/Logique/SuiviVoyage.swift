// Quand le Mac dort (ou que l'app est fermée) plus de 8 heures, elle part en voyage. Logique pure.

import Foundation

enum SuiviVoyage {
    /// Où elle est allée selon la durée de l'absence ; nil si elle est trop courte.
    /// Pas deux fois de suite au même endroit.
    static func destination(absence: TimeInterval, derniere: Destination?, hasard: inout some RandomNumberGenerator) -> Destination? {
        guard absence >= ReglagesReseau.absenceVoyage else { return nil }
        var possibles: [Destination] = [.foret, .plage, .montagne, .ville]
        if absence >= ReglagesReseau.absenceLointaine { possibles += [.desert, .ocean, .aurore] }
        if absence >= ReglagesReseau.absenceLune { possibles.append(.lune) }
        return possibles.filter { $0 != derniere }.randomElement(using: &hasard)
    }
}

extension Destination {
    var nom: String {
        switch self {
        case .foret: "la forêt"
        case .plage: "la plage"
        case .montagne: "la montagne"
        case .ville: "la ville, la nuit"
        case .desert: "le désert"
        case .ocean: "le fond de l'océan"
        case .aurore: "les aurores boréales"
        case .lune: "la Lune"
        }
    }

    /// « Bons baisers … » : avec le bon petit mot devant.
    var depuis: String {
        switch self {
        case .desert: "du désert"
        case .ocean: "du fond de l'océan"
        case .aurore: "des aurores boréales"
        default: "de \(nom)"
        }
    }

    /// Le souvenir qu'elle pose sur son étagère.
    var souvenir: (emoji: String, nom: String) {
        switch self {
        case .foret: ("🌰", "une noisette")
        case .plage: ("🐚", "un coquillage")
        case .montagne: ("🏔️", "un caillou des sommets")
        case .ville: ("🎫", "un ticket de métro")
        case .desert: ("🌵", "un mini cactus")
        case .ocean: ("🪸", "un morceau de corail")
        case .aurore: ("❄️", "un flocon qui ne fond pas")
        case .lune: ("🌙", "un peu de poussière de Lune")
        }
    }
}
