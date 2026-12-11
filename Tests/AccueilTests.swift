import Foundation
import Testing

@Suite("Accueil")
struct AccueilTests {
    @Test func troisPrenomsDifferents() {
        var hasard = Hasard(graine: 3)
        let noms = Naissance.suggestions(hasard: &hasard)
        #expect(noms.count == 3)
        #expect(Set(noms).count == 3)
    }

    @Test func brillanteEnvironUneFoisSur50() {
        var hasard = Hasard(graine: 7)
        let brillantes = (0..<50_000).filter { _ in Naissance.tirerBrillante(hasard: &hasard) }.count
        #expect(brillantes > 800 && brillantes < 1200)
    }

    @Test func nomNettoyeEtNomVideRefuse() {
        #expect(Naissance.nomValide("  Pépin ") == "Pépin")
        #expect(Naissance.nomValide("   ") == nil)
        #expect(Naissance.nomValide(String(repeating: "a", count: 40))?.count == Reglages.longueurMaxNom)
    }

    @Test func leProfilSeGardeEtSeRelit() throws {
        let profil = Naissance.profil(espece: .reveur, nom: "Moka", teinte: .violet, brillante: true,
                                      le: Date(timeIntervalSince1970: 1_800_000_000))
        let donnees = try JSONEncoder().encode(StockageProvisoire.Sauvegarde(profil))
        let relu = try JSONDecoder().decode(StockageProvisoire.Sauvegarde.self, from: donnees).profil
        #expect(relu == profil)
        #expect(relu?.stade == .bebe)
    }

    @Test func sixEspecesEtHuitTeintes() {
        #expect(Espece.allCases.count == 6)
        #expect(Couleur.Teinte.allCases.count == 8)
    }
}
