import CoreGraphics
import Foundation

/// Où poser un objet sur un dessin : bas du chapeau, yeux, cou, oreilles, en pixels de grille
/// (origine en bas à gauche). Écrit par `Outils/Ancres` dans `Ancres.json`.
struct AncrePose: Codable, Equatable {
    var chapeau: [CGFloat]
    var yeux: [[CGFloat]]
    var cou: [CGFloat]
    var oreilles: [CGFloat]

    static let toutes: [String: [String: AncrePose]] = {
        guard let url = Bundle.main.url(forResource: "Ancres", withExtension: "json"),
              let donnees = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: [String: AncrePose]].self, from: donnees)) ?? [:]
    }()

    static func de(_ espece: Espece, _ pose: Pose) -> AncrePose? {
        toutes[espece.rawValue.prefix(1).uppercased() + espece.rawValue.dropFirst()]?[pose.rawValue]
    }
}

/// Ce qu'elle porte : ses objets, plus ce que la météo lui met.
struct Tenue: Equatable {
    var objets: [Objet] = []
    var parapluie = false
    var echarpeDeNeige = false
    /// La sacoche du facteur, quand elle part livrer un mot.
    var sacoche = false
    /// Ce qu'elle tient devant elle : une lettre à donner, un verre d'eau…
    var enMain: PetitObjet?

    /// De combien ça dépasse au-dessus de sa tête (en points) : ses bulles montent d'autant.
    var depassement: CGFloat {
        if parapluie { return 26 }
        let hauts: Set<Objet> = [.bonnetDeNuit, .bonnetDeNoel, .couronne, .citrouille]
        return objets.contains(where: hauts.contains) ? 16 : 0
    }

    var estVide: Bool { objets.allSatisfy { $0 == .plante } && !parapluie && !echarpeDeNeige && !sacoche && enMain == nil }
}

/// Les objets portés, dessinés pixel par pixel sur la même grille que la créature, à la taille de sa tête.
enum TenueDessinee {
    /// La grille des dessins (56 pixels) et la marge autour pour ce qui dépasse (ballon, parapluie).
    static let grille = 56
    static let margeCotes = 24
    static let margeHaut = 32

    private static var cache: [String: CGImage] = [:]

    /// Tout ce qu'elle porte, dans une image de (56 + 2 × 24) × (56 + 32) pixels à poser sur le dessin de la pose.
    static func image(_ tenue: Tenue, espece: Espece, pose: Pose) -> CGImage? {
        guard !tenue.estVide, let ancre = AncrePose.de(espece, pose) else { return nil }
        let cle = "\(espece)|\(pose)|\(tenue)"
        if let connue = cache[cle] { return connue }
        let image = image(tenue, ancre: ancre)
        cache[cle] = image
        return image
    }

    static func image(_ tenue: Tenue, ancre: AncrePose) -> CGImage? {
        var toile = Toile(largeur: grille + 2 * margeCotes, hauteur: grille + margeHaut, decalage: margeCotes)
        // Du plus loin au plus près : ballon, écharpe, badge, lunettes, puis la tête.
        let ordre: [Objet] = [.ballon, .echarpe, .badgeAmi, .lunettesDeSoleil, .casqueAudio, .couronne, .bonnetDeNuit, .bonnetDeNoel, .citrouille]
        var objets = Set(tenue.objets)
        if tenue.echarpeDeNeige { objets.insert(.echarpe) }
        for objet in ordre where objets.contains(objet) { toile.ajouter { dessiner(objet, ancre, &$0) } }
        if tenue.sacoche { toile.ajouter { sacoche(ancre, &$0) } }
        if let objet = tenue.enMain {
            let (l, h) = objet.taille
            toile.ajouter { $0.motif(objet.motif, Int(ancre.cou[0]) - l / 2, max(0, Int(ancre.cou[1]) - 6 - h), PetitObjet.teintes) }
        }
        if tenue.parapluie { toile.ajouter { parapluie(ancre, &$0) } }
        return toile.image
    }

