import Foundation
import Testing

@Suite("Cadence : travailler seulement quand il se passe quelque chose")
struct CadenceTests {
    @Test func imagesSelonLActivite() {
        #expect(Cadence.images(saute: true, bouge: true, sourisProche: false, dort: false) == Reglages.imagesParSeconde)
        #expect(Cadence.images(saute: false, bouge: true, sourisProche: false, dort: false) == Reglages.imagesParSecondeCalme)
        #expect(Cadence.images(saute: false, bouge: false, sourisProche: false, dort: false) == Reglages.imagesParSecondeRepos)
        #expect(Cadence.images(saute: false, bouge: false, sourisProche: false, dort: true) == Reglages.imagesParSecondeSommeil)
    }

    /// Règle d'or n° 7 : une interaction répond en moins de 100 ms, même quand elle dort.
    @Test func laSourisLaReveilleAussitot() {
        #expect(Cadence.images(saute: false, bouge: false, sourisProche: true, dort: true) == Reglages.imagesParSecondeCalme)
        #expect(1 / Double(Reglages.imagesParSecondeSommeil) <= 0.1)
    }

    @Test func leTempsPasseAuBonRythme() {
        for images in [Reglages.imagesParSeconde, Reglages.imagesParSecondeCalme, Reglages.imagesParSecondeRepos, Reglages.imagesParSecondeSommeil] {
            #expect(Cadence.etapeMax(images: images) >= 1 / Double(images))
        }
    }

    @Test func fenetresLuesMoinsSouventQuandRienNeBouge() {
        #expect(Cadence.lecturesFenetres(calmeDepuis: 0) == Reglages.lecturesFenetresParSeconde)
        #expect(Cadence.lecturesFenetres(calmeDepuis: Reglages.delaiFenetresCalmes) == Reglages.lecturesFenetresCalmes)
    }

    @Test func relevesArretesTantQueLEcranEstFerme() {
        var ecran = EcranFerme()
        #expect(ecran.recevoir(.verrouillage) == true)
        #expect(ecran.recevoir(.veille) == nil)
        #expect(ecran.recevoir(.reveil) == nil)   // réveillé, mais encore verrouillé
        #expect(ecran.recevoir(.deverrouillage) == false)
        #expect(ecran.recevoir(.deverrouillage) == nil)
    }

    @Test func signalDeVieSelonLesAmis() {
        func ami(_ presence: Presence) -> Ami {
            Ami(id: UUID(), pseudo: "Sanjai", creature: CreatureAmie(nom: "Pixel", espece: .reveur, couleur: Couleur(teinte: .violet, brillante: false),
                                                                     stade: .jeune, objetsPortes: []),
                presence: presence, statut: nil, vuLe: Date())
        }
        typealias R = ReglagesReseau
        #expect(ServiceSocial.prochainBattement(echecs: 0, presence: .enLigne, amis: [ami(.enLigne)]) == R.battementProche)
        #expect(ServiceSocial.prochainBattement(echecs: 0, presence: .absent, amis: [ami(.enLigne)]) == R.battementCalme)
        #expect(ServiceSocial.prochainBattement(echecs: 0, presence: .enLigne, amis: [ami(.nePasDeranger)]) == R.battementCalme)
        #expect(ServiceSocial.prochainBattement(echecs: 0, presence: .enLigne, amis: [ami(.horsLigne)]) == R.battementSeul)
        #expect(ServiceSocial.prochainBattement(echecs: 0, presence: .enLigne, amis: []) == R.battementSeul)
        #expect(ServiceSocial.prochainBattement(echecs: 9, presence: .enLigne, amis: []) == R.battementMaxEnPanne)
        // Même avec une réponse très lente, on reste sous les 45 s du serveur.
        #expect(R.battementSeul + R.delaiReponse < 45)
    }
}
