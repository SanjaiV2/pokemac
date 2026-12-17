import CoreGraphics
import Foundation
import NettoyageImages
import Testing

@Suite("Nettoyage des planches")
struct NettoyageTests {
    private let paletteCorps: [Pixel] = [.corps(r: 32, v: 54, b: 86), .corps(r: 12, v: 19, b: 35), .corps(r: 200, v: 60, b: 60)]

    // MARK: - Fabrication des planches de test

    /// Grille pseudo-aléatoire dont les quatre bords sont pleins (le recadrage ne change donc rien).
    private func grille(largeur: Int, hauteur: Int, graine: Int) -> [[Pixel]] {
        (0..<hauteur).map { y in
            (0..<largeur).map { x in
                let bord = x == 0 || y == 0 || x == largeur - 1 || y == hauteur - 1
                let h = (x &* 73_856_093) ^ (y &* 19_349_663) ^ (graine &* 83_492_791)
                let n = (h & 0xFFFF) % 8
                if !bord && n < 2 { return .vide }
                return paletteCorps[n % 3]
            }
        }
    }

    private func couleur(_ pixel: Pixel) -> (Int, Int, Int) {
        switch pixel {
        case .vide: (0, 255, 0)
        case let .corps(r, v, b): (Int(r), Int(v), Int(b))
        case .lueur: (0, 229, 255)
        case .verre: (255, 0, 255)
        }
    }

    /// Agrandit des grilles côte à côte (`ecart` gros pixels de fond entre elles, 1 autour) sur fond vert.
    /// `degrade` remplace le vert uni par un dégradé de gauche à droite, du vert vif vers un vert terne
    /// (60, 130, 60). `parasites` sème des points très contrastés à l'intérieur des gros pixels (tramage, artefacts JPEG).
    private func planche(grilles: [[[Pixel]]], echelle: Double, decalage: Int, bruit: Int, ecart: Int = 3, parasites: Bool = false, degrade: Bool = false) -> CGImage {
        let colonnes = 2 + grilles.map { $0[0].count }.reduce(0, +) + ecart * (grilles.count - 1)
        let lignes = 2 + (grilles.map(\.count).max() ?? 0)
        let largeur = decalage * 2 + Int((Double(colonnes) * echelle).rounded(.up))
        let hauteur = decalage * 2 + Int((Double(lignes) * echelle).rounded(.up))
        var octets = [UInt8](repeating: 0, count: largeur * hauteur * 4)
        var graine: UInt64 = 12345
        func bruite(_ valeur: Int) -> UInt8 {
            graine = graine &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            let ecart = bruit == 0 ? 0 : Int((graine >> 33) % UInt64(2 * bruit + 1)) - bruit
            return UInt8(min(255, max(0, valeur + ecart)))
        }
        func remplir(colonne: Int, ligne: Int, pixel: Pixel) {
            let (r, v, b) = couleur(pixel)
            let x0 = decalage + Int((Double(colonne) * echelle).rounded())
            let x1 = decalage + Int((Double(colonne + 1) * echelle).rounded())
            let y0 = decalage + Int((Double(ligne) * echelle).rounded())
            let y1 = decalage + Int((Double(ligne + 1) * echelle).rounded())
            for y in y0..<min(y1, hauteur) {
                for x in x0..<min(x1, largeur) {
                    let i = (y * largeur + x) * 4
                    let parasite = parasites && (x &* 7919 &+ y &* 104_729) % 37 == 0
                    octets[i] = bruite(parasite ? (r > 128 ? 0 : 255) : r)
                    octets[i + 1] = bruite(parasite ? (v > 128 ? 0 : 255) : v)
                    octets[i + 2] = bruite(parasite ? (b > 128 ? 0 : 255) : b)
                    octets[i + 3] = 255
                }
            }
        }
        for i in stride(from: 0, to: octets.count, by: 4) {
            let t = degrade ? Double((i / 4) % largeur) / Double(largeur) : 0
            octets[i] = bruite(Int(60 * t)); octets[i + 1] = bruite(255 - Int(125 * t))
            octets[i + 2] = bruite(Int(60 * t)); octets[i + 3] = 255
        }
        var colonne = 1
        for g in grilles {
            for (y, rangee) in g.enumerated() {
                for (x, pixel) in rangee.enumerated() { remplir(colonne: colonne + x, ligne: 1 + y, pixel: pixel) }
            }
            colonne += g[0].count + ecart
        }
        let fournisseur = CGDataProvider(data: Data(octets) as CFData)!
        return CGImage(
            width: largeur, height: hauteur, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: largeur * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: fournisseur, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        )!
    }

