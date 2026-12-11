import CoreGraphics
import Foundation
import Testing

/// Créature emportée hors de l'écran par le glissement d'un espace plein écran (retour au Bureau).
@Suite("Hors écran")
struct HorsEcranTests {
    let ecran = EcranMonde(
        index: 0,
        cadre: CGRect(x: 0, y: 0, width: 1470, height: 956),
        zoneUtile: CGRect(x: 0, y: 70, width: 1470, height: 853),
        encoche: nil
    )
    let taille = CGSize(width: Reglages.tailleCreature * Reglages.facteurLargeurZone,
                        height: Reglages.tailleCreature * Reglages.facteurHauteurZone)

    /// Un Terminal en plein écran, décalé de `x` (pendant l'animation de changement d'espace).
    func pleinEcran(x: CGFloat) -> FenetreMonde {
        FenetreMonde(id: 7, pid: 42, cadre: CGRect(x: x, y: 0, width: 1470, height: 923))
    }

    @Test func surLEcranLaZoneNeChangePas() {
        let pieds = CGPoint(x: 700, y: 70)
        let origine = CarteMonde.origineZone(pieds: pieds, taille: taille, ecrans: [ecran.cadre])
        #expect(origine == CGPoint(x: (700 - taille.width / 2).rounded(), y: (70 - taille.height / 3).rounded()))
    }

    @Test(arguments: [CGPoint(x: 2900, y: 923), CGPoint(x: -1500, y: 923), CGPoint(x: 700, y: -3000)])
    func horsEcranLaZoneGardeUnMorceauSurLEcran(pieds: CGPoint) {
        let origine = CarteMonde.origineZone(pieds: pieds, taille: taille, ecrans: [ecran.cadre])
        let morceau = CGRect(origin: origine, size: taille).intersection(ecran.cadre)
        #expect(morceau.width >= Reglages.tailleCreature)
        #expect(morceau.height >= Reglages.tailleCreature)
    }

    /// Le cas réel : posée sur le Terminal plein écran, emportée par son glissement, puis la
    /// fenêtre disparaît. L'horloge ne bat que si la zone touche un écran (comme CADisplayLink).
    @Test func emporteeParLeGlissementElleRevientSurLEcran() {
        var physique = MoteurPhysique(position: CGPoint(x: 1300, y: 940))
        physique.tomber()
        var comportement = Comportement(hasard: Hasard(graine: 1))
        comportement.immobile = true
        var zone = CGRect(origin: CarteMonde.origineZone(pieds: physique.position, taille: taille,
                                                         ecrans: [ecran.cadre]), size: taille)
        let dt = 1.0 / 60
        var imagesJouees = 0

        func image(_ carte: CarteMonde) {
            guard zone.intersects(ecran.cadre) else { return }  // plus d'images : figée
            imagesJouees += 1
            let evenements = physique.avancer(dt: dt, carte: carte)
            _ = comportement.decider(dt: dt, physique: &physique, carte: carte, evenements: evenements)
            // Comme GestionnaireFenetres.placer : recentrer quand elle approche du bord.
            let marge = Reglages.tailleCreature * Reglages.margeZone
            let local = CGPoint(x: physique.position.x - zone.minX, y: physique.position.y - zone.minY)
            if local.x < marge || local.x > taille.width - marge
                || local.y < Reglages.margeBasFenetre || local.y > taille.height - marge * 1.5 {
                zone.origin = CarteMonde.origineZone(pieds: physique.position, taille: taille, ecrans: [ecran.cadre])
            }
        }

        for _ in 0..<60 { image(CarteMonde(ecrans: [ecran], fenetres: [pleinEcran(x: 0)])) }
        #expect(physique.support?.genre == .fenetre(id: 7))

        // Glissement de l'espace : entre deux lectures, la fenêtre saute de plusieurs centaines de
        // points vers la droite (relevé réel : 429 → 738 → 1052…), puis n'est plus listée.
        for x in [300, 1052, 1534] as [CGFloat] { image(CarteMonde(ecrans: [ecran], fenetres: [pleinEcran(x: x)])) }
        let sansFenetre = CarteMonde(ecrans: [ecran], fenetres: [])
        let avant = imagesJouees
        for _ in 0..<Int((Reglages.delaiTeleportation + 3) / dt) { image(sansFenetre) }

        #expect(imagesJouees - avant > 60, "l'horloge doit continuer à battre")
        #expect(ecran.cadre.contains(CGPoint(x: physique.position.x, y: physique.position.y + 1)))
        #expect(physique.estAuSol)
    }
}
