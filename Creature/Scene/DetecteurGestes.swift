import CoreGraphics
import Foundation

// Reconnaît les gestes de la souris sur la créature : survol, clic, caresse, attraper,
// lancer, double-clic, clic droit, chasser le curseur. Décide aussi quand capter les clics
// (règle d'or n° 1 : seulement sur la silhouette, et jamais un clic déjà pressé).
// Swift pur : on lui donne la souris et le temps, il renvoie des gestes.

enum Geste: Equatable, Sendable {
    case survolLong
    case clic
    case clicsRapides
    case doubleClic
    case clicDroit
    case attrape
    case lache
    case lance(vitesse: CGVector)
    case lancersRepetes
    case caresse
    case chasse
    case curseurAttrape
    /// Quelqu'un glisse une fenêtre ou un fichier près d'elle : direction pour s'écarter.
    case sEcarter(direction: CGFloat)
}

struct DetecteurGestes: Sendable {
    /// Vrai quand la fenêtre de scène doit recevoir les clics.
    private(set) var capte = false
    private(set) var tenue = false

    private var survolDepuis: TimeInterval?
    private var entreeAvecBouton = false
    private var survolLongSignale = false
    private var appui: (temps: TimeInterval, point: CGPoint)?
    private var echantillons: [(temps: TimeInterval, point: CGPoint)] = []
    private var clics: [TimeInterval] = []
    private var lancers: [TimeInterval] = []
    private var passesCaresse: [TimeInterval] = []
    private var coteCaresse: CGFloat = 0
    private var chasseJusqua: TimeInterval = -.infinity
    private var dernierEcart: TimeInterval = -.infinity

    var enChasse: Bool { chasseJusqua > (echantillons.last?.temps ?? 0) }

    // MARK: - Souris (à chaque image)

    /// `creature` : le rectangle de la créature en coordonnées globales.
    /// `enLAir` : elle bouge, on la vise exprès ; la prise est plus rapide et plus large.
    mutating func observer(souris: CGPoint, boutonAppuye: Bool, creature: CGRect, enLAir: Bool = false, temps: TimeInterval) -> [Geste] {
        var gestes: [Geste] = []
        echantillons.append((temps, souris))
        echantillons.removeAll { temps - $0.temps > Reglages.dureeAnalyseCercles }

        // Tenue mais bouton relâché : macOS n'a pas transmis le « bouton relâché » (la zone de jeu
        // a bougé sous la souris), on la lâche ou la lance quand même.
        if tenue, !boutonAppuye {
            gestes += relacher(point: souris, temps: temps)
        }

        let marge = enLAir ? Reglages.margeCaptureEnLAir : Reglages.margeCapture
        let zone = creature.insetBy(dx: -marge, dy: -marge)
        let dedans = zone.contains(souris)

        if dedans {
            if survolDepuis == nil {
                survolDepuis = temps
                entreeAvecBouton = boutonAppuye
            } else if entreeAvecBouton && !boutonAppuye {
                // Le bouton est relâché sur elle : le survol compte à partir de maintenant.
                entreeAvecBouton = false
                survolDepuis = temps
            }
        } else if !tenue {
            survolDepuis = nil
            entreeAvecBouton = false
            survolLongSignale = false
        }

        let survol = survolDepuis.map { temps - $0 } ?? 0
        let delai = enLAir ? Reglages.delaiAvantCaptureEnLAir : Reglages.delaiAvantCapture
        capte = tenue || appui != nil || (dedans && !entreeAvecBouton && survol >= delai)

        if dedans, !boutonAppuye, survol >= Reglages.delaiSePousser, !survolLongSignale, !enChasse {
            survolLongSignale = true
            gestes.append(.survolLong)
        }

        if !boutonAppuye, !tenue, detecterCaresse(souris: souris, creature: creature, temps: temps) {
            gestes.append(.caresse)
        }

        if enChasse {
            if dedans, immobile(depuis: Reglages.dureeCurseurPose, temps: temps) {
                chasseJusqua = -.infinity
                gestes.append(.curseurAttrape)
            }
        } else if !boutonAppuye, detecterCercles(autour: CGPoint(x: creature.midX, y: creature.midY)) {
            chasseJusqua = temps + Reglages.dureeChasse
            gestes.append(.chasse)
        }

        // Un glisser (fenêtre, fichier) qui passe près d'elle sans l'avoir attrapée.
        if boutonAppuye, !tenue, appui == nil, temps - dernierEcart > 1,
           creature.insetBy(dx: -Reglages.distanceEcart, dy: -Reglages.distanceEcart).contains(souris),
           let avant = echantillons.first, hypot(souris.x - avant.point.x, souris.y - avant.point.y) > 10 {
            dernierEcart = temps
            gestes.append(.sEcarter(direction: souris.x > creature.midX ? -1 : 1))
        }
        return gestes
    }