    /// Ce que `nettoyer` doit donner : le dessin recadré, posé en bas au centre de `tailleGrille` × `tailleGrille`.
    /// `x0` : colonne où commence le dessin (par défaut, centré).
    private func attendue(_ g: [[Pixel]], x0 depart: Int? = nil) -> Grille {
        var pixels = [Pixel](repeating: .vide, count: tailleGrille * tailleGrille)
        let x0 = depart ?? (tailleGrille - g[0].count) / 2
        let y0 = tailleGrille - g.count
        for (y, rangee) in g.enumerated() {
            for (x, pixel) in rangee.enumerated() { pixels[(y0 + y) * tailleGrille + x0 + x] = pixel }
        }
        return Grille(largeur: tailleGrille, hauteur: tailleGrille, pixels: pixels)
    }

    private var troisGrilles: [[[Pixel]]] {
        [grille(largeur: 20, hauteur: 30, graine: 1), grille(largeur: 25, hauteur: 18, graine: 2), grille(largeur: 12, hauteur: 40, graine: 3)]
    }

    // MARK: - classer

    @Test func classerReconnaitLeFondLesVerresLaLueurEtLeCorps() {
        #expect(classer(r: 0, v: 255, b: 0) == .vide)
        #expect(classer(r: 40, v: 200, b: 60) == .vide)
        #expect(classer(r: 255, v: 0, b: 255) == .verre)
        #expect(classer(r: 0, v: 229, b: 255) == .lueur)
        #expect(classer(r: 20, v: 30, b: 80) == .corps(r: 20, v: 30, b: 80))
    }

    // MARK: - taillePixel

    @Test(arguments: [(7.0, 12), (10.0, 12), (21.25, 12)])
    func laTailleDuPixelEstRetrouvee(echelle: Double, bruit: Int) {
        let image = planche(grilles: troisGrilles, echelle: echelle, decalage: 3, bruit: bruit)
        #expect(abs(taillePixel(image) - echelle) <= 0.05)
    }

    // MARK: - nettoyer

