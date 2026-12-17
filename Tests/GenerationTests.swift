import Foundation
import GenerationImages
import Testing

@Suite("Génération des planches avec Gemini")
struct GenerationTests {
    @Test func laCleVientDeLEnvironnementAvantLeFichier() {
        #expect(lireCle(environnement: ["GEMINI_API_KEY": "env"], contenuEnv: "GEMINI_API_KEY=fichier") == "env")
        #expect(lireCle(environnement: [:], contenuEnv: "AUTRE=1\nGEMINI_API_KEY = \"fichier\"") == "fichier")
        #expect(lireCle(environnement: [:], contenuEnv: "GEMINI_API_KEY=") == nil)
        #expect(lireCle(environnement: [:], contenuEnv: nil) == nil)
    }

    @Test func laRequeteContientLePromptLesReglesEtLesImages() throws {
        let image = ImageJointe(typeMime: "image/png", octets: Data([1, 2, 3]))
        let corps = try corpsRequete(prompt: "2 frames: waving", images: [image], format: "16:9")
        let json = try #require(try JSONSerialization.jsonObject(with: corps) as? [String: Any])
        let parties = try #require(((json["contents"] as? [[String: Any]])?.first?["parts"]) as? [[String: Any]])
        let texte = try #require(parties.first?["text"] as? String)
        #expect(texte.hasPrefix("2 frames: waving"))
        #expect(texte.contains(reglesDeStyle))
        let jointe = try #require(parties.last?["inlineData"] as? [String: String])
        #expect(jointe == ["mimeType": "image/png", "data": Data([1, 2, 3]).base64EncodedString()])
        let config = try #require(json["generationConfig"] as? [String: Any])
        #expect((config["imageConfig"] as? [String: String])?["aspectRatio"] == "16:9")
    }

    @Test func unNouveauPersoNePrendQueLeStyle() throws {
        let corps = try corpsRequete(prompt: "a fox", images: [], format: "16:9", nouveauPersonnage: true)
        let texte = try #require(String(data: corps, encoding: .utf8))
        #expect(texte.contains("NOT the character of the attached image"))
        #expect(!texte.contains("Same character as the attached reference image"))
    }

    @Test func lImageDeLaReponseEstRelue() throws {
        let reponse = """
        {"candidates":[{"content":{"parts":[{"text":"Voici"},{"inlineData":{"mimeType":"image/png","data":"\(Data([9, 8]).base64EncodedString())"}}]}}]}
        """
        let image = try extraireImage(reponse: Data(reponse.utf8))
        #expect(image.typeMime == "image/png")
        #expect(image.octets == Data([9, 8]))
    }

    @Test func uneErreurOuUnRefusSontExpliques() {
        #expect(throws: ErreurGeneration.api("quota")) {
            try extraireImage(reponse: Data(#"{"error":{"message":"quota"}}"#.utf8))
        }
        #expect(throws: ErreurGeneration.pasDImage(texte: "Je ne peux pas")) {
            try extraireImage(reponse: Data(#"{"candidates":[{"content":{"parts":[{"text":"Je ne peux pas"}]}}]}"#.utf8))
        }
    }
}
