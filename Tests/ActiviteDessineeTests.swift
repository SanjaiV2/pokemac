import Testing

@Suite("Activités dessinées")
struct ActiviteDessineeTests {
    private let codeur: Set<Pose> = [.face, .assise, .code1, .code2]
    private let lecteur: Set<Pose> = [.face, .assise, .lit1, .lit2, .frappe1, .frappe2]
    private let gamer: Set<Pose> = [.face, .assise, .joue1, .joue2, .frappe1, .frappe2]

    @Test func chacunTapeASaFaconSansEmojiClavier() throws {
        let codeur = try #require(ActiviteDessinee.pour(.taperClavier, disponibles: codeur))
        #expect(codeur.poses == [.code1, .code2] && codeur.objet == nil)
        let sansDessin = try #require(ActiviteDessinee.pour(.taperClavier, disponibles: [.face]))
        #expect(sansDessin.poses == nil && sansDessin.objet == .clavier)
    }

    @Test func leLecteurLitEtLaGamerJoueAvecLeursPropresPoses() throws {
        #expect(ActiviteDessinee.pour(.regarderPage, disponibles: lecteur) == ActiviteDessinee(poses: [.lit1, .lit2]))
        #expect(ActiviteDessinee.pour(.regarderPage, disponibles: gamer)?.objet == .loupe)
        #expect(ActiviteDessinee.pour(.manette, disponibles: gamer) == ActiviteDessinee(poses: [.joue1, .joue2]))
        #expect(ActiviteDessinee.pour(.manette, disponibles: lecteur)?.objet == .manette)
    }

    @Test func chacunDanseLitEtJoueASaFacon() throws {
        let perso: Set<Pose> = [.face, .danse1, .danse2, .peint1, .peint2, .livre1, .livre2, .jeu1, .jeu2]
        #expect(ActiviteDessinee.pour(.danser, disponibles: perso) == ActiviteDessinee(poses: [.danse1, .danse2]))
        #expect(ActiviteDessinee.pour(.peindre, disponibles: perso) == ActiviteDessinee(poses: [.peint1, .peint2]))
        #expect(ActiviteDessinee.pour(.regarderPage, disponibles: perso) == ActiviteDessinee(poses: [.livre1, .livre2]))
        #expect(ActiviteDessinee.pour(.manette, disponibles: perso) == ActiviteDessinee(poses: [.jeu1, .jeu2]))
        #expect(ActiviteDessinee.pour(.popcorn, disponibles: perso.union([.mange1, .mange2])) == ActiviteDessinee(poses: [.mange1, .mange2]))
        let ecrit = perso.union([.ecrit1, .ecrit2, .ecoute1, .ecoute2])
        #expect(ActiviteDessinee.pour(.ecrireLettre, disponibles: ecrit) == ActiviteDessinee(poses: [.ecrit1, .ecrit2]))
        #expect(ActiviteDessinee.pour(.lunettesCrayon, disponibles: ecrit) == ActiviteDessinee(poses: [.ecrit1, .ecrit2]))
        #expect(ActiviteDessinee.pour(.chut, disponibles: ecrit) == ActiviteDessinee(poses: [.ecoute1, .ecoute2]))
        // Le Lecteur garde sa lecture à lui, même avec un livre dessiné.
        #expect(ActiviteDessinee.pour(.regarderPage, disponibles: perso.union(lecteur))?.poses == [.lit1, .lit2])
    }

    @Test func lesAutresActivitesOntLeurObjet() {
        #expect(ActiviteDessinee.pour(.popcorn, disponibles: codeur) == ActiviteDessinee(poses: [.assise], objet: .popcorn))
        #expect(ActiviteDessinee.pour(.ecrireLettre, disponibles: lecteur)?.objet == .lettre)
        #expect(ActiviteDessinee.pour(.danser, disponibles: codeur)?.objet == .musique)
        #expect(ActiviteDessinee.pour(.chut, disponibles: codeur)?.objet == .casque)
        #expect(ActiviteDessinee.pour(.flanerie, disponibles: codeur) == nil)
    }

    @Test func lesPosesAlternent() {
        let lit = ActiviteDessinee(poses: [.lit1, .lit2], imagesParPose: 3)
        #expect((0..<7).map { lit.pose(image: $0) } == [.lit1, .lit1, .lit1, .lit2, .lit2, .lit2, .lit1])
        #expect(ActiviteDessinee(objet: .palette).pose(image: 4) == nil)
    }
}
