import CoreGraphics
import Foundation

// Nettoyage des planches Gemini : une planche montre une ou plusieurs vues de la créature sur fond
// vert #00FF00, en faux pixel art agrandi d'un facteur souvent non entier. On retrouve la taille d'un
// « gros pixel », on relit chaque gros pixel d'une seule couleur, puis on pose chaque vue dans une
// grille 56 × 56.

public let tailleGrille = 56

public enum Pixel: Equatable, Sendable {
    case vide
    case corps(r: UInt8, v: UInt8, b: UInt8)
    case lueur
    case verre
}

/// Grille de pixels, origine en haut à gauche, rangée après rangée.
public struct Grille: Equatable, Sendable {
    public let largeur: Int
    public let hauteur: Int
    public var pixels: [Pixel]

    public init(largeur: Int, hauteur: Int, pixels: [Pixel]) {
        self.largeur = largeur
        self.hauteur = hauteur
        self.pixels = pixels
    }
}

public struct VueNettoyee: Sendable {
    /// `tailleGrille` × `tailleGrille`, pieds sur la dernière ligne, dessin centré.
    public let grille: Grille
    /// Centres des verres, en pixels de grille, origine en BAS à gauche, triés de gauche à droite.
    public let yeux: [CGPoint]

    public init(grille: Grille, yeux: [CGPoint]) {
        self.grille = grille
        self.yeux = yeux
    }
}

/// Réglages d'une planche que l'outil ne peut pas deviner seul.
public struct Ajustement: Equatable, Sendable {
    /// Hauteur voulue du dessin (vue la plus haute), en pixels de grille. La planche est alors relue à
    /// cette échelle au lieu de sa taille de gros pixel : Gemini change souvent d'échelle d'une image à
    /// l'autre, et certains dessins dépassent la grille.
    public var hauteur: Int?
    /// Rangées de grille effacées en haut du dessin (la main qui tient la créature, par exemple).
    public var rognerHaut: Int
    /// Colonnes de décalage vers la droite (négatif : vers la gauche), pour aligner le corps sur une autre
    /// pose quand un détail collé à lui (des notes, un objet) le décentre.
    public var decalage: Int

    public init(hauteur: Int? = nil, rognerHaut: Int = 0, decalage: Int = 0) {
        self.hauteur = hauteur
        self.rognerHaut = rognerHaut
        self.decalage = decalage
    }
}

public enum ErreurNettoyage: Error, Equatable {
    case nombreDeVues(trouvees: Int, attendues: Int)
    case tropGrande(largeur: Int, hauteur: Int)
}

// MARK: - Classement des couleurs

public func classer(r: UInt8, v: UInt8, b: UInt8) -> Pixel {
    if v > 150 && r < 120 && b < 120 { return .vide }
    if r > 170 && b > 170 && v < 110 { return .verre }
    if b > 170 && v > 150 && r < 120 { return .lueur }
    return .corps(r: r, v: v, b: b)
}

// MARK: - Lecture de l'image

private struct Octets {
    let largeur: Int
    let hauteur: Int
    let donnees: [UInt8]  // RGBA, rangée après rangée

