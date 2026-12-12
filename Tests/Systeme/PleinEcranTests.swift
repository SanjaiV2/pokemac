import CoreGraphics
import Testing

/// Cadres relevés sur un vrai écran à encoche de 1470 × 956 points.
@Suite("Détection du plein écran")
struct PleinEcranTests {
    typealias Fenetre = DetectionPleinEcran.Fenetre

    let ecran = CGRect(x: 0, y: 0, width: 1470, height: 956)
    let sousEncoche = CGRect(x: 0, y: 33, width: 1470, height: 923)
    /// La barre des menus de l'app en plein écran, transparente tant que la souris n'est pas en haut.
    let barre = Fenetre(cadre: CGRect(x: 0, y: 0, width: 1470, height: 33), niveau: 26, visible: false)

    func detecte(_ fenetres: [Fenetre], ecrans: [CGRect]? = nil) -> Bool {
        DetectionPleinEcran.estPleinEcran(fenetres: fenetres, ecrans: ecrans ?? [ecran])
    }

    @Test func fenetreQuiCouvreToutLEcran() {
        #expect(detecte([Fenetre(cadre: ecran)]))
    }

    @Test func pleinEcranSousLEncoche() {
        let barreDeTitre = Fenetre(cadre: CGRect(x: 0, y: 33, width: 1470, height: 32), visible: false)
        #expect(detecte([barre, barreDeTitre, Fenetre(cadre: sousEncoche)]))
    }

    @Test func fenetreAgrandieNEstPasEnPleinEcran() {
        // Dock masqué : même cadre qu'en plein écran, mais sans barre des menus à elle.
        #expect(!detecte([Fenetre(cadre: sousEncoche)]))
    }

    @Test func fenetreNormaleOuTransparente() {
        #expect(!detecte([]))
        #expect(!detecte([Fenetre(cadre: CGRect(x: 146, y: 71, width: 656, height: 422))]))
        #expect(!detecte([Fenetre(cadre: ecran, visible: false)]))
        #expect(!detecte([barre]))
    }

    @Test func barreEtFenetreSurDeuxEcransDifferents() {
        let second = CGRect(x: 1470, y: 0, width: 1920, height: 1080)
        let barreDuSecond = Fenetre(cadre: CGRect(x: 1470, y: 0, width: 1920, height: 33), niveau: 26, visible: false)
        #expect(!detecte([barreDuSecond, Fenetre(cadre: sousEncoche)], ecrans: [ecran, second]))
        #expect(detecte([Fenetre(cadre: second)], ecrans: [ecran, second]))
    }
}
