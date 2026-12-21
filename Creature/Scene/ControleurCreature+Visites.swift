import AppKit
import QuartzCore

/// Sa course jusqu'au bord de l'écran, ou son retour par le bord.
struct Passage {
    enum Sens { case sortie, retour }
    let sens: Sens
    let depart: CGPoint
    let arrivee: CGFloat
    let sol: Plateforme
    /// Compté depuis la première image jouée (elle peut être en pause entre-temps).
    var debut: TimeInterval?
    let apres: () -> Void

    var duree: TimeInterval { abs(arrivee - depart.x) / ReglagesVisites.vitesseCourse }
}

/// Ce que les amis, les rappels et la météo changent pour elle.
extension ControleurCreature {
    // MARK: - Porte d'entrée (B → A)

    func recevoir(_ evenement: EvenementSocial) {
        facteur.recevoir(evenement)
    }

    /// Un ami arrive, un mot est là : un petit bond et de bonne humeur.
    func saluer() {
        guard !estCachee else { return }
        cerveau.exciter(a: maintenant)
        apparence.sursaut()
        Son.pop.jouer()
    }

    // MARK: - Partir et revenir

    /// Elle prend sa sacoche et court jusqu'au bord de l'écran. Faux si elle ne peut pas (tenue, en chute…).
    func partirLivrer(avecSacoche: Bool = true, raison: RaisonAbsence = .livraison) -> Bool {
        guard physique.mode != .tenue, chuteEvitee == nil, passage == nil,
              let ecran = monde.carte.ecran(contenant: physique.position) ?? monde.carte.ecrans.first,
              let sol = monde.carte.sol(ecran: ecran.index) else { return false }
        quitterCachette()
        debutAttente = nil
        apparence.tenue.sacoche = avecSacoche
        let versLaGauche = physique.position.x - ecran.cadre.minX < ecran.cadre.maxX - physique.position.x
        let bord = versLaGauche ? ecran.cadre.minX : ecran.cadre.maxX
        var depart = physique.position
        let surLeSol = physique.estAuSol && physique.support?.genre == sol.genre
        if !surLeSol || abs(bord - depart.x) > ReglagesVisites.elanSortie {
            let avant = depart
            depart = CGPoint(x: bord + (versLaGauche ? 1 : -1) * ReglagesVisites.elanSortie, y: sol.y)
            physique.percher(a: depart)
            placer()
            effetTeleportation(depart: avant)
        }
        Son.tink.jouer()
        passage = Passage(sens: .sortie, depart: depart, arrivee: bord + (versLaGauche ? -1 : 1) * Reglages.tailleCreature,
                          sol: sol, apres: { [weak self] in
            // La visite a pu finir pendant sa course : elle ne disparaît plus.
            guard let self, raison != .visite || self.enVisite else { return }
            self.cacher(raison, sansFondu: true)
        })
        return true
    }