    /// Le liseré du stade Adulte : un pixel tout autour de la silhouette, dans le même cadre que les habits.
    static func contour(_ corps: CGImage) -> CGImage? {
        let (l, h) = (corps.width, corps.height)
        var octets = [UInt8](repeating: 0, count: l * h * 4)
        guard let contexte = CGContext(data: &octets, width: l, height: h, bitsPerComponent: 8, bytesPerRow: l * 4,
                                       space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        contexte.draw(corps, in: CGRect(x: 0, y: 0, width: l, height: h))
        func plein(_ x: Int, _ y: Int) -> Bool { x >= 0 && x < l && y >= 0 && y < h && octets[((h - 1 - y) * l + x) * 4 + 3] > 0 }
        var toile = Toile(largeur: grille + 2 * margeCotes, hauteur: grille + margeHaut, decalage: margeCotes)
        toile.ajouter(contour: nil) { calque in
            for y in 0...h { for x in -1...l where !plein(x, y) {
                if plein(x - 1, y) || plein(x + 1, y) || plein(x, y - 1) || plein(x, y + 1) { calque.point(x, y, blanc) }
            } }
        }
        return toile.image
    }

    /// Un objet seul, pour la garde-robe et le Dock. `taille` : la plante pousse (1, 2 ou 3).
    static func vignette(_ objet: Objet, taille: Int = 3) -> CGImage? {
        let cle = "v|\(objet)|\(taille)"
        if let connue = cache[cle] { return connue }
        let ancre = AncrePose(chapeau: [28, 20, 8], yeux: [[23, 28], [33, 28]], cou: [28, 30, 8], oreilles: [28, 24, 9])
        var toile = Toile(largeur: grille + 2 * margeCotes, hauteur: grille + margeHaut, decalage: margeCotes)
        toile.ajouter { objet == .plante ? plante(taille, &$0) : dessiner(objet, ancre, &$0) }
        let image = toile.image.flatMap(Planche.rognee)
        cache[cle] = image
        return image
    }

    // MARK: - Les objets

    private static let creme = Teinte(0xF6EFE0), rouge = Teinte(0xD9364A), rougeSombre = Teinte(0xA3203A)
    private static let nuit = Teinte(0x4A58B8), nuitSombre = Teinte(0x35408F), or = Teinte(0xFFD04A), orSombre = Teinte(0xD99A1E)
    private static let vert = Teinte(0x4FAE5B), vertSombre = Teinte(0x2F7F45), orange = Teinte(0xF28A2E), orangeSombre = Teinte(0xC9631A)
    private static let noir = Teinte(0x15162B), blanc = Teinte(0xFFFFFF), rose = Teinte(0xFF6F91), gris = Teinte(0x4B4F63)

    private static func dessiner(_ objet: Objet, _ a: AncrePose, _ t: inout Calque2D) {
        let x = Int(a.chapeau[0].rounded()), y = Int(a.chapeau[1].rounded()), r = Int(a.chapeau[2])
        switch objet {
        case .bonnetDeNuit: bonnet(x, y, r, nuit, nuitSombre, pois: or, &t)
        case .bonnetDeNoel: bonnet(x, y, r, rouge, rougeSombre, pois: nil, &t)
        case .couronne: couronne(x, y, r, &t)
        case .citrouille: citrouille(x, y, r, &t)
        case .casqueAudio: casque(a, &t)
        case .lunettesDeSoleil: lunettes(a, &t)
        case .echarpe: echarpe(a, &t)
        case .badgeAmi:
            // Un petit cœur épinglé sur la poitrine.
            let cx = Int((a.cou[0] + a.cou[2] * 0.45).rounded()), cy = Int(a.cou[1].rounded()) - 7
            t.motif(["  ooooo  ", " ooooooo ", "oorrorroo", "orrrrrrro", "orrrrrrro", "oorrrrroo", "ooorrrooo", " ooorooo ", "  ooooo  "], cx - 4, cy - 1, ["o": or, "r": rouge])
        case .ballon: ballon(a, &t)
        case .plante: break   // posée sur le Dock, pas portée
        }
    }

    /// Bonnet pointu dont le bout retombe, avec son revers et son pompon crème.
    private static func bonnet(_ x: Int, _ y: Int, _ r: Int, _ clair: Teinte, _ sombre: Teinte, pois: Teinte?, _ t: inout Calque2D) {
        let h = r + 4
        for i in 0..<h {
            let demi = CGFloat(r) * (1 - CGFloat(i) / CGFloat(h))
            let penche = Int((pow(CGFloat(i) / CGFloat(h), 2) * CGFloat(r)).rounded())
            let g = x + penche - Int(demi.rounded()), d = x + penche + Int(demi.rounded())
            for c in g...d { t.point(c, y + 2 + i, c > d - max(1, Int(demi / 2)) ? sombre : clair) }
        }
        if let pois {
            t.point(x - r / 2, y + 5, pois)
            t.point(x + 1, y + 4, pois)
            t.point(x, y + 2 + h / 2, pois)
        }
        for c in (x - r - 1)...(x + r + 1) { for i in 0..<3 where !(i != 1 && abs(c - x) == r + 1) { t.point(c, y + i, creme) } }
        let bout = (x: x + r + 1, y: y + h)
        for dx in -1...2 { for dy in -2...1 where !(abs(CGFloat(dx) - 0.5) > 1 && abs(CGFloat(dy) + 0.5) > 1) { t.point(bout.x + dx, bout.y + dy, creme) } }
    }

    private static func couronne(_ x: Int, _ y: Int, _ rayon: Int, _ t: inout Calque2D) {
        let r = max(rayon - 1, 4), h = max(5, r * 3 / 4 + 1)
        for c in -r...r {
            // Trois pointes : à gauche, au milieu, à droite.
            let d = min(abs(c), abs(c - r), abs(c + r))
            let haut = max(3, h - d * 2 + 1)
            for i in 0..<haut { t.point(x + c, y + 1 + i, c > r / 2 ? orSombre : or) }
        }
        for (c, teinte) in [(-r / 2, rose), (0, rouge), (r / 2, rose)] { t.point(x + c, y + 2, teinte) }
        for c in [-r, 0, r] { t.point(x + c, y + 2 + h, creme) }
    }

    private static func citrouille(_ x: Int, _ y: Int, _ r: Int, _ t: inout Calque2D) {
        let h = r * 3 / 2 + 1
        for c in (-r - 1)...(r + 1) { for i in 0..<h {
            let u = CGFloat(c) / CGFloat(r + 1), v = (CGFloat(i) + 0.5) / CGFloat(h) * 2 - 1
            guard u * u + v * v * 0.92 <= 1 else { continue }
            t.point(x + c, y + i, abs(c) == r * 2 / 5 || abs(c) == r * 4 / 5 ? orangeSombre : orange)
        } }
        let oeil = max(2, r / 2), milieu = y + h / 2
        for s in [-1, 1] { t.point(x + s * oeil, milieu + 1, noir); t.point(x + s * oeil, milieu, noir); t.point(x + s * (oeil - 1), milieu, noir) }
        for c in -oeil...oeil { t.point(x + c, milieu - 2 - (abs(c) == oeil ? -1 : 0), noir) }
        for i in 0..<3 { t.point(x + i / 2, y + h + i, vertSombre); t.point(x + 1 + i / 2, y + h + i, vert) }
    }

    private static func casque(_ a: AncrePose, _ t: inout Calque2D) {
        let x = Int(a.oreilles[0].rounded()), y = Int(a.oreilles[1].rounded()), demi = Int(a.oreilles[2])
        let haut = max(Int(a.chapeau[1].rounded()) + 4, y + 6)
        if demi == 0 {
            // De profil : l'arceau monte droit, un seul écouteur.
            for i in y...haut { t.point(x, i, gris); t.point(x + 1, i, gris) }
            for dx in -2...3 { for dy in -3...3 where !(abs(CGFloat(dx) - 0.5) > 2 && abs(dy) == 3) { t.point(x + dx, y + dy, rose) } }
            t.point(x, y + 1, creme)
            return
        }
        let rx = CGFloat(demi + 1), ry = CGFloat(haut - y)
        for c in -(demi + 1)...(demi + 1) {
            let i = Int((ry * (1 - pow(abs(CGFloat(c) / rx), 2.6)).squareRoot()).rounded())
            let suivant = abs(c) == demi + 1 ? 0 : Int((ry * (1 - pow(min(1, (abs(CGFloat(c)) + 1) / rx), 2.6)).squareRoot()).rounded())
            for j in min(i, suivant)...i { t.point(x + c, y + j, gris); t.point(x + c, y + j + 1, gris) }
        }
        for s in [-1, 1] { for dx in 0..<4 { for dy in -3...3 where !(dx == 3 && abs(dy) == 3) {
            t.point(x + s * (demi - 1 + dx), y + dy, dx == 0 ? gris : rose)
        } } }
    }

    private static func lunettes(_ a: AncrePose, _ t: inout Calque2D) {
        let yeux = a.yeux.map { (x: Int($0[0].rounded()), y: Int($0[1].rounded())) }.sorted { $0.x < $1.x }
        func verre(_ x: Int, _ y: Int, _ demi: Int) {
            for dx in -demi...demi { for dy in -2...1 where !(dy == -2 && abs(dx) == demi) { t.point(x + dx, y + dy, dy == 1 ? or : noir) } }
            t.point(x - demi + 1, y, blanc)
        }
        guard let premier = yeux.first, let dernier = yeux.last else { return }
        if yeux.count == 1 {
            for i in 2...7 { t.point(premier.x - i, premier.y + 1, or) }
            verre(premier.x, premier.y, 2)
        } else {
            let demi = min(3, max(1, (dernier.x - premier.x - 1) / 2))
            for x in premier.x...dernier.x { t.point(x, premier.y + 1, or) }
            verre(premier.x, premier.y, demi)
            verre(dernier.x, dernier.y, demi)
        }
    }

    private static func echarpe(_ a: AncrePose, _ t: inout Calque2D) {
        let x = Int(a.cou[0].rounded()), y = Int(a.cou[1].rounded()), demi = Int(a.cou[2]) + 1
        // Le pan qui pend, puis le tour de cou.
        let pan = x - demi / 2
        for i in 0..<9 { for c in 0..<4 { t.point(pan + c, y - 1 - i, i == 8 ? (c % 2 == 0 ? creme : rouge) : i % 4 == 3 ? creme : c == 3 ? rougeSombre : rouge) } }
        for c in -demi...demi {
            let creux = abs(c) > demi - 2 ? 1 : 0
            for i in 0..<4 { t.point(x + c, y - 1 + i + creux, (c + demi) % 5 == 4 ? creme : i == 0 ? rougeSombre : rouge) }
        }
    }

    private static func ballon(_ a: AncrePose, _ t: inout Calque2D) {
        let main = (x: Int(a.cou[0]) - Int(a.cou[2]) - 2, y: Int(a.cou[1]) - 8)
        let centre = (x: main.x - 5, y: Int(a.chapeau[1]) + 10)
        let haut = centre.y - 8
        for y in main.y...max(haut, main.y) {
            let part = CGFloat(y - main.y) / CGFloat(max(1, haut - main.y))
            t.point(main.x - Int((part * 5).rounded()), y, creme)
        }
        for dx in -6...6 { for dy in -7...7 {
            let u = CGFloat(dx) / 6.4, v = CGFloat(dy) / 7.4
            guard u * u + v * v <= 1 else { continue }
            t.point(centre.x + dx, centre.y + dy, dx > 3 || dy < -5 ? rougeSombre : rouge)
        } }
        t.point(centre.x - 3, centre.y + 4, blanc); t.point(centre.x - 3, centre.y + 3, blanc); t.point(centre.x - 2, centre.y + 5, blanc)
        t.point(centre.x - 1, haut, rougeSombre); t.point(centre.x, haut, rougeSombre); t.point(centre.x + 1, haut, rougeSombre)
    }

    private static func parapluie(_ a: AncrePose, _ t: inout Calque2D) {
        let x = Int(a.chapeau[0].rounded()), bas = Int(a.chapeau[1].rounded()) + 6
        let manche = x + Int(a.cou[2]) + 3
        for y in (Int(a.cou[1]) - 7)...(bas + 4) { t.point(manche, y, creme) }
        t.point(manche - 1, Int(a.cou[1]) - 8, creme); t.point(manche - 2, Int(a.cou[1]) - 7, creme)
        let centre = x + 2, demi = 16
        for c in -demi...demi {
            let haut = Int((9 * (1 - pow(CGFloat(c) / CGFloat(demi + 1), 2)).squareRoot()).rounded())
            let feston = abs(c) % 8 < 2 || abs(c) % 8 > 6 ? 0 : 1
            guard feston <= haut else { continue }
            for i in feston...haut { t.point(centre + c, bas + i, (c + demi) / 8 % 2 == 0 ? nuit : creme) }
        }
        t.point(centre, bas + 10, or); t.point(centre, bas + 11, or)
    }

    /// La sacoche en bandoulière : une sangle en travers du ventre, le sac sur le côté, une lettre qui dépasse.
    private static func sacoche(_ a: AncrePose, _ t: inout Calque2D) {
        let cuir = Teinte(0x9A5B34), cuirSombre = Teinte(0x74401F)
        let x = Int(a.cou[0].rounded()), y = Int(a.cou[1].rounded()), demi = max(4, Int(a.cou[2]))
        for i in 0...10 { t.point(x - demi + i * demi * 2 / 10, y - 1 - i, cuirSombre) }
        let sac = (x: x + demi - 3, y: max(1, y - 19))
        for dx in 0..<10 { for dy in 0..<8 where !(dy == 0 && (dx == 0 || dx == 9)) { t.point(sac.x + dx, sac.y + dy, dy > 4 || dx == 9 ? cuirSombre : cuir) } }
        for dx in 2..<8 { t.point(sac.x + dx, sac.y + 8, creme); t.point(sac.x + dx, sac.y + 9, creme) }
        t.point(sac.x + 5, sac.y + 9, rouge)
        t.point(sac.x + 4, sac.y + 4, or); t.point(sac.x + 5, sac.y + 4, or)
    }

    /// Elle pousse avec les jours passés ensemble : une pousse, puis des feuilles, puis une fleur.
    private static func plante(_ taille: Int, _ t: inout Calque2D) {
        for i in 0..<8 { for c in -(4 + i / 3)...(4 + i / 3) { t.point(28 + c, i, i > 5 ? orangeSombre : c > 2 ? orangeSombre : orange) } }
        let hauteur = [5, 10, 15][min(max(taille, 1), 3) - 1]
        for i in 0..<hauteur { t.point(28, 8 + i, vertSombre) }
        for (i, y) in stride(from: 10, to: 8 + hauteur, by: 4).enumerated() {
            let s = i % 2 == 0 ? 1 : -1
            for k in 1...5 { t.point(28 + s * k, y + (k + 1) / 2, vert); if k > 1, k < 5 { t.point(28 + s * k, y + (k + 1) / 2 + 1, vert) } }
        }
        let y = 8 + hauteur
        if taille >= 3 {
            for (dx, dy) in [(0, 3), (0, -1), (3, 1), (-3, 1), (2, 3), (-2, 3), (2, -1), (-2, -1)] {
                for (ex, ey) in [(0, 0), (1, 0), (0, 1), (1, 1)] { t.point(27 + dx + ex, y + dy + ey, rose) }
            }
            for (ex, ey) in [(0, 0), (1, 0), (0, 1), (1, 1), (-1, 0), (0, -1)] { t.point(28 + ex, y + 1 + ey, or) }
        } else {
            for c in -2...2 { t.point(28 + c, y + abs(c) / 2, vert); t.point(28 + c, y + 1 + abs(c) / 2, vert) }
        }
    }
}

// MARK: - Les petits objets du courrier

/// Les petits dessins du courrier et des rappels : tenus par elle, posés sur le Dock ou montrés dans un bouton.
enum PetitObjet: String, CaseIterable, Sendable {
    case lettre, postIt, cartePostale, avion, bouteille, journal, verre, main

