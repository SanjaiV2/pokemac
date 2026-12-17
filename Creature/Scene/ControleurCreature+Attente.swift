import AppKit

/// Ce qui est propre à chaque espèce quand elle ne fait rien (le Codeur tape, le Rêveur bâille,
/// le Lecteur lit, la gameuse joue), quand on code (chacune tape à sa façon) et l'atterrissage plané du phénix.
extension ControleurCreature {
    // MARK: - Animation d'attente

    /// Quelques fois par seconde : parfois, debout sans rien faire, elle joue son animation ;
    /// elle l'arrête dès qu'elle bouge, s'endort ou qu'on l'attrape.
    func suivreAnimationAttente(t: TimeInterval) {
        if let debut = debutAttente {
            let finie = t - debut >= (animationAttente?.duree ?? 0)
            if finie || !disponiblePourAttente { debutAttente = nil }
            return
        }
        guard let animation = animationAttente, t >= prochaineAnimationAttente else { return }
        prochaineAnimationAttente = t + Reglages.intervalleAnimationAttente
        guard disponiblePourAttente, comportement.destinationX == nil,
              Double.random(in: 0...1) < Reglages.chanceAnimationAttente
        else { return }
        debutAttente = t
        interaction.immobileJusqua = max(interaction.immobileJusqua, t + animation.duree)
    }

    /// Debout, éveillée, au sol, immobile, ni cachée, ni en train de récupérer son objet, ni fâchée.
    private var disponiblePourAttente: Bool {
        physique.estAuSol && !physique.enMarche && cerveau.sommeil == .eveillee && cachette == nil
            && chuteEvitee == nil && !boude && !interaction.enCourse
    }

    /// La pose de l'animation d'attente en cours (nil sinon) ; le Codeur fait monter des symboles de code.
    var poseAttente: Pose? {
        guard let debut = debutAttente, let pose = animationAttente?.pose(a: maintenant - debut) else { return nil }
        if pose == .code1 || pose == .code2 { semerSymboleCode() }
        if pose == .bricole2 { semerSymboles(["✦", "✧", "·"], intervalle: Reglages.intervalleEtincelles, hauteur: 0.4, taille: 8) }
        return pose
    }

    /// Près de la fenêtre active, l'activité à sa façon : elle tape au clavier (le chat piétine, le Lecteur
    /// tape sur son portable, le phénix picore), le Lecteur lit, la gameuse joue, elle s'assoit pour le popcorn.
    var poseActivite: Pose? {
        guard comportement.surObjectif, cerveau.sommeil == .eveillee, physique.estAuSol, !physique.enMarche,
              let pose = ActiviteDessinee.pour(cerveau.activite, disponibles: posesDisponibles)?
                  .pose(image: Int(maintenant * Reglages.imagesDeMarcheParSeconde))
        else { return nil }
        if cerveau.activite == .taperClavier { semerSymboleCode() }
        return pose
    }

    private func semerSymboleCode() {
        semerSymboles(["{ }", "</>", "01", ";", "( )", "=>", "#", "[ ]"], intervalle: Reglages.intervalleSymbolesCode)
    }

    /// Toutes les `intervalle` s au plus, un symbole de sa teinte monte près d'elle (à `hauteur` × sa taille).
    func semerSymboles(_ textes: [String], intervalle: TimeInterval, hauteur: CGFloat = 0.55, taille: CGFloat = 9) {
        let t = maintenant
        guard t >= prochainSymbole, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        prochainSymbole = t + intervalle
        let ici = CGPoint(x: physique.position.x + CGFloat.random(in: -14...14),
                          y: physique.position.y + Reglages.tailleCreature * hauteur)
        guard let local = fenetres.localement(ici) else { return }
        fixer(Apparence.symboleMontant(dans: fenetres.calque, a: local, couleur: apparence.teinte, textes: textes, taille: taille),
              a: ici)
    }

    /// Quand elle danse sur la musique, des notes s'envolent.
    func semerNotes() {
        guard cerveau.activite == .danser, comportement.surObjectif, cerveau.sommeil == .eveillee else { return }
        semerSymboles(["♪", "♫", "♬"], intervalle: Reglages.intervalleNotes, hauteur: 0.8, taille: 12)
    }

    // MARK: - Réactions

    /// Au sol et immobile : sonnée après une grosse chute (ou trop de lancers), contente après une caresse.
    var poseReaction: Pose? {
        guard physique.estAuSol, !physique.enMarche else { return nil }
        if comportement.estEtourdie { return .etourdie }
        return maintenant < contenteJusqua ? .content : nil
    }

    // MARK: - Le phénix plane

    /// En l'air, freiné : ailes ouvertes ; juste posé : ailes déployées (les autres, accroupis).
    var posePlaneur: Pose? {
        if physique.plane { return .plane }
        if physique.estAuSol, maintenant < atterritJusqua { return .atterrit }
        return nil
    }

    /// Il vient de se poser en planant : ailes déployées un instant et une gerbe de plumes.
    func seposerEnPlanant(t: TimeInterval) {
        atterritJusqua = t + Reglages.dureeAtterrissage
        interaction.immobileJusqua = max(interaction.immobileJusqua, atterritJusqua)
        guard let plume = imagePlume, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        for i in 0..<Reglages.plumesAtterrissage {
            let cote: CGFloat = i % 2 == 0 ? -1 : 1
            let ici = CGPoint(x: physique.position.x + cote * CGFloat.random(in: 8...26),
                              y: physique.position.y + CGFloat.random(in: 18...42))
            guard let local = fenetres.localement(ici) else { continue }
            fixer(Apparence.plume(dans: fenetres.calque, a: local, image: plume, sens: cote), a: ici)
        }
    }
}
