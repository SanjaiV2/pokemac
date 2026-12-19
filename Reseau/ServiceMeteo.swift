// La météo de la ville choisie, par Open-Meteo : gratuit, sans compte ni clé. La ville ne va que là,
// jamais à notre serveur ni aux amis.

import Foundation

struct VilleMeteo: Codable, Equatable, Sendable {
    var nom: String
    var latitude: Double
    var longitude: Double
}

enum ServiceMeteo {
    private struct Villes: Decodable {
        struct Ville: Decodable { var name: String; var latitude: Double; var longitude: Double; var country_code: String?; var admin1: String? }
        var results: [Ville]?
    }
    private struct Releve: Decodable {
        struct Actuel: Decodable { var weather_code: Int }
        var current: Actuel
    }

    /// La première ville de ce nom ; nil si elle n'existe pas.
    static func chercher(_ nom: String) async throws -> VilleMeteo? {
        var c = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        c.queryItems = [URLQueryItem(name: "name", value: nom), URLQueryItem(name: "count", value: "1"),
                        URLQueryItem(name: "language", value: "fr")]
        let villes: Villes = try await lire(c.url!)
        return villes.results?.first.map { VilleMeteo(nom: $0.name, latitude: $0.latitude, longitude: $0.longitude) }
    }

    static func actuelle(_ ville: VilleMeteo) async throws -> Meteo {
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        // Deux décimales (1 km) suffisent largement pour savoir s'il pleut.
        c.queryItems = [URLQueryItem(name: "latitude", value: String(format: "%.2f", ville.latitude)),
                        URLQueryItem(name: "longitude", value: String(format: "%.2f", ville.longitude)),
                        URLQueryItem(name: "current", value: "weather_code")]
        let releve: Releve = try await lire(c.url!)
        return meteo(code: releve.current.weather_code)
    }

    /// Codes WMO : bruine, pluie, averses et orages d'un côté, neige de l'autre.
    static func meteo(code: Int) -> Meteo {
        switch code {
        case 51...67, 80...82, 95...99: .pluie
        case 71...77, 85, 86: .neige
        default: .autre
        }
    }

    private static func lire<R: Decodable>(_ url: URL) async throws -> R {
        let (donnees, _) = try await URLSession(configuration: .ephemeral).data(from: url)
        return try JSONDecoder().decode(R.self, from: donnees)
    }
}
