// Identifiant d'app → catégorie (11 catégories du Contrat).
//
// Ordre de recherche :
//   1. la table `TableApps.json` (livrée avec l'app) : identifiant exact ;
//   2. la même table : préfixe `xxx.*` (le plus long gagne) ;
//   3. pour une app absente de la table : la catégorie que l'app déclare elle-même
//      (`LSApplicationCategoryType` de son Info.plist), seulement si elle est sans ambiguïté ;
//   4. sinon `inconnue`.
// Pour ajouter une app : une ligne dans `TableApps.json`, rien à coder.

import Foundation

enum ClassificateurApp {
    static func categorie(de identifiant: String?, urlApp: URL? = nil) -> CategorieApp {
        guard let identifiant, !identifiant.isEmpty else { return .inconnue }
        if let categorie = table.categorie(de: identifiant) { return categorie }
        if let enCache = declarees[identifiant] { return enCache }
        let categorie = urlApp.flatMap(categorieDeclaree(par:)) ?? .inconnue
        declarees[identifiant] = categorie
        return categorie
    }

    // MARK: Table

    private static let table: TableApps = {
        do {
            guard let url = Bundle.main.url(forResource: "TableApps", withExtension: "json") else {
                throw TableApps.Erreur.fichierAbsent
            }
            return try TableApps(json: Data(contentsOf: url))
        } catch {
            print("[Capteurs] TableApps.json illisible (\(error)) : toutes les apps seront « inconnue ».")
            return TableApps()
        }
    }()

    // MARK: Catégorie déclarée par l'app

    /// Lu une seule fois par app (le résultat est gardé en mémoire).
    private static var declarees: [String: CategorieApp] = [:]

    private static func categorieDeclaree(par urlApp: URL) -> CategorieApp? {
        guard let type = Bundle(url: urlApp)?.object(forInfoDictionaryKey: "LSApplicationCategoryType") as? String
        else { return nil }
        return categorieDeclaree(type)
    }

    /// Seulement les catégories Apple qui correspondent clairement aux nôtres.
    /// (« productivity » est volontairement ignoré : Safari, Firefox, Mail s'y déclarent.)
    static func categorieDeclaree(_ type: String) -> CategorieApp? {
        let type = type.lowercased()
        if type == "public.app-category.games" || type.hasSuffix("-games") { return .jeu }
        switch type {
        case "public.app-category.developer-tools": return .code
        case "public.app-category.music": return .musique
        case "public.app-category.video": return .video
        case "public.app-category.graphics-design", "public.app-category.photography": return .crea
        case "public.app-category.social-networking": return .messages
        default: return nil
        }
    }
}

/// Le contenu de `TableApps.json`, prêt à interroger.
struct TableApps {
    enum Erreur: Error, CustomStringConvertible {
        case fichierAbsent
        case formatInvalide
        case categorieInconnue(String)
        case doublon(String)

        var description: String {
            switch self {
            case .fichierAbsent: "fichier absent du bundle"
            case .formatInvalide: "format invalide (attendu : { \"categorie\": [\"identifiant\", …] })"
            case .categorieInconnue(let c): "catégorie inconnue « \(c) »"
            case .doublon(let id): "« \(id) » apparaît deux fois"
            }
        }
    }

    private var exacts: [String: CategorieApp] = [:]
    private var prefixes: [(prefixe: String, categorie: CategorieApp)] = []

    var nombreEntrees: Int { exacts.count + prefixes.count }

    init() {}

    /// Lit la table. Strict : une catégorie mal écrite ou un doublon est une erreur.
    init(json: Data) throws {
        guard let racine = try JSONSerialization.jsonObject(with: json) as? [String: Any] else {
            throw Erreur.formatInvalide
        }
        for (cle, valeur) in racine where !cle.hasPrefix("_") {   // « _aide » etc. = commentaires
            guard let categorie = CategorieApp(rawValue: cle), categorie != .inconnue else {
                throw Erreur.categorieInconnue(cle)
            }
            guard let identifiants = valeur as? [String] else { throw Erreur.formatInvalide }
            for brut in identifiants {
                let id = brut.lowercased()
                if id.hasSuffix(".*") {
                    let prefixe = String(id.dropLast())                // garde le point final
                    guard !prefixes.contains(where: { $0.prefixe == prefixe }) else { throw Erreur.doublon(brut) }
                    prefixes.append((prefixe, categorie))
                } else {
                    guard exacts[id] == nil else { throw Erreur.doublon(brut) }
                    exacts[id] = categorie
                }
            }
        }
        prefixes.sort { $0.prefixe.count > $1.prefixe.count }          // le plus précis d'abord
    }

    func categorie(de identifiant: String) -> CategorieApp? {
        let id = identifiant.lowercased()
        if let categorie = exacts[id] { return categorie }
        return prefixes.first { id.hasPrefix($0.prefixe) }?.categorie
    }
}
