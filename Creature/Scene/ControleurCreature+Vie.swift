import AppKit

/// Ce qui la rend vivante à chaque image (regard, pas) et ses rares visites dans les coins secrets.
extension ControleurCreature {
    /// À chaque image : le regard suit la souris si elle est proche, sinon elle regarde devant elle ;
    /// avec des dessins, la pose suit l'état (l'image ne change que si la pose ou le sens change).
    func animer() {
        let souris = NSEvent.mouseLocation
        let yeux = CGPoint(x: physique.position.x, y: physique.position.y + Reglages.tailleCreature * 0.6)
        let vers = CGVector(dx: souris.x - yeux.x, dy: souris.y - yeux.y)
        let proche = hypot(vers.dx, vers.dy) < Reglages.distanceRegard
        apparence.regarder(proche ? vers : CGVector(dx: physique.direction, dy: 0))
        apparence.marcher(passage != nil || (cachette == nil && physique.estAuSol && physique.enMarche))
        if apparence.aUnePlanche {
            let pose = poseChuteEvitee ?? posePlaneur ?? posePassage ?? poseReaction ?? poseAttente ?? poseActivite
                ?? Pose.choisir(mode: physique.mode, enMarche: physique.enMarche, sommeil: cerveau.sommeil,
                                suspendue: cachette != nil && cachette?.plateforme == nil,
                                image: Int(maintenant * Reglages.imagesDeMarcheParSeconde))
            apparence.montrer(pose, versLaDroite: physique.direction >= 0)
        }
    }

    /// Quelques fois par seconde : respiration, clignements, danse, et parfois un coin secret.
    func vivre(t: TimeInterval) {
        apparence.vivre(t: t, auRepos: !physique.enMarche)
        apparence.danser(cerveau.activite == .danser && comportement.surObjectif && cerveau.sommeil == .eveillee)
        semerNotes()
        chercherCoinSecret(t: t)
        suivreAnimationAttente(t: t)
    }

    // MARK: - Coins secrets

    /// Vrai tant qu'elle est dans un coin secret : la physique est alors en pause.
    func resterCachee(t: TimeInterval) -> Bool {
        guard cachette != nil else { return false }
        if physique.mode == .tenue || t >= finCachette || cerveau.sommeil > .eveillee {
            quitterCachette()
            return false
        }
        return true
    }

    private func chercherCoinSecret(t: TimeInterval) {
        guard t >= prochainCoinSecret else { return }
        prochainCoinSecret = t + Reglages.intervalleCoinSecret
        guard cachette == nil, physique.estAuSol, comportement.objectif == nil, comportement.destinationX == nil,
              cerveau.sommeil == .eveillee, !boude, !interaction.enCourse,
              [.normale, .ennuyee].contains(cerveau.humeur),
              Double.random(in: 0...1) < Reglages.chanceCoinSecret
        else { return }
        let ecran = monde.carte.ecran(contenant: physique.position)?.index ?? 0
        guard let coin = CoinsSecrets.possibles(carte: monde.carte, ecran: ecran).randomElement() else { return }
        entrer(dans: coin, t: t)
    }

    func entrer(dans coin: Cachette, t: TimeInterval) {
        let depart = physique.position
        let fumeeAuDepart = apparence.position
        physique.percher(a: coin.pieds)
        cachette = coin
        finCachette = t + Double.random(in: Reglages.dureeCoinSecretMin...Reglages.dureeCoinSecretMax)
        placer()
        // Pas de faille d'arrivée : elle dépasserait sur la fenêtre derrière laquelle elle se cache.
        effetTeleportation(depart: depart, fumeeAuDepart: fumeeAuDepart, sansArrivee: true)
        let gauche = coin.pieds.x - Reglages.tailleCreature / 2
        apparence.montrerSeulement(xMin: coin.visibleXMin.map { $0 - gauche }, xMax: coin.visibleXMax.map { $0 - gauche })
        Son.pop.jouer()
    }

    func quitterCachette() {
        guard let coin = cachette else { return }
        cachette = nil
        apparence.montrerSeulement(xMin: nil, xMax: nil)
        guard physique.mode != .tenue else { return }
        if let plateforme = coin.plateforme {
            physique.teleporter(sur: plateforme, x: coin.pieds.x)
        } else {
            // Elle se hisse au bas de la barre de menu et se laisse tomber sur ce qu'il y a dessous.
            let haut = monde.carte.ecran(contenant: coin.pieds)?.basBarreMenu ?? coin.pieds.y
            physique.percher(a: CGPoint(x: coin.pieds.x, y: haut))
            physique.tomber()
        }
    }
}
