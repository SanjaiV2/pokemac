import AppKit
import QuartzCore

/// Une visite en direct, vue de la créature : elle part chez un ami (et l'ami la voit arriver), ou elle reçoit la sienne.
/// Chaque Mac ne donne à l'autre que la position de sa créature ; l'invitée se promène toute seule chez l'hôte.
@MainActor
final class VisiteEnDirect {
    private unowned let creature: ControleurCreature
    /// A → B.
    var demander: (DemandeSociale) -> Void = { _ in }
    /// Une phrase au-dessus de la créature (Facteur sait si elle peut parler).
    var dire: (Phrase) -> Void = { _ in }

    private let scene = ScenePartagee()
    private(set) var visite: Visite?
    private var ecran: EcranMonde?
    private var marche = MarcheInvitee(depart: -0.05, maintenant: 0)
    private var hasard = SystemRandomNumberGenerator()
    private var etatAmi: EtatVisite?
    private var minuteur: Timer?
    private var derniereImage: TimeInterval = 0
    private var dernierEnvoi: TimeInterval = 0
    /// Ce que fait mon hôte en ce moment, et ce que fait l'ami (pour ne le rejouer qu'une fois).
    private var activiteHote: (activite: ActiviteCommune, fin: TimeInterval)?
    private var activiteAmi: ActiviteCommune?
    private var actions: [BlocMenu] = []
    private var debut: TimeInterval = 0

    var estEnCours: Bool { visite != nil }

    init(creature: ControleurCreature) { self.creature = creature }

    // MARK: - Ce qui arrive (B → A)