    /// Le Mac a dormi longtemps : elle n'est pas là, elle voyage.
    func partirEnVoyage() {
        apparence.tenue.sacoche = true
        cacher(.voyage, sansFondu: true)
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(ReglagesVisites.voyageSansNouvelle))
            self?.revenir(.voyage) {}
        }
    }

    /// Elle rentre par le bord de l'écran le plus proche de l'endroit où elle était.
    func revenir(_ raison: RaisonAbsence, apres: @escaping () -> Void) {
        guard absences.contains(raison) else { return }
        monde.lire(forcer: true)
        guard let ecran = monde.carte.ecran(contenant: physique.position) ?? monde.carte.ecrans.first,
              let sol = monde.carte.sol(ecran: ecran.index) else {
            reapparaitre(raison)
            return apres()
        }
        let parLaGauche = physique.position.x < ecran.cadre.midX
        let bord = parLaGauche ? ecran.cadre.minX : ecran.cadre.maxX
        let sens: CGFloat = parLaGauche ? 1 : -1
        let depart = CGPoint(x: bord - sens * Reglages.tailleCreature, y: sol.y)
        physique.percher(a: depart)
        passage = Passage(sens: .retour, depart: depart, arrivee: bord + sens * ReglagesVisites.elanSortie * 0.7, sol: sol, apres: apres)
        placer()
        reapparaitre(raison)
    }

    /// À chaque image : vrai tant qu'elle court vers le bord ou en revient (la physique attend).
    func suivrePassage(t: TimeInterval) -> Bool {
        guard var p = passage else { return false }
        if p.debut == nil { p.debut = t; passage = p }
        let part = min((t - (p.debut ?? t)) / max(p.duree, 0.01), 1)
        let x = p.depart.x + (p.arrivee - p.depart.x) * part
        physique.direction = p.arrivee > p.depart.x ? 1 : -1
        physique.percher(a: CGPoint(x: x, y: p.sol.y))
        guard part >= 1 else { return true }
        passage = nil
        if p.sens == .retour {
            apparence.tenue.sacoche = false
            physique.teleporter(sur: p.sol, x: x)
        }
        p.apres()
        return p.sens == .sortie
    }

    /// La course, puis les petites scènes (s'étirer, regarder au loin, jouer avec un fichier).
    var posePassage: Pose? {
        let image = Int(maintenant * Reglages.imagesDeMarcheParSeconde)
        if passage != nil { return [Pose.marche1, .marche3, .marche2, .marche4][image % 4] }
        guard let scene, maintenant < scene.jusqua, physique.estAuSol, !physique.enMarche else { return nil }
        return scene.poses[(image / 3) % scene.poses.count]
    }

    /// Elle joue quelques poses sur place pendant un moment.
    func jouerScene(_ voulues: [Pose], duree: TimeInterval) {
        let poses = voulues.filter(posesDisponibles.contains)
        scene = (poses.isEmpty ? [.face] : poses, maintenant + duree)
        interaction.immobileJusqua = max(interaction.immobileJusqua, maintenant + duree)
        debutAttente = nil
    }

    // MARK: - Santé

    /// Un rappel, jamais un reproche : elle le fait elle-même, à toi de l'imiter.
    func rappeler(_ rappel: RappelSante) {
        guard !estCachee, passage == nil, cerveau.sommeil < .dort, physique.mode != .tenue else { return }
        let phrase: String
        switch rappel {
        case .pause:
            phrase = "On s'étire une minute ?"
            jouerScene(posesDisponibles.contains(.baille1) ? [.baille1, .baille2] : [.danse1, .danse2], duree: 6)
        case .eau:
            phrase = "Un petit verre d'eau ?"
            apparence.tenue.enMain = .verre
            jouerScene([.face], duree: ReglagesVisites.dureeVerreEau)
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(ReglagesVisites.dureeVerreEau))
                if self?.apparence.tenue.enMain == .verre { self?.apparence.tenue.enMain = nil }
            }
        case .yeux:
            phrase = "Regarde au loin avec moi, 20 secondes"
            jouerScene([.dos], duree: ReglagesVisites.dureeRegardLoin)
        }
        Son.tink.jouer()
        facteur.bulle.dire(Phrase(texte: phrase, petitObjet: rappel == .eau ? .verre : nil,
                                  duree: rappel == .yeux ? ReglagesVisites.dureeRegardLoin : 6))
    }

    // MARK: - Météo

    func montrer(_ meteo: Meteo) {
        let neigeait = apparence.tenue.echarpeDeNeige
        apparence.tenue.parapluie = meteo == .pluie
        apparence.tenue.echarpeDeNeige = meteo == .neige
        if meteo == .neige, !neigeait, !estCachee { Neige.tomber(duree: ReglagesVisites.dureeNeige) }
    }

    // MARK: - Son profil change pendant qu'elle est là

    func changer(_ nouveau: ProfilCreature) {
        let avant = profil
        guard nouveau != avant else { return }
        if nouveau.espece != avant?.espece || nouveau.couleur != avant?.couleur {
            appliquer(nouveau)
        } else {
            profil = nouveau
            apparence.tenue.objets = nouveau.objetsPortes
            let grandit = avant.map { $0.stade != nouveau.stade } ?? false
            if grandit, !estCachee { feter(nouveau) } else { apparence.adulte = nouveau.estAdulte }
            apparence.aura(nouveau.stade == .ancienne, couleur: apparence.teinte)
        }
        planter(nouveau)
    }

    func planter(_ profil: ProfilCreature) {
        let taille = ReglagesVisites.joursPlante.filter { profil.joursActifs >= $0 }.count
        facteur.dock.planter(profil.objetsPortes.contains(.plante) ? max(1, taille) : nil)
    }

    /// Quatre secondes rien que pour elle : elle tremble, la lumière monte, et la voilà grandie.
    private func feter(_ profil: ProfilCreature) {
        let duree = ReglagesVisites.dureeCeremonie
        jouerScene([.content, .face], duree: duree)
        apparence.trembler(duree: duree * 0.4)
        apparence.envol("✧", nombre: 5, couleur: apparence.teinte)
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(duree * 0.4))
            guard let self else { return }
            Apparence.transmission(dans: self.fenetres.calque, a: self.apparence.position, couleur: self.apparence.teinte, versLeHaut: true)
            self.apparence.adulte = profil.estAdulte
            self.apparence.sursaut()
            self.apparence.envol("✦", nombre: 9, couleur: .systemYellow)
            Son.joie.jouer()
            let nom = profil.stade == .adulte ? "adulte" : profil.stade == .jeune ? "grande" : "une ancienne"
            self.facteur.bulle.dire(Phrase(texte: "Ça y est, je suis \(nom) !", duree: 5))
            try? await Task.sleep(for: .seconds(duree * 0.3))
            self.apparence.envol("★", nombre: 5, couleur: self.apparence.teinte)
        }
    }

    // MARK: - Un fichier qu'on glisse sur elle

    /// Elle regarde seulement son type et sa taille. Le fichier ne bouge pas et n'est jamais ouvert.
    func recevoir(_ fichier: FichierDepose) {
        guard passage == nil, physique.mode != .tenue else { return }
        contenteJusqua = 0
        apparence.tenue.enMain = nil
        switch fichier.reaction {
        case .ecrasee:
            apparence.ecraser(force: 1)
            jouerScene([.etourdie], duree: 3)
            Son.cri.jouer()
            facteur.bulle.dire(Phrase(texte: "Ouf… c'est lourd !"))
        case .danse:
            jouerScene([.danse1, .danse2], duree: ReglagesVisites.dureeDanseFichier)
            apparence.envol("♫", nombre: 5, couleur: apparence.teinte)
            Son.joie.jouer()
        case .admire:
            apparence.tenue.enMain = .cartePostale
            jouerScene([.content], duree: ReglagesVisites.dureeFichierTenu)
            apparence.envol("♥")
            Son.ronron.jouer()
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(ReglagesVisites.dureeFichierTenu))
                if self?.apparence.tenue.enMain == .cartePostale { self?.apparence.tenue.enMain = nil }
            }
        case .curieuse:
            apparence.sursaut()
            apparence.bulle("📄")
            Son.pop.jouer()
        }
    }

    /// Bouton enfoncé : est-ce un fichier qu'on déplace ? Elle ouvre alors les bras quand il arrive sur elle.
    func suivreGlisser(souris: CGPoint, bouton: Bool) -> Bool {
        guard bouton else {
            if fichierEnVol != nil { fenetres.accepterDepot(false) }
            fichierEnVol = nil
            return false
        }
        if fichierEnVol == nil {
            let presse = NSPasteboard(name: .drag)
            let change = presse.changeCount != dernierGlisser
            dernierGlisser = presse.changeCount
            guard change, presse.types?.contains(.fileURL) == true else { return false }
            fichierEnVol = false
        }
        let dessus = cadreCreature.insetBy(dx: -ReglagesVisites.margeDepot, dy: -ReglagesVisites.margeDepot).contains(souris)
        if dessus != fichierEnVol {
            fichierEnVol = dessus
            fenetres.accepterDepot(dessus)
            if dessus {
                contenteJusqua = maintenant + 5
                apparence.bulle("?", duree: 1)
            } else {
                contenteJusqua = 0
            }
        }
        return true
    }
}