    init(_ image: CGImage) {
        largeur = image.width
        hauteur = image.height
        var tampon = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let contexte = CGContext(
            data: &tampon, width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        contexte.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        donnees = tampon
    }
}

// MARK: - Taille d'un gros pixel

private let seuilChangement = 40
private let minimumDeChangements = 4
private let partDuMaximum = 0.1
private let pasDeTaille = 0.05
private let pasDePhase = 0.25
private let toleranceMax = 1.5
private let toleranceMin = 0.75

private struct Reseau {
    let taille: Double
    let decalageX: Double
    let decalageY: Double
}

/// Positions où la couleur change nettement d'une colonne (ou d'une rangée) à la suivante. Une position
/// ne compte que si le changement touche assez de rangées (ou de colonnes) à la fois : les bords d'un
/// dessin sont longs, les parasites (tramage, artefacts JPEG) sont isolés.
private func changements(_ o: Octets) -> (colonnes: [Int], rangees: [Int]) {
    var parColonne = [Int](repeating: 0, count: o.largeur)
    var parRangee = [Int](repeating: 0, count: o.hauteur)
    o.donnees.withUnsafeBufferPointer { d in
        func different(_ a: Int, _ b: Int) -> Bool {
            abs(Int(d[a]) - Int(d[b])) > seuilChangement
                || abs(Int(d[a + 1]) - Int(d[b + 1])) > seuilChangement
                || abs(Int(d[a + 2]) - Int(d[b + 2])) > seuilChangement
        }
        for y in 0..<o.hauteur {
            let debut = y * o.largeur * 4
            for x in 1..<max(1, o.largeur) where different(debut + (x - 1) * 4, debut + x * 4) {
                parColonne[x] += 1
            }
            if y > 0 {
                let precedente = (y - 1) * o.largeur * 4
                for x in 0..<o.largeur where different(precedente + x * 4, debut + x * 4) { parRangee[y] += 1 }
            }
        }
    }
    func retenues(_ comptes: [Int]) -> [Int] {
        let seuil = max(minimumDeChangements, Int(Double(comptes.max() ?? 0) * partDuMaximum))
        return comptes.indices.filter { comptes[$0] >= seuil }
    }
    return (retenues(parColonne), retenues(parRangee))
}

/// Meilleur alignement des positions sur une grille `decalage + k * taille` : part des positions à
/// la tolérance d'un trait de la grille (±1,5 px, moins pour les petites tailles), et décalage
/// (dans [0, taille[).
private func meilleurAlignement(_ positions: [Int], taille: Double) -> (part: Double, decalage: Double) {
    guard !positions.isEmpty else { return (0, 0) }
    let cases = max(1, Int((taille / pasDePhase).rounded(.up)))
    let tolerance = max(toleranceMin, min(toleranceMax, taille * 0.2))
    let demiFenetre = Int(tolerance / pasDePhase)
    let phases = positions.map { Double($0).truncatingRemainder(dividingBy: taille) }
    var histogramme = [Int](repeating: 0, count: cases)
    for phase in phases { histogramme[min(cases - 1, Int(phase / pasDePhase))] += 1 }
    var meilleureCase = 0
    var meilleurTotal = -1
    for centre in 0..<cases {
        var total = 0
        for k in -demiFenetre...demiFenetre { total += histogramme[(centre + k + cases) % cases] }
        if total > meilleurTotal { (meilleurTotal, meilleureCase) = (total, centre) }
    }
    let centre = (Double(meilleureCase) + 0.5) * pasDePhase
    var somme = 0.0
    var nombre = 0
    for phase in phases {
        var ecart = phase - centre
        if ecart > taille / 2 { ecart -= taille } else if ecart < -taille / 2 { ecart += taille }
        if abs(ecart) <= tolerance { somme += ecart; nombre += 1 }
    }
    let decalage = (centre + somme / Double(max(1, nombre))).truncatingRemainder(dividingBy: taille)
    return (Double(meilleurTotal) / Double(positions.count), decalage < 0 ? decalage + taille : decalage)
}

private func trouverReseau(_ o: Octets) -> Reseau {
    let (colonnes, rangees) = changements(o)
    var meilleur = 0.0
    var scores: [(taille: Double, part: Double, decalage: Double)] = []
    var taille = 3.0
    while taille <= 64.0 + 1e-9 {
        let (part, decalage) = meilleurAlignement(colonnes, taille: taille)
        scores.append((taille, part, decalage))
        meilleur = max(meilleur, part)
        taille += pasDeTaille
    }
    // Plus grande taille dont l'alignement est presque aussi bon que le meilleur ; comme la tolérance
    // laisse un petit plateau de tailles voisines, on prend le milieu de ce plateau.
    let seuil = 0.9 * meilleur
    let fin = scores.lastIndex { $0.part >= seuil } ?? 0
    var debut = fin
    while debut > 0, scores[debut - 1].part >= seuil { debut -= 1 }
    let retenu = scores[(debut + fin) / 2]
    let decalageY = meilleurAlignement(rangees, taille: retenu.taille).decalage
    return Reseau(taille: retenu.taille, decalageX: retenu.decalage, decalageY: decalageY)
}

/// Réseau qui relit le dessin en `hauteur` rangées : chaque gros pixel fait la hauteur du dessin divisée
/// par `hauteur`, et le réseau part du coin haut gauche du dessin. Une rangée (ou une colonne) appartient
/// au dessin si elle a au moins `minimumDeChangements` pixels qui ne sont pas du fond.
private func reseau(_ o: Octets, hauteur: Int) -> Reseau {
    var parRangee = [Int](repeating: 0, count: o.hauteur)
    var parColonne = [Int](repeating: 0, count: o.largeur)
    for y in 0..<o.hauteur {
        for x in 0..<o.largeur {
            let i = (y * o.largeur + x) * 4
            if classer(r: o.donnees[i], v: o.donnees[i + 1], b: o.donnees[i + 2]) != .vide {
                parRangee[y] += 1
                parColonne[x] += 1
            }
        }
    }
    let rangees = parRangee.indices.filter { parRangee[$0] >= minimumDeChangements }
    let gauche = parColonne.firstIndex { $0 >= minimumDeChangements } ?? 0
    guard let haut = rangees.first, let bas = rangees.last, hauteur > 0 else {
        return Reseau(taille: 1, decalageX: 0, decalageY: 0)
    }
    return Reseau(taille: Double(bas - haut + 1) / Double(hauteur), decalageX: Double(gauche), decalageY: Double(haut))
}

/// Taille d'un « gros pixel » Gemini, souvent non entière (21,25 px sur la référence).
public func taillePixel(_ image: CGImage) -> Double {
    trouverReseau(Octets(image)).taille
}

// MARK: - Relecture des gros pixels

private func mediane(_ valeurs: [UInt8]) -> UInt8 {
    valeurs.sorted()[valeurs.count / 2]
}

/// Couleur d'un gros pixel : médiane du tiers central de sa zone.
private func echantillon(_ o: Octets, x: Double, y: Double, taille: Double) -> Pixel {
    let x0 = max(0, Int((x + taille / 3).rounded()))
    let y0 = max(0, Int((y + taille / 3).rounded()))
    let x1 = min(o.largeur, max(x0 + 1, Int((x + 2 * taille / 3).rounded())))
    let y1 = min(o.hauteur, max(y0 + 1, Int((y + 2 * taille / 3).rounded())))
    guard x0 < x1, y0 < y1 else { return .vide }
    var rouges: [UInt8] = [], verts: [UInt8] = [], bleus: [UInt8] = []
    for py in y0..<y1 {
        for px in x0..<x1 {
            let i = (py * o.largeur + px) * 4
            rouges.append(o.donnees[i]); verts.append(o.donnees[i + 1]); bleus.append(o.donnees[i + 2])
        }
    }
    return classer(r: mediane(rouges), v: mediane(verts), b: mediane(bleus))
}

/// La planche entière, un `Pixel` par gros pixel (on commence un gros pixel avant le premier trait).
private func grillePlanche(_ o: Octets, _ reseau: Reseau) -> [[Pixel]] {
    let s = reseau.taille
    let debutX = reseau.decalageX - s
    let debutY = reseau.decalageY - s
    let colonnes = Int(((Double(o.largeur) - debutX) / s).rounded(.up))
    let rangees = Int(((Double(o.hauteur) - debutY) / s).rounded(.up))
    return (0..<rangees).map { j in
        (0..<colonnes).map { i in
            echantillon(o, x: debutX + Double(i) * s, y: debutY + Double(j) * s, taille: s)
        }
    }
}

// MARK: - Nettoyage de la planche

private let tachesIgnorees = 3

private func voisins(_ x: Int, _ y: Int, diagonales: Bool) -> [(Int, Int)] {
    var liste = [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]
    if diagonales { liste += [(x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1), (x + 1, y + 1)] }
    return liste
}

private func estVerdatre(_ pixel: Pixel) -> Bool {
    guard case let .corps(r, v, b) = pixel else { return false }
    return Int(v) > Int(r) + 10 && Int(v) > Int(b) + 5
}

/// Efface la frange verte laissée par le fond : un pixel dont le vert domine, relié au fond de proche
/// en proche, devient vide (le corps bleu nuit et le contour de la créature ne sont pas verdâtres).
private func effacerFrangeVerte(_ planche: inout [[Pixel]]) {
    var change = true
    while change {
        change = false
        for y in planche.indices {
            for x in planche[y].indices where estVerdatre(planche[y][x]) {
                let toucheLeFond = voisins(x, y, diagonales: false).contains { vx, vy in
                    vy < 0 || vy >= planche.count || vx < 0 || vx >= planche[y].count || planche[vy][vx] == .vide
                }
                if toucheLeFond { planche[y][x] = .vide; change = true }
            }
        }
    }
}

/// Efface les `rangees` premières rangées non vides de la planche.
private func rogner(_ planche: inout [[Pixel]], rangees: Int) {
    guard rangees > 0, let haut = planche.firstIndex(where: { $0.contains { !estVide($0) } }) else { return }
    for y in haut..<min(planche.count, haut + rangees) {
        planche[y] = [Pixel](repeating: .vide, count: planche[y].count)
    }
}

/// Efface les petites taches isolées (au plus `tachesIgnorees` pixels, voisins en diagonale compris).
private func effacerPetitesTaches(_ planche: inout [[Pixel]]) {
    var vu = planche.map { [Bool](repeating: false, count: $0.count) }
    for y in planche.indices {
        for x in planche[y].indices where planche[y][x] != .vide && !vu[y][x] {
            var tache = [(x, y)]
            var pile = [(x, y)]
            vu[y][x] = true
            while let (cx, cy) = pile.popLast() {
                for (vx, vy) in voisins(cx, cy, diagonales: true)
                where vy >= 0 && vy < planche.count && vx >= 0 && vx < planche[vy].count
                    && planche[vy][vx] != .vide && !vu[vy][vx] {
                    vu[vy][vx] = true
                    tache.append((vx, vy))
                    pile.append((vx, vy))
                }
            }
            if tache.count <= tachesIgnorees { for (tx, ty) in tache { planche[ty][tx] = .vide } }
        }
    }
}

// MARK: - Vues

private func estVide(_ pixel: Pixel) -> Bool { pixel == .vide }

/// Groupes de colonnes non vides, séparés par au moins une colonne vide.
private func groupesDeColonnes(_ planche: [[Pixel]]) -> [Range<Int>] {
    let largeur = planche.first?.count ?? 0
    var groupes: [Range<Int>] = []
    var debut: Int?
    for x in 0...largeur {
        let plein = x < largeur && planche.contains { !estVide($0[x]) }
        if plein, debut == nil { debut = x }
        if !plein, let d = debut { groupes.append(d..<x); debut = nil }
    }
    return groupes
}

/// Un petit morceau détaché (symbole, notes de musique qui flottent à côté du personnage) : au plus ce nombre
/// de colonnes (un personnage en fait au moins 15).
private let largeurMorceau = 14

/// Une vue : ses colonnes, et celles de son corps (le plus large de ses morceaux), qui sera centré.
private struct ColonnesVue {
    var colonnes: Range<Int>
    var corps: Range<Int>
}

/// Tant qu'il y a trop de groupes, rattache le plus étroit (s'il est assez petit) à son voisin le plus proche.
private func regrouper(_ groupesDeDepart: [Range<Int>], en attendues: Int) -> [ColonnesVue] {
    var groupes = groupesDeDepart.map { ColonnesVue(colonnes: $0, corps: $0) }
    while groupes.count > attendues, groupes.count > 1,
          let i = groupes.indices.min(by: { groupes[$0].colonnes.count < groupes[$1].colonnes.count }),
          groupes[i].colonnes.count <= largeurMorceau {
        let ecartGauche = i > 0 ? groupes[i].colonnes.lowerBound - groupes[i - 1].colonnes.upperBound : Int.max
        let ecartDroite = i < groupes.count - 1 ? groupes[i + 1].colonnes.lowerBound - groupes[i].colonnes.upperBound : Int.max
        let voisin = ecartGauche <= ecartDroite ? i - 1 : i + 1
        let (a, b) = (groupes[i], groupes[voisin])
        let fusion = ColonnesVue(
            colonnes: min(a.colonnes.lowerBound, b.colonnes.lowerBound)..<max(a.colonnes.upperBound, b.colonnes.upperBound),
            corps: a.corps.count >= b.corps.count ? a.corps : b.corps)
        groupes[min(i, voisin)] = fusion
        groupes.remove(at: max(i, voisin))
    }
    return groupes
}

private func recadrer(_ planche: [[Pixel]], colonnes: Range<Int>) -> [[Pixel]] {
    let rangees = planche.indices.filter { y in colonnes.contains { !estVide(planche[y][$0]) } }
    return (rangees[0]...rangees[rangees.count - 1]).map { Array(planche[$0][colonnes]) }
}

/// Pose le dessin en bas de la grille, le corps au milieu (`debutCorps`, `largeurCorps` : en colonnes du dessin ;
/// par défaut tout le dessin).
private func poser(_ dessin: [[Pixel]], debutCorps: Int = 0, largeurCorps: Int? = nil, decalage: Int = 0) throws -> Grille {
    let hauteur = dessin.count
    let largeur = dessin[0].count
    let x0 = (tailleGrille - (largeurCorps ?? largeur)) / 2 - debutCorps + decalage
    guard x0 >= 0, x0 + largeur <= tailleGrille, hauteur <= tailleGrille else {
        throw ErreurNettoyage.tropGrande(largeur: largeur, hauteur: hauteur)
    }
    var pixels = [Pixel](repeating: .vide, count: tailleGrille * tailleGrille)
    let y0 = tailleGrille - hauteur
    for (y, rangee) in dessin.enumerated() {
        for (x, pixel) in rangee.enumerated() { pixels[(y0 + y) * tailleGrille + x0 + x] = pixel }
    }
    return Grille(largeur: tailleGrille, hauteur: tailleGrille, pixels: pixels)
}

/// Centres des groupes connexes (4 voisins) de verres, origine en bas à gauche, triés par x puis y.
private func trouverYeux(_ grille: Grille) -> [CGPoint] {
    let n = grille.largeur
    var vu = [Bool](repeating: false, count: grille.pixels.count)
    var yeux: [CGPoint] = []
    for depart in grille.pixels.indices where grille.pixels[depart] == .verre && !vu[depart] {
        var pile = [depart]
        vu[depart] = true
        var (xMin, xMax, yMin, yMax) = (n, 0, grille.hauteur, 0)
        while let i = pile.popLast() {
            let (x, y) = (i % n, i / n)
            xMin = min(xMin, x); xMax = max(xMax, x); yMin = min(yMin, y); yMax = max(yMax, y)
            for (vx, vy) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)] where vx >= 0 && vx < n && vy >= 0 && vy < grille.hauteur {
                let voisin = vy * n + vx
                if grille.pixels[voisin] == .verre && !vu[voisin] { vu[voisin] = true; pile.append(voisin) }
            }
        }
        yeux.append(CGPoint(x: Double(xMin + xMax + 1) / 2, y: Double(grille.hauteur) - Double(yMin + yMax + 1) / 2))
    }
    return yeux.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
}