    @Test(arguments: [7.0, 21.25])
    func troisVuesRedonnentLesGrillesDOrigine(echelle: Double) throws {
        let grilles = troisGrilles
        let vues = try nettoyer(planche(grilles: grilles, echelle: echelle, decalage: 3, bruit: 0), vues: 3)
        #expect(vues.count == 3)
        for (vue, origine) in zip(vues, grilles) { #expect(vue.grille == attendue(origine)) }
    }

    @Test func lesCouleursBruiteesResteProchesDesOriginales() throws {
        let grilles = troisGrilles
        let vues = try nettoyer(planche(grilles: grilles, echelle: 7, decalage: 3, bruit: 12), vues: 3)
        for (vue, origine) in zip(vues, grilles) {
            for (obtenu, voulu) in zip(vue.grille.pixels, attendue(origine).pixels) {
                switch (obtenu, voulu) {
                case let (.corps(r1, v1, b1), .corps(r2, v2, b2)):
                    #expect(abs(Int(r1) - Int(r2)) <= 12 && abs(Int(v1) - Int(v2)) <= 12 && abs(Int(b1) - Int(b2)) <= 12)
                default:
                    #expect(obtenu == voulu)
                }
            }
        }
    }

    @Test func lesCentresDesVerresSontEnPixelsDeGrilleOrigineEnBas() throws {
        var g = grille(largeur: tailleGrille, hauteur: tailleGrille, graine: 4)
        for (x0, y0) in [(10, 12), (20, 12)] {
            for dy in 0..<2 { for dx in 0..<2 { g[y0 + dy][x0 + dx] = .verre } }
        }
        let vues = try nettoyer(planche(grilles: [g], echelle: 7, decalage: 3, bruit: 0), vues: 1)
        #expect(vues[0].yeux == [CGPoint(x: 11, y: CGFloat(tailleGrille) - 13), CGPoint(x: 21, y: CGFloat(tailleGrille) - 13)])
    }

    @Test func unNombreDeVuesInattenduEstRefuse() {
        let image = planche(grilles: Array(troisGrilles.prefix(2)), echelle: 7, decalage: 3, bruit: 0)
        #expect(throws: ErreurNettoyage.nombreDeVues(trouvees: 2, attendues: 3)) { try nettoyer(image, vues: 3) }
    }

    @Test func uneVueTropGrandeEstRefusee() {
        let hauteur = tailleGrille + 2
        let image = planche(grilles: [grille(largeur: 20, hauteur: hauteur, graine: 5)], echelle: 7, decalage: 3, bruit: 0)
        #expect(throws: ErreurNettoyage.tropGrande(largeur: 20, hauteur: hauteur)) { try nettoyer(image, vues: 1) }
    }

    // MARK: - Ajustements

    /// Double chaque pixel en largeur et en hauteur (un dessin deux fois plus fin, même aspect).
    private func doublee(_ g: [[Pixel]]) -> [[Pixel]] {
        g.flatMap { rangee in
            let large = rangee.flatMap { [$0, $0] }
            return [large, large]
        }
    }

    @Test(arguments: [7.0, 10.0])
    func uneHauteurImposeeRelitLaPlancheACetteEchelle(echelle: Double) throws {
        let dessin = grille(largeur: 12, hauteur: 20, graine: 8)
        let image = planche(grilles: [doublee(dessin)], echelle: echelle, decalage: 3, bruit: 0)
        let vues = try nettoyer(image, vues: 1, ajustement: Ajustement(hauteur: 20))
        #expect(vues[0].grille == attendue(dessin))
    }

    @Test func uneVueTropHauteEstAccepteeAvecUneHauteurImposee() throws {
        let image = planche(grilles: [grille(largeur: 20, hauteur: 64, graine: 9)], echelle: 7, decalage: 3, bruit: 0)
        #expect(throws: ErreurNettoyage.tropGrande(largeur: 20, hauteur: 64)) { try nettoyer(image, vues: 1) }
        let grille = try nettoyer(image, vues: 1, ajustement: Ajustement(hauteur: 48))[0].grille
        let rangeesPleines = (0..<grille.hauteur).filter { y in
            (0..<grille.largeur).contains { grille.pixels[y * grille.largeur + $0] != .vide }
        }
        #expect(rangeesPleines.count == 48)
    }

    @Test func lesRangeesRogneesEnHautDisparaissent() throws {
        let corps = grille(largeur: 16, hauteur: 24, graine: 10)
        let main = grille(largeur: 22, hauteur: 5, graine: 11)
        // La main dépasse du corps à droite et le touche : une seule vue.
        let dessin = main + corps.map { $0 + [Pixel](repeating: .vide, count: 6) }
        let vues = try nettoyer(planche(grilles: [dessin], echelle: 7, decalage: 3, bruit: 0), vues: 1, ajustement: Ajustement(rognerHaut: 5))
        #expect(vues[0].grille == attendue(corps))
    }

    @Test func unPetitSymboleDetacheResteAvecLaVueLaPlusProche() throws {
        let corps = grille(largeur: 16, hauteur: 24, graine: 12)
        let autre = grille(largeur: 16, hauteur: 24, graine: 13)
        // Un symbole de 4 × 4 flotte à droite du premier corps, séparé de lui par une colonne vide.
        let symbole = grille(largeur: 4, hauteur: 4, graine: 14).map { $0.map { $0 == .vide ? Pixel.corps(r: 20, v: 30, b: 40) : $0 } }
        let vide = [Pixel](repeating: .vide, count: 5)
        let premier = corps.enumerated().map { y, rangee in rangee + (y < 4 ? [.vide] + symbole[y] : vide) }
        let vues = try nettoyer(planche(grilles: [premier, autre], echelle: 7, decalage: 3, bruit: 0, ecart: 8), vues: 2)
        #expect(vues.count == 2)
        // C'est le corps (16 colonnes) qui est centré, pas le corps et son symbole.
        #expect(vues[0].grille == attendue(premier, x0: (tailleGrille - 16) / 2))
        #expect(vues[1].grille == attendue(autre))
    }

    @Test func unDecalageDeplaceLeDessinDansLaGrille() throws {
        let dessin = grille(largeur: 16, hauteur: 24, graine: 15)
        let vues = try nettoyer(planche(grilles: [dessin], echelle: 7, decalage: 3, bruit: 0), vues: 1, ajustement: Ajustement(decalage: 3))
        #expect(vues[0].grille == attendue(dessin, x0: (tailleGrille - 16) / 2 + 3))
    }

    // MARK: - Robustesse

    @Test func desParasitesDansLesGrosPixelsNeFontPasChoisirUneToutePetiteTaille() throws {
        let grilles = troisGrilles
        let image = planche(grilles: grilles, echelle: 7, decalage: 3, bruit: 6, parasites: true)
        #expect(abs(taillePixel(image) - 7) <= 0.05)
        #expect(try nettoyer(image, vues: 3).count == 3)
    }

    @Test func uneFrangeVerteAutourDuPersonnageDisparait() throws {
        let dessin = grille(largeur: 14, hauteur: 16, graine: 6)
        let interieur: Pixel = .corps(r: 100, v: 140, b: 100)
        let exterieur: Pixel = .corps(r: 60, v: 120, b: 60)
        func entourer(_ g: [[Pixel]], de pixel: Pixel) -> [[Pixel]] {
            let ligne = [Pixel](repeating: pixel, count: g[0].count + 2)
            return [ligne] + g.map { [pixel] + $0 + [pixel] } + [ligne]
        }
        let avecFrange = entourer(entourer(dessin, de: interieur), de: exterieur)
        let vues = try nettoyer(planche(grilles: [avecFrange], echelle: 7, decalage: 3, bruit: 0), vues: 1)
        #expect(vues[0].grille == attendue(dessin))
    }

    @Test func deuxVuesQuiSeTouchentSontRefusees() {
        let image = planche(grilles: Array(troisGrilles.prefix(2)), echelle: 7, decalage: 3, bruit: 0, ecart: 0)
        #expect(throws: ErreurNettoyage.nombreDeVues(trouvees: 1, attendues: 2)) { try nettoyer(image, vues: 2) }
    }

    @Test func unePetiteTacheIsoleeSousLesPiedsEstIgnoree() throws {
        let dessin = grille(largeur: 20, hauteur: 30, graine: 7)
        let avecOmbre = dessin + [[Pixel](repeating: .vide, count: 20)] + [[.vide, .vide, .corps(r: 12, v: 19, b: 35)] + [Pixel](repeating: .vide, count: 17)]
        let vues = try nettoyer(planche(grilles: [avecOmbre], echelle: 7, decalage: 3, bruit: 0), vues: 1)
        #expect(vues[0].grille == attendue(dessin))
    }

    @Test func unPointPerduEntreDeuxVuesNEnFaitPasUneTroisieme() throws {
        let grilles = Array(troisGrilles.prefix(2))
        let point: [[Pixel]] = [[.corps(r: 12, v: 19, b: 35)]]
        let vues = try nettoyer(planche(grilles: [grilles[0], point, grilles[1]], echelle: 7, decalage: 3, bruit: 0), vues: 2)
        #expect(vues.map(\.grille) == grilles.map { attendue($0) })
    }

    @Test func unFondEnDegradeNeLaisseAucunPixelVert() throws {
        let grilles = troisGrilles
        let vues = try nettoyer(planche(grilles: grilles, echelle: 7, decalage: 3, bruit: 4, degrade: true), vues: 3)
        for (vue, origine) in zip(vues, grilles) {
            #expect(vue.grille.pixels.map { $0 == .vide } == attendue(origine).pixels.map { $0 == .vide })
            #expect(!vue.grille.pixels.contains { pixel in
                if case let .corps(r, v, b) = pixel { return v > r && v > b }
                return false
            })
        }
    }

    @Test func uneFrangeVerteTresFaibleDisparaitMaisLeCorpsLeContourEtLaLueurRestent() throws {
        var dessin = grille(largeur: 14, hauteur: 16, graine: 8)
        dessin[3][3] = .lueur
        dessin[4][3] = .corps(r: 5, v: 228, b: 253)
        dessin[5][3] = .corps(r: 89, v: 247, b: 253)
        let frange: Pixel = .corps(r: 11, v: 43, b: 31)
        let ligne = [Pixel](repeating: frange, count: 16)
        let avecFrange = [ligne] + dessin.map { [frange] + $0 + [frange] } + [ligne]
        let vues = try nettoyer(planche(grilles: [avecFrange], echelle: 7, decalage: 3, bruit: 0), vues: 1)
        #expect(vues[0].grille == attendue(dessin.map { $0.map { classerPourTest($0) } }))
    }

    private func classerPourTest(_ pixel: Pixel) -> Pixel {
        guard case let .corps(r, v, b) = pixel else { return pixel }
        return classer(r: r, v: v, b: b)
    }

    @Test func uneTacheDeTroisPixelsEstEffaceeEtUneDeQuatreGardee() throws {
        let dessin = grille(largeur: 20, hauteur: 30, graine: 9)
        let vide = [Pixel](repeating: .vide, count: 20)
        let tache: Pixel = .corps(r: 12, v: 19, b: 35)
        func tacheDe(_ n: Int) -> [[Pixel]] {
            let rangees = (n + 1) / 2
            return (0..<rangees).map { j in (0..<20).map { i in i < 2 && j * 2 + i < n ? tache : .vide } }
        }
        let trois = try nettoyer(planche(grilles: [dessin + [vide] + tacheDe(3)], echelle: 7, decalage: 3, bruit: 0), vues: 1)
        #expect(trois[0].grille == attendue(dessin))
        let quatre = try nettoyer(planche(grilles: [dessin + [vide] + tacheDe(4)], echelle: 7, decalage: 3, bruit: 0), vues: 1)
        #expect(quatre[0].grille == attendue(dessin + [vide] + tacheDe(4)))
    }

    // MARK: - images

    @Test func lesImagesSeparentLeCorpsEtLaLueur() throws {
        var pixels = [Pixel](repeating: .vide, count: tailleGrille * tailleGrille)
        pixels[0] = .corps(r: 10, v: 20, b: 30)
        pixels[1] = .lueur
        pixels[2] = .verre
        let vue = VueNettoyee(grille: Grille(largeur: tailleGrille, hauteur: tailleGrille, pixels: pixels), yeux: [])
        let (corps, lueur) = images(de: vue)
        #expect(corps.width == tailleGrille && lueur.height == tailleGrille)
        #expect(rgba(corps, x: 0, y: 0) == [10, 20, 30, 255])
        #expect(rgba(corps, x: 1, y: 0)[3] == 0)
        #expect(rgba(corps, x: 2, y: 0) == [0x14, 0x1A, 0x2E, 255])
        #expect(rgba(lueur, x: 1, y: 0) == [255, 255, 255, 255])
        #expect(rgba(lueur, x: 0, y: 0)[3] == 0)
    }

    private func rgba(_ image: CGImage, x: Int, y: Int) -> [UInt8] {
        var octets = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let contexte = CGContext(
            data: &octets, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        contexte.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let i = (y * image.width + x) * 4
        return Array(octets[i..<i + 4])
    }
}