    init(_ papier: Papier) {
        self = switch papier {
        case .lettre: .lettre
        case .postIt: .postIt
        case .cartePostale: .cartePostale
        case .avion: .avion
        case .bouteille: .bouteille
        }
    }

    static let teintes: [Character: Teinte] = [
        "c": Teinte(0xF6EFE0), "C": Teinte(0xD8CBB0), "r": Teinte(0xD9364A), "R": Teinte(0xA3203A), "j": Teinte(0xFFE07A),
        "J": Teinte(0xE3B84A), "b": Teinte(0x7FC4F2), "B": Teinte(0x4A8FD0), "v": Teinte(0x4FAE5B), "V": Teinte(0x2F7F45),
        "w": Teinte(0xFFFFFF), "n": Teinte(0x35408F), "m": Teinte(0xA9713F), "g": Teinte(0x8A8FA8), "o": Teinte(0xF28A2E),
        "p": Teinte(0xFFC9A3), "P": Teinte(0xE79A72),
    ]

    var taille: (Int, Int) { (motif.first?.count ?? 0, motif.count) }

    var motif: [String] {
        switch self {
        case .lettre: [
            "CccccccccccccccC",
            "cCccccccccccccCc",
            "ccCccccccccccCcc",
            "cccCccccccccCccc",
            "ccccCccrrccCcccc",
            "cccccCrrrrCccccc",
            "ccccCcrrRrcCcccc",
            "cccCcccrrcccCccc",
            "ccCccccccccccCcc",
            "cCccccccccccccCc",
            "CCCCCCCCCCCCCCCC"]
        case .postIt: [
            "JJJJJJJJJJJJ",
            "jjjjjjjjjjjj",
            "jnnnnnnnnjjj",
            "jjjjjjjjjjjj",
            "jnnnnnjjjjjj",
            "jjjjjjjjjjjj",
            "jnnnnnnnjjjj",
            "jjjjjjjjjjjj",
            "jjjjjjjjjjJJ",
            "jjjjjjjjjJw ",
            "jjjjjjjjjw  "]
        case .cartePostale: [
            "wwwwwwwwwwwwwwwwww",
            "wbbbbbbbbbbbbbbbbw",
            "wbbbbbbbbbbbbjjbbw",
            "wbwwwbbbbbbbjjjjbw",
            "wbbbbbbbbbbbjjjjbw",
            "wbbbbbvbbbbbbjjbbw",
            "wbbbbvvvbbbvbbbbbw",
            "wBBBvvvvvBvvvBBBBw",
            "wBBBBBBBBBBBBBBBBw",
            "wccccccccccccccccw",
            "wcccccccccccccCccw",
            "wwwwwwwwwwwwwwwwww"]
        case .avion: [
            "               w",
            "            wwwC",
            "         wwwwwC ",
            "      wwwwwwCC  ",
            "   wwwwwwwCwwC  ",
            "wwwwwwwwCCwwC   ",
            "  CCwwCCwwwwC   ",
            "    CCCwwwwC    ",
            "    Cg CwwwC    ",
            "    g    CwC    ",
            "          C     "]
        case .bouteille: [
            "   mm   ",
            "   mm   ",
            "  bwbb  ",
            "  bwbb  ",
            " bbwbbb ",
            "bbwbbbbb",
            "bwccccbb",
            "bwcrrcbb",
            "bbccccbb",
            "bbcrrcbb",
            "bbccccbB",
            "bbbbbbBB",
            " bBBBBB "]
        case .journal: [
            "cccccccccccccccc",
            "cnnnnnnnnnnnnnnc",
            "cnnnnnnnnnnnnnnc",
            "cccccccccccccccc",
            "cbbbbbbcgggggggc",
            "cbbvbbbccccccccc",
            "cbvvvbbcgggggggc",
            "cvvvvvbccccccccc",
            "cccccccccgggggcc",
            "cggggggcccccccCC",
            "ccccccccgggggcC ",
            "CCCCCCCCCCCCCC  "]
        case .verre: [
            "g       g",
            "g       g",
            "gwbbbbbbg",
            "gwbBbbbbg",
            "gwbbbbBbg",
            "gwbbbbbbg",
            "gwbBbbbbg",
            " gbbbbbg ",
            " ggggggg "]
        case .main: [
            "   pp pp   ",
            "   pp pp pp",
            "   pp pp pp",
            "   pppppPpp",
            "pp ppppppPp",
            "pppppppppPp",
            " ppppppppP ",
            "  pppppppP ",
            "   pppppP  ",
            "   bbbbbB  ",
            "   bbbbbB  "]
        }
    }