    func commence(_ nouvelle: Visite) {
        guard visite == nil, let ecran = ObservateurMonde.lireEcrans().first else {
            // Une autre visite tient déjà la place : on rentre.
            if visite?.id != nouvelle.id { demander(.rentrer) }
            return
        }
        visite = nouvelle
        self.ecran = ecran
        creature.enVisite = true
        etatAmi = nil
        scene.surClic = { [weak self] in self?.menu() }
        activiteHote = nil
        activiteAmi = nil
        debut = CACurrentMediaTime()
        switch nouvelle.role {
        case .visiteur:
            marche = MarcheInvitee(depart: -0.05, maintenant: CACurrentMediaTime())
            if !creature.estCachee, !creature.partirLivrer(avecSacoche: false, raison: .visite) { creature.cacher(.visite, sansFondu: true) }
            guard let profil = creature.profil else { return rentrer() }
            let moi = CreatureAmie(nom: profil.nom, espece: profil.espece, couleur: profil.couleur, stade: profil.stade, objetsPortes: profil.objetsPortes)
            scene.montrer(sur: ecran, ami: nouvelle.ami.creature, pseudo: nouvelle.ami.pseudo, moi: moi, departMoi: -0.05)
        case .hote:
            scene.montrer(sur: ecran, ami: nouvelle.ami.creature, pseudo: nouvelle.ami.pseudo, moi: nil, departMoi: -0.05)
            creature.saluer()
            dire(Phrase(texte: "\(nouvelle.ami.pseudo) est chez toi !"))
        }
        derniereImage = CACurrentMediaTime()
        dernierEnvoi = 0
        let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tic() }
        }
        RunLoop.main.add(t, forMode: .common)
        minuteur = t
    }

    func recevoir(etat: EtatVisite) {
        etatAmi = etat
        scene.viser(ami: etat)
        // L'ami commence quelque chose : on le fait avec lui.
        let activite = ActiviteCommune(anim: etat.anim)
        defer { activiteAmi = activite }
        guard let activite, activite != activiteAmi, activite.reciproque, let visite else { return }
        switch visite.role {
        case .visiteur:
            if marche.interaction == nil { marche.jouer(activite, maintenant: CACurrentMediaTime(), hote: etatAmi?.x) }
        case .hote:
            if activiteHote == nil { jouerChezMoi(activite) }
        }
    }

    // MARK: - Les interactions

    /// Le menu au clic sur l'une des créatures : les neuf choses à faire ensemble, et « Rentrer ».
    private func menu() {
        guard visite != nil else { return }
        let menu = NSMenu()
        actions = []
        for activite in ActiviteCommune.allCases {
            let bloc = BlocMenu { [weak self] in self?.lancer(activite) }
            actions.append(bloc)
            let item = NSMenuItem(title: "\(activite.emoji)  \(activite.titre)", action: #selector(BlocMenu.lancer), keyEquivalent: "")
            item.target = bloc
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let rentrer = BlocMenu { [weak self] in self?.rentrer() }
        actions.append(rentrer)
        let item = NSMenuItem(title: "🏠  Rentrer à la maison", action: #selector(BlocMenu.lancer), keyEquivalent: "")
        item.target = rentrer
        menu.addItem(item)
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    /// Je lance quelque chose : mon état le dit pendant toute sa durée, et l'ami le joue de son côté.
    func lancer(_ activite: ActiviteCommune) {
        guard let visite else { return }
        let t = CACurrentMediaTime()
        switch visite.role {
        case .visiteur: marche.jouer(activite, maintenant: t, hote: etatAmi?.x)
        case .hote: jouerChezMoi(activite)
        }
        if activite == .selfie { scene.flasher() }
    }

    /// La vraie créature de la maison joue la scène (et l'état envoyé le dit).
    private func jouerChezMoi(_ activite: ActiviteCommune) {
        activiteHote = (activite, CACurrentMediaTime() + activite.duree)
        creature.jouerScene(activite.poses, duree: activite.duree)
        creature.apparence.envol(activite.emoji, nombre: activite == .calin ? 5 : 3)
    }

    func finie(_ ancienne: Visite, _ raison: FinVisite) {
        let etaitEnCours = visite?.id == ancienne.id
        let duree = CACurrentMediaTime() - debut
        let ou = etatAmi?.x ?? 0.5
        let zone = ecran
        if etaitEnCours {
            minuteur?.invalidate()
            minuteur = nil
            scene.arreter()
            visite = nil
            creature.enVisite = false
        }
        let pseudo = ancienne.ami.pseudo
        let phrase: String? = switch (ancienne.role, raison) {
        case (_, .refusee): "\(pseudo) ne peut pas te recevoir maintenant"
        case (.visiteur, .expiree): "\(pseudo) n'a pas répondu"
        case (.hote, .expiree): nil
        case (.visiteur, .rentre): "Retour à la maison !"
        case (.hote, .rentre): "\(pseudo) est rentré chez lui"
        case (.visiteur, .horsLigne): "\(pseudo) est parti : tu rentres"
        case (.hote, .horsLigne): "\(pseudo) est parti"
        case (_, .inactive): "La visite est finie"
        }
        guard etaitEnCours || raison == .refusee || raison == .expiree else { return }
        // Sa créature rentre par le bord de l'écran, puis le dit.
        let avecTrace = etaitEnCours && duree >= 10
        if ancienne.role == .visiteur, creature.absences.contains(.visite) {
            creature.revenir(.visite) { [weak self] in
                if let phrase { self?.dire(Phrase(texte: phrase)) }
                if avecTrace { self?.laisserTrace(de: ancienne.ami, x: ou, sur: zone) }
            }
        } else {
            if let phrase { dire(Phrase(texte: phrase)) }
            if avecTrace { laisserTrace(de: ancienne.ami, x: ou, sur: zone) }
        }
    }

    /// Après une visite, une petite fleur reste là où l'ami s'est arrêté en dernier, dessinée en code, quelques minutes.
    private func laisserTrace(de ami: Ami, x: Double, sur ecran: EcranMonde?) {
        guard let ecran, !creature.estCachee else { return }
        let (r, v, b) = ami.creature.couleur.teinte.rvb
        let fleur = Dessin.calque(image: Dessin.symbole("✿", taille: 22, couleur: NSColor(red: r, green: v, blue: b, alpha: 1)), exacte: true)
        creature.fenetres.calque.addSublayer(fleur)
        creature.fixer(fleur, a: CGPoint(x: ecran.cadre.minX + CGFloat(x) * ecran.cadre.width, y: ecran.hauteurSol + 12))
        let duree = ReglagesVisites.dureeTrace
        let fondu = CABasicAnimation(keyPath: "opacity")
        fondu.fromValue = 1
        fondu.toValue = 0
        fondu.beginTime = CACurrentMediaTime() + duree - 30
        fondu.duration = 30
        fondu.fillMode = .both
        fleur.add(fondu, forKey: "fondu")
        Task { [weak fleur] in
            try? await Task.sleep(for: .seconds(duree))
            fleur?.removeFromSuperlayer()
        }
    }

    /// Le bouton « Rentrer », ou un clic sur sa créature dans la bande.
    func rentrer() {
        guard visite != nil else { return }
        demander(.rentrer)
    }

    /// Plein écran ou réunion : on ne reste pas en visite.
    func actualiserSilence(horsScene: Bool) {
        scene.cacher(horsScene)
        if horsScene { rentrer() }
    }

    // MARK: - Pendant la visite

    private func tic() {
        guard let visite, let ecran else { return }
        let t = CACurrentMediaTime()
        let dt = min(t - derniereImage, 0.2)
        derniereImage = t
        let etat: EtatVisite
        switch visite.role {
        case .visiteur:
            let largeur = Double(ecran.cadre.width)
            marche.avancer(dt: dt, maintenant: t, vitesse: Double(ReglagesVisites.vitesseInvitee) / largeur, hote: etatAmi?.x,
                           ecart: Double(ReglagesVisites.distanceHote) / largeur, hasard: &hasard)
            etat = marche.etat
            scene.placer(moi: etat)
        case .hote:
            let x = (creature.physique.position.x - ecran.cadre.minX) / max(ecran.cadre.width, 1)
            if let a = activiteHote, t >= a.fin { activiteHote = nil }
            etat = EtatVisite(x: Double(min(max(x, 0), 1)), sens: creature.physique.direction >= 0 ? 1 : -1,
                              anim: creature.physique.enMarche ? "marche" : (activiteHote?.activite.rawValue ?? "repos"))
        }
        // Le réseau n'a besoin que d'une position toutes les 0,4 s.
        guard t - dernierEnvoi >= ReglagesReseau.intervalleVisite else { return }
        dernierEnvoi = t
        demander(.monEtat(etat))
    }
}

/// Une action de menu qui appelle un bloc.
final class BlocMenu: NSObject {
    private let bloc: () -> Void
    init(_ bloc: @escaping () -> Void) { self.bloc = bloc }
    @objc func lancer() { bloc() }
}
