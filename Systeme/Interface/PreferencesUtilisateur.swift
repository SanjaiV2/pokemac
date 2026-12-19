// Les réglages choisis par l'utilisateur, gardés sur le Mac (préférences de l'app) d'un lancement
// à l'autre. Les valeurs par défaut et les tables sont dans `Commun/Reglages.swift`.

import Foundation

/// Les familles de réactions qu'on peut couper dans les réglages.
enum FamilleReactions: String, CaseIterable, Codable, Sendable {
    case video, musique, reunion, batterie, heure, microReactions

    var titre: String {
        switch self {
        case .video: "Vidéo"
        case .musique: "Musique"
        case .reunion: "Réunion"
        case .batterie: "Batterie"
        case .heure: "Heure de la journée"
        case .microReactions: "Micro-réactions"
        }
    }

    var detail: String {
        switch self {
        case .video: "Mange du pop-corn devant les apps vidéo (Netflix, VLC…)."
        case .musique: "Danse quand une app de musique est devant (Spotify, Musique…)."
        case .reunion: "Se cache pendant les appels (Zoom, Meet, Teams, FaceTime)."
        case .batterie: "Fatiguée, affalée ou montre une prise quand la batterie baisse."
        case .heure: "Café le matin, sandwich à midi, bâille et va au lit le soir."
        case .microReactions: "Téléchargement, capture d'écran, clé USB, AirPods, corbeille vidée…"
        }
    }
}

/// Le rythme des réactions venues du Mac.
enum FrequenceReactions: String, CaseIterable, Codable, Sendable {
    case calme, normale, bavarde

    var titre: String {
        switch self {
        case .calme: "Calme"
        case .normale: "Normale"
        case .bavarde: "Bavarde"
        }
    }
}

struct PreferencesUtilisateur: Codable, Equatable, Sendable {
    var famillesCoupees: Set<FamilleReactions> = []
    var volume: Double = ReglagesPreferences.volumeDefaut
    var frequence: FrequenceReactions = .normale
    var heureCoucher: Int = ReglagesPreferences.heureCoucherDefaut
    // V2 : tout est éteint tant qu'on ne l'a pas choisi (sauf le raccourci, qui ne demande rien).
    var rappels: Set<RappelSante> = []
    var ville: VilleMeteo?
    var telechargements = false
    var clavier = false
    var notifications = false
    var raccourci = RaccourciMot.optionCommandeM

    init() {}

    func estActive(_ famille: FamilleReactions) -> Bool { !famillesCoupees.contains(famille) }

    /// La catégorie que le cerveau doit voir : « inconnue » si sa famille est coupée.
    func categorieVue(_ categorie: CategorieApp) -> CategorieApp {
        guard let famille = ReglagesPreferences.familleDeCategorie[categorie], !estActive(famille) else { return categorie }
        return .inconnue
    }

    // Lecture tolérante : un champ manquant ou inconnu (ancienne version) garde sa valeur par défaut.
    private enum Cles: String, CodingKey {
        case famillesCoupees, volume, frequence, heureCoucher
        case rappels, ville, telechargements, clavier, notifications, raccourci
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Cles.self)
        let familles = (try? c.decodeIfPresent([String].self, forKey: .famillesCoupees)) ?? nil
        famillesCoupees = Set((familles ?? []).compactMap(FamilleReactions.init(rawValue:)))
        if let v = try? c.decodeIfPresent(Double.self, forKey: .volume) { volume = min(max(v, 0), 1) }
        if let f = (try? c.decodeIfPresent(String.self, forKey: .frequence)).flatMap({ $0 }),
           let frequence = FrequenceReactions(rawValue: f) { self.frequence = frequence }
        if let h = try? c.decodeIfPresent(Int.self, forKey: .heureCoucher),
           ReglagesPreferences.heuresCoucher.contains(h) { heureCoucher = h }
        rappels = Set(((try? c.decode([String].self, forKey: .rappels)) ?? []).compactMap(RappelSante.init(rawValue:)))
        ville = try? c.decode(VilleMeteo.self, forKey: .ville)
        telechargements = (try? c.decode(Bool.self, forKey: .telechargements)) ?? false
        clavier = (try? c.decode(Bool.self, forKey: .clavier)) ?? false
        notifications = (try? c.decode(Bool.self, forKey: .notifications)) ?? false
        raccourci = (try? c.decode(RaccourciMot.self, forKey: .raccourci)) ?? .optionCommandeM
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Cles.self)
        try c.encode(famillesCoupees.map(\.rawValue).sorted(), forKey: .famillesCoupees)
        try c.encode(volume, forKey: .volume)
        try c.encode(frequence.rawValue, forKey: .frequence)
        try c.encode(heureCoucher, forKey: .heureCoucher)
        try c.encode(rappels.map(\.rawValue).sorted(), forKey: .rappels)
        try c.encodeIfPresent(ville, forKey: .ville)
        try c.encode(telechargements, forKey: .telechargements)
        try c.encode(clavier, forKey: .clavier)
        try c.encode(notifications, forKey: .notifications)
        try c.encode(raccourci, forKey: .raccourci)
    }
}

/// Garde les réglages dans les préférences de l'app (sur le Mac uniquement).
struct StockagePreferences {
    static let cle = "preferencesUtilisateur"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func charger() -> PreferencesUtilisateur {
        guard let donnees = defaults.data(forKey: Self.cle),
              let preferences = try? JSONDecoder().decode(PreferencesUtilisateur.self, from: donnees)
        else { return PreferencesUtilisateur() }
        return preferences
    }

    func enregistrer(_ preferences: PreferencesUtilisateur) {
        if let donnees = try? JSONEncoder().encode(preferences) { defaults.set(donnees, forKey: Self.cle) }
    }
}