    private static var cache: [PetitObjet: CGImage] = [:]

    /// Le dessin seul, avec son contour, rogné.
    var image: CGImage? {
        if let connue = Self.cache[self] { return connue }
        let (l, h) = taille
        var toile = Toile(largeur: l + 2, hauteur: h + 2, decalage: 1)
        toile.ajouter { $0.motif(motif, 0, 1, Self.teintes) }
        let image = toile.image
        Self.cache[self] = image
        return image
    }
}

// MARK: - La toile

/// Une couleur opaque, écrite 0xRRVVBB.
struct Teinte: Equatable {
    var r: UInt8, v: UInt8, b: UInt8
    init(_ code: UInt32) {
        r = UInt8(code >> 16 & 255)
        v = UInt8(code >> 8 & 255)
        b = UInt8(code & 255)
    }
}

/// Un objet en cours de dessin : des pixels sans ordre, en coordonnées de la grille.
struct Calque2D {
    fileprivate(set) var points: [SIMD2<Int>: Teinte] = [:]

    mutating func point(_ x: Int, _ y: Int, _ teinte: Teinte) { points[SIMD2(x, y)] = teinte }

    /// Un petit dessin écrit en texte, la première ligne en haut ; `y` est la ligne du bas.
    mutating func motif(_ lignes: [String], _ x: Int, _ y: Int, _ teintes: [Character: Teinte]) {
        for (i, ligne) in lignes.enumerated() {
            for (j, signe) in ligne.enumerated() { if let teinte = teintes[signe] { point(x + j, y + lignes.count - 1 - i, teinte) } }
        }
    }
}

/// Une image de pixels où l'on pose des objets, chacun entouré d'un contour sombre.
struct Toile {
    let largeur: Int, hauteur: Int, decalage: Int
    private var octets: [UInt8]

