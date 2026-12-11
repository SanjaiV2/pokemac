import Foundation
import Testing

/// B2 : table identifiant d'app → catégorie.
@Suite("Table des apps (B2)")
struct TableAppsTests {
    /// La vraie table du dépôt (l'app la lit dans son bundle, les tests directement sur le disque).
    static func vraieTable() throws -> TableApps {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Systeme/Capteurs/TableApps.json")
        return try TableApps(json: Data(contentsOf: url))
    }

    @Test func laTableDuDepotEstValide() throws {
        #expect(try Self.vraieTable().nombreEntrees >= 300)
    }

    @Test func appsCourantes() throws {
        let table = try Self.vraieTable()
        let attendus: [(String, CategorieApp?)] = [
            ("com.apple.dt.Xcode", .code), ("com.microsoft.VSCode", .code), ("com.apple.Terminal", .code),
            ("com.jetbrains.intellij", .code), ("com.jetbrains.pycharm.ce", .code),
            ("com.apple.Safari", .navigation), ("com.google.Chrome", .navigation),
            ("company.thebrowser.Browser", .navigation),
            ("com.apple.TV", .video), ("org.videolan.vlc", .video),
            ("com.spotify.client", .musique), ("com.apple.Music", .musique),
            ("com.apple.MobileSMS", .messages), ("com.tinyspeck.slackmacgap", .messages),
            ("com.hnc.Discord", .messages), ("net.whatsapp.WhatsApp", .messages),
            ("com.figma.Desktop", .crea), ("com.adobe.Photoshop", .crea), ("com.adobe.PremierePro.25", .crea),
            ("com.apple.iWork.Pages", .bureautique), ("com.microsoft.Word", .bureautique), ("notion.id", .bureautique),
            ("com.valvesoftware.steam", .jeu), ("com.riotgames.LeagueofLegends.GameClient", .jeu),
            ("us.zoom.xos", .reunion), ("com.microsoft.teams2", .reunion), ("com.apple.FaceTime", .reunion),
            ("com.apple.finder", .finderReglages), ("com.apple.systempreferences", .finderReglages),
            ("COM.APPLE.SAFARI", .navigation),             // majuscules ignorées
            ("com.exemple.inconnue", nil), ("com.jetbrains", nil),  // absent / un préfixe exige le point
            ("com.adobe.Acrobat.Pro", .bureautique),       // pas avalé par un préfixe Adobe
        ]
        for (id, c) in attendus { #expect(table.categorie(de: id) == c, "\(id)") }
    }

    @Test func appInconnueDonneInconnue() {
        #expect(ClassificateurApp.categorie(de: nil) == .inconnue)
    }

    @Test func categoriesDeclareesParLesApps() {
        #expect(ClassificateurApp.categorieDeclaree("public.app-category.games") == .jeu)
        #expect(ClassificateurApp.categorieDeclaree("public.app-category.board-games") == .jeu)
        #expect(ClassificateurApp.categorieDeclaree("public.app-category.developer-tools") == .code)
        #expect(ClassificateurApp.categorieDeclaree("public.app-category.photography") == .crea)
        #expect(ClassificateurApp.categorieDeclaree("public.app-category.productivity") == nil)
    }

    @Test func uneTableMalEcriteEstRefusee() {
        func erreur(_ s: String) -> String? {
            do { _ = try TableApps(json: Data(s.utf8)); return nil } catch { return "\(error)" }
        }
        #expect(erreur(#"{"cod": ["a.b"]}"#)?.contains("catégorie inconnue") == true)
        #expect(erreur(#"{"code": ["a.b"], "jeu": ["A.B"]}"#)?.contains("deux fois") == true)
        #expect(erreur(#"{"inconnue": ["a.b"]}"#) != nil)
        #expect(erreur(#"{"_aide": "texte", "code": ["a.b"]}"#) == nil)
    }
}