extension ProfilCreature {
    var estAdulte: Bool { stade == .adulte || stade == .ancienne }
}

/// Des flocons sur l'écran, quelques secondes, derrière lesquels tout reste cliquable.
@MainActor
private enum Neige {
    static func tomber(duree: TimeInterval) {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion, let ecran = NSScreen.main else { return }
        let fenetre = FenetreScene(taille: ecran.frame.size)
        fenetre.setFrameOrigin(ecran.frame.origin)
        let vue = NSView(frame: CGRect(origin: .zero, size: ecran.frame.size))
        vue.wantsLayer = true
        fenetre.contentView = vue
        let nuage = CAEmitterLayer()
        nuage.emitterShape = .rectangle   // avec `.line`, les flocons partent sur le côté
        nuage.emitterPosition = CGPoint(x: ecran.frame.width / 2, y: ecran.frame.height + 10)
        nuage.emitterSize = CGSize(width: ecran.frame.width, height: 1)
        nuage.emitterCells = [(3.0, 0.9), (5.0, 0.6)].map { taille, opacite in
            let flocon = CAEmitterCell()
            flocon.contents = Dessin.symbole("●", taille: taille * 2, couleur: .white)
            flocon.birthRate = Float(ecran.frame.width / 45)
            flocon.lifetime = 14
            flocon.velocity = 120
            flocon.velocityRange = 50
            flocon.emissionLongitude = -.pi / 2
            flocon.xAcceleration = 3
            flocon.scale = 0.5
            flocon.scaleRange = 0.3
            flocon.color = NSColor(white: 1, alpha: opacite).cgColor
            return flocon
        }
        nuage.beginTime = CACurrentMediaTime() - 4   // il neige déjà quand la fenêtre apparaît
        vue.layer?.addSublayer(nuage)
        fenetre.orderFrontRegardless()
        Task {
            try? await Task.sleep(for: .seconds(duree))
            nuage.birthRate = 0
            let fondu = CABasicAnimation(keyPath: "opacity")
            fondu.toValue = 0
            fondu.duration = 2
            fondu.fillMode = .forwards
            fondu.isRemovedOnCompletion = false
            nuage.add(fondu, forKey: "fondu")
            try? await Task.sleep(for: .seconds(2))
            fenetre.orderOut(nil)
        }
    }
}
