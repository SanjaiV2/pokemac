import AppKit

/// Ce que les gestes ont déclenché et qui dure un moment.
struct EtatInteraction {
    /// La couleur grise affichée (suit la bouderie du cerveau).
    var grisee = false
    var immobileJusqua: TimeInterval = 0
    var prochainBond: TimeInterval = 0
    var enCourse = false
}

/// Les gestes de la souris : chaque interaction = un son + une animation, tout de suite (règle d'or n° 7).
extension ControleurCreature {
    var boude: Bool { cerveau.boude(a: maintenant) }

    /// À chaque image : la souris, la capture des clics, la chasse, la créature tenue.
    func suivreLaSouris(t: TimeInterval) {
        let souris = NSEvent.mouseLocation
        let bouton = NSEvent.pressedMouseButtons != 0

        if physique.mode == .tenue {
            physique.suivre(CGPoint(x: souris.x, y: souris.y - Reglages.tailleCreature - 2))
        }

        // Pendant la téléportation ou le respawn, elle est (en partie) invisible : on ne peut pas l'attraper.
        let attrapable = chuteEvitee == nil && passage == nil ? cadreCreature : .null
        let fichier = suivreGlisser(souris: souris, bouton: bouton)
        let detectes = fichier ? [] : gestes.observer(souris: souris, boutonAppuye: bouton, creature: attrapable,
                                       enLAir: physique.mode == .enLAir, temps: t)
        if !fichier { fenetres.capter(gestes.capte) }
        detectes.forEach { traiter($0, souris: souris, t: t) }

        let boudeuse = cerveau.boude(a: t)
        if boudeuse != interaction.grisee {
            interaction.grisee = boudeuse
            apparence.griser(boudeuse)
        }

        if gestes.enChasse, !boude {
            chasser(souris: souris, t: t)
        } else if interaction.enCourse, comportement.destinationX == nil {
            interaction.enCourse = false
        }
        physique.facteurVitesse = interaction.enCourse ? Reglages.facteurCourse : cerveau.facteurVitesse
        comportement.immobile = boude || t < interaction.immobileJusqua || doitResterSurPlace
    }

    /// Les clics captés par la fenêtre de scène.
    func souris(_ evenement: EvenementSouris) {
        let t = maintenant
        let point = NSEvent.mouseLocation
        let detectes: [Geste]
        switch evenement {
        case .appui(let nombre): detectes = gestes.appuyer(nombreDeClics: nombre, point: point, temps: t)
        case .glisse: detectes = gestes.glisser(point: point, temps: t)
        case .relache: detectes = gestes.relacher(point: point, temps: t)
        case .clicDroit: detectes = gestes.clicDroit()
        }
        detectes.forEach { traiter($0, souris: point, t: t) }
    }

    private func traiter(_ geste: Geste, souris: CGPoint, t: TimeInterval) {
        let x = physique.position.x
        switch geste {
        case .survolLong:
            // « Ne gêne jamais » : si tu restes sur elle, elle se pousse.
            guard !boude, physique.estAuSol else { return }
            comportement.destinationX = x + (souris.x < x ? 1 : -1) * Reglages.distanceSePousser

        case .clic:
            if facteur.clicSurElle() {
                apparence.sursaut()
            } else if let reaction = cerveau.interaction(.clic, a: t) {
                jouer(reaction)
            } else if boude {
                apparence.trembler()
                Son.boude.jouer()
            } else {
                apparence.sursaut()
                apparence.bulle("!", duree: 0.6)
                Son.pop.jouer()
            }

        case .clicsRapides:
            _ = cerveau.interaction(.clicsRapides, a: t)
            apparence.bulle("💢")
            Son.boude.jouer()
            comportement.destinationX = x + (souris.x < x ? 1 : -1) * 2 * Reglages.distanceSePousser

        case .doubleClic:
            apparence.sursaut()
            Son.tink.jouer()
            surDemande?(.ouvrirFiche(x: x, y: physique.position.y + Reglages.tailleCreature))

        case .clicDroit:
            Son.tink.jouer()
            surDemande?(.ouvrirMenu(x: souris.x, y: souris.y))

        case .attrape:
            _ = cerveau.interaction(.attrape, a: t)
            finirChuteEvitee()
            physique.attraper()
            comportement.destinationX = nil
            apparence.gigoter(true)
            apparence.bulle("!", duree: 0.6)
            Son.tink.jouer()

        case .lache:
            apparence.gigoter(false)
            if !eviterLaChute(vitesse: .zero) { physique.tomber() }

        case .lance(let vitesse):
            apparence.gigoter(false)
            if !eviterLaChute(vitesse: vitesse) { physique.lancer(vitesse: vitesse) }
            _ = cerveau.interaction(.lancer, a: t)
            Son.cri.jouer()

        case .lancersRepetes:
            _ = cerveau.interaction(.lancersRepetes, a: t)
            comportement.etourdir(duree: Reglages.dureeTournis)
            apparence.montrerEtoiles(true)
            apparence.bulle("💫")

        case .caresse:
            _ = cerveau.interaction(.caresse, a: t)
            surCaresse?()
            interaction.immobileJusqua = t + 2
            contenteJusqua = t + Reglages.dureePoseContente
            apparence.envol("♥")
            Son.ronron.jouer()

        case .chasse:
            apparence.bulle("!", duree: 0.6)
            Son.tink.jouer()

        case .curseurAttrape:
            interaction.enCourse = false
            comportement.destinationX = nil
            interaction.immobileJusqua = t + 3
            apparence.bulle("✨")
            Son.joie.jouer()

        case .sEcarter(let direction):
            guard physique.estAuSol else { return }
            interaction.enCourse = true
            comportement.destinationX = x + direction * Reglages.distanceEcart
        }
    }

    /// Elle chasse le curseur comme un chat : elle court dessous et bondit s'il est juste au-dessus.
    private func chasser(souris: CGPoint, t: TimeInterval) {
        guard physique.estAuSol, let support = physique.support else { return }
        interaction.enCourse = true
        comportement.destinationX = min(max(souris.x, support.xMin), support.xMax)
        let dy = souris.y - physique.position.y
        if abs(souris.x - physique.position.x) < 40, dy > 30, dy < Reglages.porteeSaut, t >= interaction.prochainBond {
            interaction.prochainBond = t + 1
            if comportement.bondir(vers: souris, physique: &physique) { Son.pop.jouer() }
        }
    }
}