/// Nettoie une planche : les vues sont rendues de gauche à droite.
public func nettoyer(_ image: CGImage, vues attendues: Int, ajustement: Ajustement = Ajustement()) throws -> [VueNettoyee] {
    let octets = Octets(image)
    let reseau = ajustement.hauteur.map { reseau(octets, hauteur: $0) } ?? trouverReseau(octets)
    var planche = grillePlanche(octets, reseau)
    effacerFrangeVerte(&planche)
    rogner(&planche, rangees: ajustement.rognerHaut)
    effacerPetitesTaches(&planche)
    let groupes = regrouper(groupesDeColonnes(planche), en: attendues)
    guard groupes.count == attendues else {
        throw ErreurNettoyage.nombreDeVues(trouvees: groupes.count, attendues: attendues)
    }
    return try groupes.map { vue in
        let grille = try poser(recadrer(planche, colonnes: vue.colonnes),
                               debutCorps: vue.corps.lowerBound - vue.colonnes.lowerBound, largeurCorps: vue.corps.count,
                               decalage: ajustement.decalage)
        return VueNettoyee(grille: grille, yeux: trouverYeux(grille))
    }
}

// MARK: - Images

private let couleurVerre: [UInt8] = [0x14, 0x1A, 0x2E, 255]

private func image(_ grille: Grille, octets: (Pixel) -> [UInt8]) -> CGImage {
    var tampon: [UInt8] = []
    tampon.reserveCapacity(grille.pixels.count * 4)
    for pixel in grille.pixels { tampon.append(contentsOf: octets(pixel)) }
    return CGImage(
        width: grille.largeur, height: grille.hauteur, bitsPerComponent: 8, bitsPerPixel: 32,
        bytesPerRow: grille.largeur * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
        provider: CGDataProvider(data: Data(tampon) as CFData)!, decode: nil, shouldInterpolate: false,
        intent: .defaultIntent
    )!
}

/// `corps` : le dessin (verres en bleu nuit, lueur transparente). `lueur` : la lueur en blanc opaque.
public func images(de vue: VueNettoyee) -> (corps: CGImage, lueur: CGImage) {
    let corps = image(vue.grille) { pixel in
        switch pixel {
        case let .corps(r, v, b): [r, v, b, 255]
        case .verre: couleurVerre
        case .vide, .lueur: [0, 0, 0, 0]
        }
    }
    let lueur = image(vue.grille) { $0 == .lueur ? [255, 255, 255, 255] : [0, 0, 0, 0] }
    return (corps, lueur)
}
