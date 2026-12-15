import CoreGraphics
import Foundation
import Testing

@Suite("Physique")
struct PhysiqueTests {
    let ecran = EcranMonde(
        index: 0,
        cadre: CGRect(x: 0, y: 0, width: 1600, height: 1000),
        zoneUtile: CGRect(x: 0, y: 70, width: 1600, height: 900),
        encoche: nil
    )
    let fenetre = FenetreMonde(id: 1, pid: 10, cadre: CGRect(x: 200, y: 300, width: 600, height: 300))

    /// Fait avancer la physique pendant une durée, image par image (60 images/s).
    func simuler(_ physique: inout MoteurPhysique, carte: CarteMonde, duree: TimeInterval) -> [EvenementCorps] {
        var tous: [EvenementCorps] = []
        for _ in 0..<Int(duree * 60) { tous += physique.avancer(dt: 1.0 / 60, carte: carte) }
        return tous
    }

    func poseeSurLaFenetre(_ carte: CarteMonde) -> MoteurPhysique {
        var physique = MoteurPhysique(position: CGPoint(x: 500, y: 650))
        physique.tomber()
        _ = simuler(&physique, carte: carte, duree: 1)
        return physique
    }

    @Test func elleTombeEtSePoseSurLaFenetre() {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [fenetre])
        let physique = poseeSurLaFenetre(carte)
        #expect(physique.estAuSol)
        #expect(physique.position.y == 600)
        #expect(physique.support?.genre == .fenetre(id: 1))
    }

    @Test func elleMarcheA40PointsParSeconde() {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [fenetre])
        var physique = poseeSurLaFenetre(carte)
        physique.direction = 1
        physique.enMarche = true
        _ = simuler(&physique, carte: carte, duree: 1)
        #expect(abs(physique.position.x - 540) < 1)
    }

    @Test func elleSArreteAuBoutDeLaPlateforme() {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [fenetre])
        var physique = poseeSurLaFenetre(carte)
        physique.enMarche = true
        let evenements = simuler(&physique, carte: carte, duree: 10)
        #expect(evenements.contains(.boutDePlateforme))
        #expect(physique.position.x <= 800)
        #expect(physique.estAuSol)
    }

    @Test func fenetreFermeeElleTombeSurLeDock() {
        var physique = poseeSurLaFenetre(CarteMonde(ecrans: [ecran], fenetres: [fenetre]))
        let sansFenetre = CarteMonde(ecrans: [ecran], fenetres: [])
        let evenements = simuler(&physique, carte: sansFenetre, duree: 2)
        #expect(evenements.first == .quitteLeSol)
        #expect(evenements.contains(.atterri(hauteurChute: 530)))
        #expect(physique.position.y == 70)
    }

    @Test func fenetreDeplaceeElleEstEmbarquee() {
        var physique = poseeSurLaFenetre(CarteMonde(ecrans: [ecran], fenetres: [fenetre]))
        let deplacee = FenetreMonde(id: 1, pid: 10, cadre: fenetre.cadre.offsetBy(dx: 30, dy: 20))
        let evenements = physique.avancer(dt: 1.0 / 60, carte: CarteMonde(ecrans: [ecran], fenetres: [deplacee]))
        #expect(evenements.contains(.embarquee))
        #expect(physique.position == CGPoint(x: 530, y: 620))
    }

    @Test func secousseForteElleLachePrise() {
        var physique = poseeSurLaFenetre(CarteMonde(ecrans: [ecran], fenetres: [fenetre]))
        var evenements: [EvenementCorps] = []
        for i in 1...60 {
            let decalage: CGFloat = i % 2 == 0 ? 60 : -60
            let secouee = FenetreMonde(id: 1, pid: 10, cadre: fenetre.cadre.offsetBy(dx: decalage, dy: 0))
            evenements += physique.avancer(dt: 1.0 / 60, carte: CarteMonde(ecrans: [ecran], fenetres: [secouee]))
            if evenements.contains(.lachePrise) { break }
        }
        #expect(evenements.contains(.lachePrise))
        #expect(physique.mode == .enLAir)
    }

    @Test func leSautArriveSurLaCible() {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [fenetre])
        var physique = MoteurPhysique(position: CGPoint(x: 900, y: 70))
        physique.tomber()
        _ = simuler(&physique, carte: carte, duree: 0.2)
        physique.sauter(vers: CGPoint(x: 760, y: 600))
        _ = simuler(&physique, carte: carte, duree: 2)
        #expect(physique.support?.genre == .fenetre(id: 1))
        #expect(abs(physique.position.x - 760) < 10)
    }

    @Test func uneGrandeChuteEtourdit() {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [])
        var physique = MoteurPhysique(position: CGPoint(x: 500, y: 900))
        var comportement = Comportement(hasard: Hasard(graine: 1))
        physique.tomber()
        var signaux: [SignalCorps] = []
        for _ in 0..<120 {
            let evenements = physique.avancer(dt: 1.0 / 60, carte: carte)
            signaux += comportement.decider(dt: 1.0 / 60, physique: &physique, carte: carte, evenements: evenements)
        }
        #expect(signaux.contains(.etourdie))
    }

    @Test func ecranDebrancheElleRevientSurLEcranRestant() {
        let second = EcranMonde(index: 1, cadre: CGRect(x: 1600, y: 0, width: 1000, height: 1000),
                                zoneUtile: CGRect(x: 1600, y: 0, width: 1000, height: 975), encoche: nil)
        var physique = MoteurPhysique(position: CGPoint(x: 2100, y: 300))
        physique.tomber()
        _ = simuler(&physique, carte: CarteMonde(ecrans: [ecran, second], fenetres: []), duree: 1)
        #expect(physique.support?.genre == .sol(ecran: 1))
        _ = simuler(&physique, carte: CarteMonde(ecrans: [ecran], fenetres: []), duree: 2)
        #expect(physique.support?.genre == .sol(ecran: 0))
        #expect(physique.position.x <= 1600)
    }

    @Test func elleMarcheDUnEcranALAutre() {
        let second = EcranMonde(index: 1, cadre: CGRect(x: 1600, y: 0, width: 1000, height: 1000),
                                zoneUtile: CGRect(x: 1600, y: 70, width: 1000, height: 905), encoche: nil)
        let carte = CarteMonde(ecrans: [ecran, second], fenetres: [])
        var physique = MoteurPhysique(position: CGPoint(x: 1590, y: 70))
        physique.tomber()
        _ = simuler(&physique, carte: carte, duree: 0.1)
        physique.direction = 1
        physique.enMarche = true
        _ = simuler(&physique, carte: carte, duree: 1)
        #expect(physique.support?.genre == .sol(ecran: 1))
    }

    @Test func immobileElleQuitteLaZoneDesBoutons() {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [fenetre])
        var physique = MoteurPhysique(position: CGPoint(x: 220, y: 650))
        physique.tomber()
        var comportement = Comportement(hasard: Hasard(graine: 1))
        comportement.immobile = true
        for _ in 0..<(5 * 60) {
            let evenements = physique.avancer(dt: 1.0 / 60, carte: carte)
            _ = comportement.decider(dt: 1.0 / 60, physique: &physique, carte: carte, evenements: evenements)
        }
        #expect(physique.position.x >= 280)
        #expect(!physique.enMarche)
    }

    @Test func elleRejointLaFenetreActive() {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [fenetre])
        var physique = MoteurPhysique(position: CGPoint(x: 1300, y: 70))
        physique.tomber()
        _ = simuler(&physique, carte: carte, duree: 0.5)
        var comportement = Comportement(hasard: Hasard(graine: 1))
        comportement.objectif = .fenetre(id: 1)
        for _ in 0..<(15 * 60) {
            let evenements = physique.avancer(dt: 1.0 / 60, carte: carte)
            _ = comportement.decider(dt: 1.0 / 60, physique: &physique, carte: carte, evenements: evenements)
        }
        #expect(physique.support?.genre == .fenetre(id: 1))
        #expect(comportement.surObjectif)
    }

    // MARK: - Le phénix plane

    /// Le chute du phénix depuis le haut de l'écran (sol à 70) : événements et images où il planait.
    func chutePlanee() -> (evenements: [EvenementCorps], plane: [CGFloat], duree: TimeInterval) {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [])
        var physique = MoteurPhysique(position: CGPoint(x: 500, y: 950))
        physique.vitesseMaxChute = Reglages.vitesseMaxPlane
        physique.tomber()
        var evenements: [EvenementCorps] = []
        var plane: [CGFloat] = []
        var images = 0
        while !physique.estAuSol, images < 600 {
            evenements += physique.avancer(dt: 1.0 / 60, carte: carte)
            if physique.plane { plane.append(physique.position.y) }
            images += 1
        }
        return (evenements, plane, Double(images) / 60)
    }

    @Test func loinDuSolLePhenixTombeNormalement() {
        let chute = chutePlanee()
        #expect(chute.plane.allSatisfy { $0 - 70 <= Reglages.hauteurPlane })
        #expect(!chute.plane.isEmpty)
        // Presque aussi vite qu'une chute libre (≈ 1 s pour 880 points).
        #expect(chute.duree < 1.4)
    }

    @Test func ilSePoseDoucementSansEtreEtourdi() throws {
        let chute = chutePlanee()
        let hauteur = try #require(chute.evenements.compactMap { if case .atterri(let h) = $0 { h } else { nil } }.first)
        #expect(hauteur < 40)
    }

    @Test func sansVitesseMaxIlTombeNormalement() {
        let carte = CarteMonde(ecrans: [ecran], fenetres: [])
        var physique = MoteurPhysique(position: CGPoint(x: 500, y: 950))
        physique.tomber()
        let evenements = simuler(&physique, carte: carte, duree: 2)
        let hauteur = evenements.compactMap { if case .atterri(let h) = $0 { h } else { nil } }.first
        #expect((hauteur ?? 0) > 800)
    }
}
