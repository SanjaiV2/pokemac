// Le petit journal du dimanche : des chiffres de la semaine, sans nom d'app ni nom d'ami
// (l'image est faite pour être partagée). Logique pure.

import Foundation

struct Recap: Equatable {
    var joursActifs = 0
    var nuits = 0
    var caresses = 0
    var motsEnvoyes = 0
    var motsRecus = 0
    var tocTocs = 0
    var voyages = 0

    struct Ligne: Equatable { var emoji: String; var texte: String }

    /// Cinq lignes au plus, sans les zéros ; jamais de reproche.
    var lignes: [Ligne] {
        func pluriel(_ n: Int, _ un: String, _ plusieurs: String) -> String { n > 1 ? "\(n) \(plusieurs)" : "\(n) \(un)" }
        var l: [Ligne] = []
        if joursActifs > 0 { l.append(Ligne(emoji: "☀️", texte: "On a passé \(pluriel(joursActifs, "jour", "jours")) ensemble")) }
        if caresses > 0 { l.append(Ligne(emoji: "💛", texte: "J'ai eu \(pluriel(caresses, "caresse", "caresses"))")) }
        if motsEnvoyes > 0 { l.append(Ligne(emoji: "💌", texte: "J'ai porté \(pluriel(motsEnvoyes, "mot", "mots"))")) }
        if motsRecus > 0 { l.append(Ligne(emoji: "📬", texte: "On a reçu \(pluriel(motsRecus, "mot", "mots"))")) }
        if tocTocs > 0 { l.append(Ligne(emoji: "👋", texte: "\(pluriel(tocTocs, "toc-toc échangé", "toc-tocs échangés"))")) }
        if voyages > 0 { l.append(Ligne(emoji: "🧳", texte: "Je suis partie \(pluriel(voyages, "fois", "fois")) en voyage")) }
        if nuits > 0 { l.append(Ligne(emoji: "🌙", texte: "On a veillé \(pluriel(nuits, "fois", "fois")) après minuit")) }
        if l.isEmpty { l.append(Ligne(emoji: "😴", texte: "Une semaine toute calme, à faire la sieste")) }
        return Array(l.prefix(5))
    }

    /// Dimanche soir, une fois par semaine ; Mac éteint ce soir-là, elle l'apporte à ton retour.
    /// `dernier` : le moment du dernier récap apporté (le tout premier attend un dimanche soir).
    static func estPret(maintenant: Date, dernier: Date?, calendrier: Calendar) -> Bool {
        let c = calendrier.dateComponents([.weekday, .hour], from: maintenant)
        if c.weekday == ReglagesReseau.jourRecap, (c.hour ?? 0) >= ReglagesReseau.heureRecap {
            return dernier.map { !calendrier.isDate($0, inSameDayAs: maintenant) } ?? true
        }
        let dimancheSoir = DateComponents(hour: ReglagesReseau.heureRecap, weekday: ReglagesReseau.jourRecap)
        guard let dernier, let passe = calendrier.nextDate(after: maintenant, matching: dimancheSoir, matchingPolicy: .nextTime, direction: .backward)
        else { return false }
        return dernier < passe
    }
}
