import CoreGraphics
import Foundation

/// Les cartes postales de ses voyages, dessinées pixel par pixel : 160 × 107, agrandies trois fois.
/// Elle est devant le paysage, avec la créature de l'ami qu'elle a croisée.
enum PaysageVoyage {
    static let largeur = 160, hauteur = 107
    private static let sol = 22

    static func image(_ destination: Destination, devant creatures: [CGImage] = []) -> CGImage? {
        var p = Peinture()
        dessiner(destination, &p)
        var toile = Toile(largeur: largeur, hauteur: hauteur)
        toile.ajouter(contour: nil) { calque in
            for y in 0..<hauteur { for x in 0..<largeur { calque.point(x, y, p.pixels[y * largeur + x]) } }
        }
        guard let fond = toile.image, !creatures.isEmpty else { return toile.image }
        guard let contexte = CGContext(data: nil, width: largeur, height: hauteur, bitsPerComponent: 8, bytesPerRow: 0,
                                       space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return fond }
        contexte.interpolationQuality = .none
        contexte.draw(fond, in: CGRect(x: 0, y: 0, width: largeur, height: hauteur))
        for (i, creature) in creatures.prefix(2).enumerated() {
            let x = creatures.count == 1 ? 52 : 26 + i * 52
            contexte.draw(creature, in: CGRect(x: x, y: sol - 14, width: creature.width, height: creature.height))
        }
        return contexte.makeImage()
    }

    // MARK: - Les outils du peintre

    private struct Peinture {
        var pixels = [Teinte](repeating: Teinte(0), count: largeur * hauteur)

        mutating func point(_ x: Int, _ y: Int, _ c: Teinte) {
            guard x >= 0, x < largeur, y >= 0, y < hauteur else { return }
            pixels[y * largeur + x] = c
        }

        /// Un ciel par bandes, tramées entre elles comme sur une vieille console.
        mutating func ciel(_ couleurs: [UInt32], bas: Int = 0, haut: Int = hauteur) {
            let bandes = couleurs.map(Teinte.init)
            for y in bas..<haut { for x in 0..<largeur {
                let place = Double(y - bas) / Double(haut - bas) * Double(bandes.count)
                let i = min(Int(place), bandes.count - 1), reste = place - Double(i)
                let seuil = Double([0, 2, 3, 1][(x % 2) + (y % 2) * 2]) / 4
                point(x, y, reste > 0.62 && (reste - 0.62) / 0.38 > seuil && i + 1 < bandes.count ? bandes[i + 1] : bandes[i])
            } }
        }

        mutating func rectangle(_ x: Int, _ y: Int, _ l: Int, _ h: Int, _ c: UInt32) {
            for dx in 0..<max(0, l) { for dy in 0..<max(0, h) { point(x + dx, y + dy, Teinte(c)) } }
        }

        mutating func disque(_ cx: Int, _ cy: Int, _ r: Int, _ c: UInt32) {
            for dx in -r...r { for dy in -r...r where dx * dx + dy * dy <= r * r + r / 2 { point(cx + dx, cy + dy, Teinte(c)) } }
        }

        /// Une ligne de crête : tout ce qui est dessous prend la couleur.
        mutating func relief(_ c: UInt32, jusqua bas: Int = 0, _ crete: (Int) -> Int) {
            for x in 0..<largeur { let h = crete(x); for y in min(bas, h)..<max(bas, h) { point(x, y, Teinte(c)) } }
        }

        mutating func etoiles(_ nombre: Int, au dessus: Int, _ c: UInt32 = 0xFFFFFF) {
            for i in 0..<nombre { point((i * i * 31 + i * 53 + 17) % largeur, dessus + (i * i * 17 + i * 29 + 5) % (hauteur - dessus), Teinte(i % 3 == 0 ? 0xFFE9A8 : c)) }
        }

        mutating func sapin(_ x: Int, _ y: Int, _ h: Int, _ clair: UInt32, _ sombre: UInt32) {
            rectangle(x - 1, y - 3, 3, 4, 0x5A3A24)
            for i in 0..<h { let d = (h - i) / 3 + (i % 4 == 0 ? 2 : i % 4 == 1 ? 1 : 0); for dx in -d...d { point(x + dx, y + i, Teinte(dx > 0 ? sombre : clair)) } }
        }

        mutating func nuage(_ x: Int, _ y: Int, _ c: UInt32 = 0xFFFFFF) {
            rectangle(x, y, 22, 3, c); rectangle(x + 4, y + 3, 13, 3, c); rectangle(x + 8, y + 6, 6, 2, c)
        }
    }