    init(largeur: Int, hauteur: Int, decalage: Int = 0) {
        (self.largeur, self.hauteur, self.decalage) = (largeur, hauteur, decalage)
        octets = [UInt8](repeating: 0, count: largeur * hauteur * 4)
    }

    mutating func ajouter(contour: Teinte? = Teinte(0x1B1D3A), _ dessin: (inout Calque2D) -> Void) {
        var calque = Calque2D()
        dessin(&calque)
        if let contour {
            for p in calque.points.keys {
                for voisin in [SIMD2(p.x + 1, p.y), SIMD2(p.x - 1, p.y), SIMD2(p.x, p.y + 1), SIMD2(p.x, p.y - 1)]
                where calque.points[voisin] == nil { poser(voisin, contour) }
            }
        }
        for (p, teinte) in calque.points { poser(p, teinte) }
    }

    private mutating func poser(_ p: SIMD2<Int>, _ c: Teinte) {
        let x = p.x + decalage
        guard x >= 0, x < largeur, p.y >= 0, p.y < hauteur else { return }
        let i = ((hauteur - 1 - p.y) * largeur + x) * 4
        (octets[i], octets[i + 1], octets[i + 2], octets[i + 3]) = (c.r, c.v, c.b, 255)
    }

    var image: CGImage? {
        var copie = octets
        return copie.withUnsafeMutableBytes { tampon in
            CGContext(data: tampon.baseAddress, width: largeur, height: hauteur, bitsPerComponent: 8, bytesPerRow: largeur * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?
                .makeImage()
        }
    }
}