    // MARK: - Clics (envoyés par la fenêtre quand elle capte)

    mutating func appuyer(nombreDeClics: Int, point: CGPoint, temps: TimeInterval) -> [Geste] {
        if nombreDeClics >= 2 {
            appui = nil
            return [.doubleClic]
        }
        appui = (temps, point)
        return []
    }

    mutating func glisser(point: CGPoint, temps: TimeInterval) -> [Geste] {
        guard let appui else { return [] }
        if !tenue, hypot(point.x - appui.point.x, point.y - appui.point.y) > 4 || temps - appui.temps > Reglages.delaiAttraper {
            tenue = true
            return [.attrape]
        }
        return []
    }

    mutating func relacher(point: CGPoint, temps: TimeInterval) -> [Geste] {
        defer { appui = nil }
        guard tenue else {
            guard appui != nil else { return [] }
            clics.append(temps)
            clics.removeAll { temps - $0 > Reglages.fenetreClicsRapides }
            if clics.count >= Reglages.nombreClicsRapides {
                clics.removeAll()
                return [.clic, .clicsRapides]
            }
            return [.clic]
        }
        tenue = false
        let recents = echantillons.filter { temps - $0.temps <= 0.08 }
        guard let premier = recents.first, let dernier = recents.last, dernier.temps > premier.temps else { return [.lache] }
        let duree = dernier.temps - premier.temps
        let vitesse = CGVector(dx: (dernier.point.x - premier.point.x) / duree, dy: (dernier.point.y - premier.point.y) / duree)
        guard hypot(vitesse.dx, vitesse.dy) > Reglages.vitesseMinLancer else { return [.lache] }

        lancers.append(temps)
        lancers.removeAll { temps - $0 > Reglages.fenetreLancersRepetes }
        if lancers.count >= Reglages.nombreLancersRepetes {
            lancers.removeAll()
            return [.lance(vitesse: vitesse), .lancersRepetes]
        }
        return [.lance(vitesse: vitesse)]
    }

    func clicDroit() -> [Geste] { [.clicDroit] }

    // MARK: - Outils

    /// Caresse : la souris passe de gauche à droite sur elle 3 fois en peu de temps.
    private mutating func detecterCaresse(souris: CGPoint, creature: CGRect, temps: TimeInterval) -> Bool {
        let bande = creature.insetBy(dx: -30, dy: -6)
        guard bande.contains(souris) else { coteCaresse = 0; return false }
        let cote: CGFloat = souris.x < creature.midX - 8 ? -1 : (souris.x > creature.midX + 8 ? 1 : coteCaresse)
        if coteCaresse == -1, cote == 1 { passesCaresse.append(temps) }
        coteCaresse = cote
        passesCaresse.removeAll { temps - $0 > Reglages.fenetreCaresse }
        if passesCaresse.count >= Reglages.passesCaresse {
            passesCaresse.removeAll()
            return true
        }
        return false
    }

    /// Petits cercles rapides près d'elle : l'angle parcouru autour du centre des points dépasse 1,5 tour.
    private func detecterCercles(autour centreCreature: CGPoint) -> Bool {
        guard echantillons.count >= 12 else { return false }
        let n = CGFloat(echantillons.count)
        let centre = CGPoint(x: echantillons.map(\.point.x).reduce(0, +) / n, y: echantillons.map(\.point.y).reduce(0, +) / n)
        guard hypot(centre.x - centreCreature.x, centre.y - centreCreature.y) < Reglages.distanceChasse else { return false }
        let rayons = echantillons.map { hypot($0.point.x - centre.x, $0.point.y - centre.y) }
        let rayonMoyen = rayons.reduce(0, +) / n
        guard rayonMoyen > 6, rayonMoyen < Reglages.rayonMaxCercles else { return false }
        var angle: CGFloat = 0
        for (a, b) in zip(echantillons, echantillons.dropFirst()) {
            var d = atan2(b.point.y - centre.y, b.point.x - centre.x) - atan2(a.point.y - centre.y, a.point.x - centre.x)
            if d > .pi { d -= 2 * .pi }
            if d < -.pi { d += 2 * .pi }
            angle += d
        }
        return abs(angle) >= 3 * .pi
    }

    private func immobile(depuis duree: TimeInterval, temps: TimeInterval) -> Bool {
        let recents = echantillons.filter { temps - $0.temps <= duree }
        guard let premier = recents.first, temps - premier.temps >= duree * 0.9 else { return false }
        return recents.allSatisfy { hypot($0.point.x - premier.point.x, $0.point.y - premier.point.y) < 3 }
    }
}