    private static func vague(_ x: Int, _ periode: Double, _ ampleur: Double, _ phase: Double = 0) -> Int {
        Int((sin(Double(x) / periode + phase) * ampleur).rounded())
    }

    private static func dessiner(_ destination: Destination, _ p: inout Peinture) {
        switch destination {
        case .foret:
            p.ciel([0xF9E7B0, 0xCFE9C0, 0x9AD6D0, 0x6FB9DA], bas: 30)
            p.disque(124, 84, 8, 0xFFF3C0)
            p.relief(0x6FB08A) { 52 + vague($0, 11, 5) + vague($0, 4, 2) }
            for i in 0..<12 { p.sapin(i * 14 + 3, 36 + (i * 7) % 6, 26 + (i * 5) % 9, 0x3F8A63, 0x2F6F52) }
            p.relief(0x4C9A4F) { 34 + vague($0, 17, 2) }
            for i in 0..<5 { p.sapin([8, 24, 132, 146, 156][i], 24 + (i * 3) % 5, 38 + (i * 7) % 8, 0x2C6B47, 0x1F5238) }
            p.relief(0x6CBF55) { 22 + vague($0, 23, 2, 1) }
            for i in 0..<26 { p.point((i * 37 + 9) % largeur, 3 + (i * 11) % 15, Teinte(i % 3 == 0 ? 0xFFD35C : i % 3 == 1 ? 0xFF8FA8 : 0x4C9A4F)) }
            for x in [116, 122] { p.rectangle(x, 14, 2, 4, 0xF6EFE0); p.rectangle(x - 2, 18, 6, 3, 0xD9364A); p.point(x - 1, 19, Teinte(0xFFFFFF)) }
        case .plage:
            p.ciel([0xFFE7C2, 0xBFE6F2, 0x86CDEE, 0x5AB0E6], bas: 48)
            p.disque(126, 88, 9, 0xFFE27A)
            p.nuage(18, 88); p.nuage(64, 78, 0xF2FAFF)
            p.rectangle(0, 30, largeur, 20, 0x2F8FCB)
            for i in 0..<18 { p.rectangle((i * 31) % largeur, 32 + (i * 5) % 16, 6 + i % 5, 1, 0x7FD0F0) }
            p.relief(0xFFFFFF, jusqua: 20) { 31 + vague($0, 8, 1) }
            p.relief(0xF6DDA2) { 29 + vague($0, 8, 1) }
            for i in 0..<40 { p.point((i * 41) % largeur, (i * 13) % 26, Teinte(0xE3C27E)) }
            // Le palmier.
            for i in 0..<46 { p.rectangle(136 - i / 7, 22 + i, 3, 1, i % 5 == 0 ? 0x7A5230 : 0x9C6B3F) }
            for (sx, pente) in [(-1, 0.1), (-1, 0.55), (1, 0.1), (1, 0.55)] { for i in 0..<19 {
                let y = 70 + Int(Double(i) * pente) - i * i / 26
                p.rectangle(131 + sx * i, y, 1, i > 14 ? 2 : 4, i % 3 == 0 ? 0x2F7F45 : 0x4FAE5B)
            } }
            // Le parasol.
            p.rectangle(22, 14, 1, 30, 0xF6EFE0)
            for dx in -14...14 { let h = Int((Double(196 - dx * dx)).squareRoot() * 0.6); p.rectangle(22 + dx, 42, 1, h, (dx + 14) / 6 % 2 == 0 ? 0xD9364A : 0xF6EFE0) }
            p.rectangle(104, 9, 5, 3, 0xF28A2E); p.rectangle(105, 12, 3, 1, 0xF28A2E)
        case .montagne:
            p.ciel([0xFFD9C0, 0xF3C6DA, 0xB7B8EA, 0x7E93DA], bas: 30)
            func pic(_ cx: Int, _ h: Int, _ pente: Double, _ clair: UInt32, _ sombre: UInt32, _ neige: Int) {
                for x in 0..<largeur {
                    let y = h - Int(Double(abs(x - cx)) * pente) + vague(x, 2.3, 1.2)
                    guard y > 20 else { continue }
                    for j in 20..<y { p.point(x, j, Teinte(j > h - neige + vague(x, 1.7, 3) ? (x < cx ? 0xFFFFFF : 0xD9E2F5) : x < cx ? clair : sombre)) }
                }
            }
            pic(122, 78, 1.0, 0x8C8FBE, 0x74779F, 16)
            pic(56, 96, 1.15, 0x6C709E, 0x555880, 24)
            pic(6, 62, 0.8, 0x7F83B0, 0x686C96, 10)
            for i in 0..<13 { p.sapin(i * 13 + 2, 26 + (i * 5) % 4, 14 + (i * 3) % 6, 0x3F7A63, 0x2E5F4D) }
            p.relief(0xF4F8FF) { 25 + vague($0, 19, 3) }
            for i in 0..<30 { p.point((i * 29) % largeur, (i * 7) % 22, Teinte(0xD5E1F5)) }
            p.rectangle(126, 18, 22, 11, 0x9C6B3F); p.rectangle(133, 18, 5, 7, 0x5A3A24); p.rectangle(141, 21, 4, 4, 0xFFE07A)
            for i in 0..<8 { p.rectangle(124 + i, 29 + i, 26 - 2 * i, 1, i > 4 ? 0xFFFFFF : 0xD9364A) }
        case .ville:
            p.ciel([0x6A3F86, 0x40397E, 0x27285E, 0x171A42], bas: 30)
            p.etoiles(34, au: 66)
            p.disque(150, 96, 6, 0xFFF1C9); p.disque(153, 98, 5, 0x1B1E4A)
            for (rang, couleur) in [(0, 0x3A3570), (1, 0x232650)] as [(Int, UInt32)] {
                var x = -3
                var i = rang * 4
                while x < largeur {
                    let l = 13 + (i * 7) % 9, h = (rang == 0 ? 56 : 40) + (i * 23) % 28
                    p.rectangle(x, 18, l, h, couleur)
                    for fx in stride(from: x + 2, to: x + l - 2, by: 4) { for fy in stride(from: 24, to: 14 + h, by: 6) where (fx * 7 + fy * 3 + i) % 5 < 2 + rang {
                        p.rectangle(fx, fy, 2, 3, (fx + fy) % 7 == 0 ? 0x8FE3FF : 0xFFD76A)
                    } }
                    if i % 3 == 0 { p.rectangle(x + l / 2, 18 + h, 1, 6, couleur); p.point(x + l / 2, 24 + h, Teinte(0xFF5A6A)) }
                    x += l + 1
                    i += 1
                }
            }
            p.rectangle(0, 0, largeur, 21, 0x2B2D52); p.rectangle(0, 19, largeur, 2, 0x4A4C7A)
            for i in 0..<9 { p.rectangle(i * 20 + 3, 5, 10, 1, 0xFFE07A) }
            p.rectangle(146, 18, 2, 28, 0x14163A); p.disque(147, 47, 3, 0xFFE9A8)
        case .desert:
            p.ciel([0xFFD28A, 0xFFB073, 0xF07F73, 0xB2597F], bas: 40)
            p.disque(40, 66, 13, 0xFFF0B0)
            p.relief(0xC9703F) { 46 + vague($0, 21, 6) }
            p.relief(0xE09A55) { 38 + vague($0, 27, 6, 2) }
            p.relief(0xF2BE74) { 24 + vague($0, 33, 4, 4) }
            for i in 0..<9 { p.rectangle((i * 43) % largeur, 4 + (i * 5) % 16, 12, 1, 0xE0A45C) }
            for (x, y, h) in [(134, 20, 34), (16, 24, 20)] {
                p.rectangle(x, y, 5, h, 0x3F8A52); p.rectangle(x + 4, y, 1, h, 0x2C6B3F); p.rectangle(x + 1, y + h, 3, 1, 0x3F8A52)
                p.rectangle(x - 6, y + h / 3, 6, 3, 0x3F8A52); p.rectangle(x - 6, y + h / 3, 3, h / 3, 0x3F8A52)
                p.rectangle(x + 5, y + h / 2, 5, 3, 0x2C6B3F); p.rectangle(x + 7, y + h / 2, 3, h / 4, 0x2C6B3F)
                p.rectangle(x + 1, y + h, 3, 2, 0xFF6F91)
            }
        case .ocean:
            p.ciel([0x0F3A6B, 0x14538C, 0x1C74AC, 0x35A0CB, 0x7FD6E6])
            for (x, l) in [(30, 10), (70, 7), (112, 12)] { for y in 30..<hauteur { for dx in 0..<l where (dx + y) % 2 == 0 { p.point(x + dx + (hauteur - y) / 3, y, Teinte(0x6CC5DC)) } } }
            p.relief(0xE8D49A) { 18 + vague($0, 15, 2) }
            for (x, h, c) in [(8, 26, 0xFF6F91), (18, 16, 0xF28A2E), (140, 30, 0xFF6F91), (150, 18, 0xB47BE8)] as [(Int, Int, UInt32)] {
                p.rectangle(x, 14, 3, h, c); p.rectangle(x - 4, 14 + h / 2, 3, h / 2, c); p.rectangle(x - 4, 14 + h / 2, 5, 2, c)
                p.rectangle(x + 5, 14 + h / 3, 3, h / 2, c); p.rectangle(x + 2, 14 + h / 3, 5, 2, c)
            }
            for x in [34, 40, 120, 127] { for i in 0..<34 { p.rectangle(x + vague(i, 3, 2), 16 + i, 2, 1, i % 4 == 0 ? 0x2F9A6A : 0x3FB97F) } }
            for (x, y, c) in [(28, 78, 0xFFD04A), (48, 86, 0xFF8A5A), (118, 70, 0xFFD04A), (134, 88, 0x9BE0FF)] as [(Int, Int, UInt32)] {
                p.rectangle(x, y, 8, 4, c); p.rectangle(x + 1, y - 1, 6, 6, c); p.rectangle(x - 3, y - 1, 2, 6, c); p.rectangle(x - 1, y + 1, 1, 2, c)
                p.point(x + 6, y + 2, Teinte(0x15162B))
            }
            for i in 0..<14 { p.disque((i * 47 + 12) % largeur, 44 + (i * 17) % 58, i % 3 == 0 ? 1 : 0, 0xCFF4FF) }
        case .aurore:
            p.ciel([0x23406F, 0x182C57, 0x101D42, 0x0B1230], bas: 24)
            p.etoiles(46, au: 50)
            for (phase, base, c1, c2) in [(0.0, 66, 0x46E0A0, 0x2A9A86), (2.1, 78, 0x7BE8C8, 0x3F86B8), (4.0, 60, 0xA884F0, 0x5A4FA8)] as [(Double, Int, UInt32, UInt32)] {
                for x in 0..<largeur {
                    let y = base + vague(x, 17, 8, phase) + vague(x, 6, 2, phase)
                    for i in 0..<22 where i < 6 || (x + i) % (i < 13 ? 2 : 3) == 0 { p.point(x, y + i, Teinte(i < 9 ? c1 : c2)) }
                }
            }
            p.relief(0x2E4A78) { 40 + vague($0, 13, 6) + vague($0, 5, 2) }
            p.relief(0xCFE0F5) { 24 + vague($0, 21, 3) }
            for i in 0..<24 { p.point((i * 37) % largeur, (i * 5) % 20, Teinte(0xA9C3E6)) }
            for i in 0..<12 { let d = Int(Double(144 - i * i).squareRoot()); p.rectangle(136 - d, 20 + i, d * 2, 1, i % 4 == 3 ? 0xB9CDE8 : 0xFFFFFF) }
            p.rectangle(131, 20, 9, 7, 0x35548A)
        case .lune:
            p.ciel([0x14163A, 0x0E1030, 0x090B24], bas: 20)
            p.etoiles(70, au: 34)
            // La Terre, au loin.
            p.disque(120, 80, 14, 0x3D8FE0); p.disque(116, 84, 5, 0x4FAE5B); p.disque(126, 76, 4, 0x4FAE5B)
            p.rectangle(110, 78, 9, 2, 0xFFFFFF); p.rectangle(121, 88, 7, 2, 0xFFFFFF)
            p.relief(0x8E90A8) { 34 + vague($0, 24, 5) }
            p.relief(0xC7C9D9) { 24 + vague($0, 31, 3, 2) }
            for (x, y, r) in [(20, 12, 8), (140, 8, 10), (104, 17, 5), (60, 5, 6)] {
                for dx in -r...r { let h = Int(Double(r * r - dx * dx).squareRoot() / 2.4); p.rectangle(x + dx, y - h, 1, h * 2, 0xA5A7BC); p.rectangle(x + dx, y - h, 1, 1, 0xE6E8F2) }
            }
            p.rectangle(24, 22, 1, 26, 0xE6E8F2); p.rectangle(25, 38, 15, 10, 0x8A7BF0); p.rectangle(30, 40, 5, 3, 0xF6EFE0); p.rectangle(29, 44, 2, 2, 0xF6EFE0); p.rectangle(32, 45, 2, 2, 0xF6EFE0); p.rectangle(35, 44, 2, 2, 0xF6EFE0)
        }
    }
}
