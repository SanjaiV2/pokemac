// Trouve où poser un chapeau, des lunettes ou une écharpe sur chaque dessin, et écrit
// Ressources/Images/Ancres.json. À relancer quand une pose est ajoutée ou redessinée :
//
//     swiftc -O Outils/Ancres/ancres.swift -o /tmp/ancres && /tmp/ancres Ressources/Images
//
// Pour chaque espèce, la tête est repérée à la main sur trois dessins (face, de profil, endormie) ;
// l'outil la cherche ensuite dans les autres. Pixels de grille, origine en bas à gauche.

import AppKit

struct Ancre: Codable {
    var chapeau: [Double]        // x, y du bas du chapeau, demi-largeur
    var yeux: [[Double]]         // 2 points de face, 1 de profil, 0 si les yeux sont fermés ou cachés
    var cou: [Double]            // x, y, demi-largeur
    var oreilles: [Double]       // x du milieu, y, demi-écart (casque audio)
}

struct Modele {
    var pose: String
    var ancre: Ancre
    var tete: CGRect             // la zone à reconnaître
}

func a(_ c: [Double], _ y: [[Double]], _ cou: [Double], _ o: [Double]) -> Ancre { Ancre(chapeau: c, yeux: y, cou: cou, oreilles: o) }
func r(_ x: Double, _ y: Double, _ x2: Double, _ y2: Double) -> CGRect { CGRect(x: x, y: y, width: x2 - x, height: y2 - y) }

let modeles: [String: [Modele]] = [
    "Codeur": [
        Modele(pose: "face", ancre: a([27, 38, 8], [[22.5, 27], [32.5, 27]], [27, 17, 10], [27, 28, 13]), tete: r(14, 18, 41, 42)),
        Modele(pose: "marche1", ancre: a([28, 38, 8], [[37, 27]], [28, 17, 9], [27, 28, 0]), tete: r(14, 18, 41, 42)),
        Modele(pose: "dort", ancre: a([28, 33, 8], [], [26, 12, 8], [26, 22, 12]), tete: r(13, 11, 40, 37)),
    ],
    "Reveur": [
        Modele(pose: "face", ancre: a([29, 37, 6], [[26, 34], [33, 34]], [29, 26, 6], [29, 34, 8]), tete: r(21, 28, 38, 45)),
        Modele(pose: "marche1", ancre: a([42, 37, 6], [[46.5, 33]], [41, 26, 5], [42, 33, 0]), tete: r(36, 28, 52, 44)),
        Modele(pose: "dort", ancre: a([18, 30, 7], [], [22, 13, 5], [18, 23, 12]), tete: r(5, 15, 31, 37)),
    ],
    "Gamer": [
        Modele(pose: "face", ancre: a([27, 44, 8], [[24, 37], [31, 37]], [27, 28, 6], [27, 38, 10]), tete: r(16, 31, 39, 49)),
        Modele(pose: "marche1", ancre: a([28, 44, 8], [[34, 37]], [29, 28, 5], [27, 38, 0]), tete: r(18, 31, 38, 49)),
        Modele(pose: "dort", ancre: a([16, 18, 7], [], [21, 9, 3], [15, 12, 8]), tete: r(5, 5, 26, 23)),
    ],
    "Lecteur": [
        Modele(pose: "face", ancre: a([26.5, 45, 5], [[24.5, 41], [29.5, 41]], [26.5, 33, 4], [26.5, 41, 5]), tete: r(21, 36, 33, 49)),
        Modele(pose: "marche1", ancre: a([27, 45, 5], [[30.5, 41]], [27, 33, 4], [26, 41, 0]), tete: r(21, 36, 33, 49)),
        Modele(pose: "dort", ancre: a([11, 14, 5], [], [18, 7, 3], [11, 9, 5]), tete: r(4, 3, 20, 18)),
    ],
    "Bavard": [
        Modele(pose: "face", ancre: a([27, 46, 5], [[24.5, 43], [30, 43]], [27, 35, 4], [27, 43, 5]), tete: r(21, 38, 34, 50)),
        Modele(pose: "marche1", ancre: a([42, 39, 5], [[45.5, 37]], [42, 31, 4], [42, 36, 0]), tete: r(36, 32, 51, 42)),
        Modele(pose: "dort", ancre: a([37, 32, 6], [], [37, 20, 6], [37, 27, 0]), tete: r(29, 22, 46, 36)),
    ],
    "ToucheATout": [
        Modele(pose: "face", ancre: a([26, 40, 9], [[22, 34], [36, 34]], [28, 24, 9], [29, 34, 11]), tete: r(17, 26, 41, 48)),
        Modele(pose: "marche1", ancre: a([30, 39, 9], [[35, 34]], [33, 24, 8], [29, 33, 0]), tete: r(22, 26, 46, 48)),
        Modele(pose: "dort", ancre: a([39, 26, 7], [], [33, 12, 8], [36, 19, 0]), tete: r(26, 10, 47, 34)),
    ],
]

/// Têtes trop penchées ou de travers pour être reconnues : placées à la main.
let aLaMain: [String: Ancre] = [
    "Reveur-baille1": a([26.5, 20, 6], [], [26.5, 9, 6], [26.5, 15, 8]),
    "Reveur-baille2": a([29, 36, 6], [], [29, 24, 6], [29, 33, 8]),
    "Reveur-content": a([32, 37, 6], [], [30, 26, 6], [33, 34, 8]),
    "Reveur-etourdie": a([32, 37, 6], [], [29, 26, 6], [32, 34, 8]),
    "Reveur-jeu2": a([30, 39, 6], [[27.5, 35.5], [34.5, 35.5]], [31, 27, 6], [30, 35, 8]),
    "Reveur-frappe2": a([29, 37, 6], [[27, 32], [33.5, 32]], [30, 26, 6], [30, 33, 8]),
    "Reveur-assise2": a([25, 31, 6], [], [28, 18, 6], [28, 27, 8]),
    "Gamer-tombe": a([27.5, 39, 7], [[24.5, 34], [30, 34]], [27.5, 26, 5], [27.5, 35, 7]),
    "ToucheATout-tombe": a([32, 30, 8], [[25, 24.5], [40.5, 24.5]], [32, 14, 8], [32, 24, 12]),
    "ToucheATout-tombe2": a([32, 30, 8], [[25, 24.5], [40.5, 24.5]], [32, 14, 8], [32, 24, 12]),
    "Bavard-assise2": a([28, 41, 5], [[29.5, 40]], [28.5, 32, 4], [27, 39, 0]),
    "Bavard-chante": a([26, 45, 5], [[28, 43]], [27.5, 35, 4], [25, 43, 0]),
    "Bavard-content": a([29.5, 45, 5], [], [28, 35, 4], [30, 43, 0]),
    "Bavard-danse1": a([29, 43, 5], [], [27, 34, 4], [30, 41, 0]),
    "Bavard-danse2": a([29, 43, 5], [], [27, 34, 4], [30, 41, 0]),
    "Bavard-ecoute1": a([30.5, 45, 5], [[28, 43], [33, 43]], [29, 35, 4], [30.5, 43, 5]),
    "Bavard-ecoute2": a([26, 45, 5], [[24, 43], [28.5, 43]], [27, 35, 4], [26, 43, 5]),
    "Bavard-etourdie": a([30.5, 45, 5], [], [28, 35, 4], [31, 43, 0]),
    "Bavard-frappe1": a([37, 25, 5], [], [32, 28, 4], [36, 21, 0]),
    "Bavard-frappe2": a([35, 40, 5], [[35.5, 39.5]], [33.5, 33, 4], [33, 39, 0]),
    "Bavard-jeu2": a([19, 45, 5], [[16.5, 43], [22, 43]], [20, 35, 4], [19, 43, 5]),
    "Bavard-tenue": a([27.5, 42, 5], [[25, 39.5], [30, 39.5]], [27.5, 31, 4], [27.5, 39, 5]),
    "Bavard-tenue2": a([27.5, 42, 5], [[25, 39.5], [30, 39.5]], [27.5, 31, 4], [27.5, 39, 5]),
    "Bavard-tombe2": a([29, 38, 5], [[30, 36]], [29, 29, 4], [28, 36, 0]),
]

final class Dessin {
    let l: Int, h: Int
    var p: [SIMD4<Float>]        // ligne 0 = le bas
    init?(_ url: URL) {
        guard let d = try? Data(contentsOf: url), let rep = NSBitmapImageRep(data: d) else { return nil }
        l = rep.pixelsWide; h = rep.pixelsHigh
        p = []
        for y in (0..<h).reversed() { for x in 0..<l {
            let c = rep.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!
            p.append(SIMD4(Float(c.redComponent), Float(c.greenComponent), Float(c.blueComponent), c.alphaComponent > 0.3 ? 1 : 0))
        } }
    }
    subscript(x: Int, y: Int) -> SIMD4<Float> { x >= 0 && y >= 0 && x < l && y < h ? p[y * l + x] : .zero }
}

/// Le meilleur endroit de la tête `m` dans `cible` : décalage, échelle et erreur moyenne.
func chercher(_ m: Modele, dans modele: Dessin, cible: Dessin) -> (dx: Double, dy: Double, e: Double, erreur: Float) {
    var points: [(x: Double, y: Double, c: SIMD4<Float>)] = []
    for y in Int(m.tete.minY)..<Int(m.tete.maxY) { for x in Int(m.tete.minX)..<Int(m.tete.maxX) {
        let c = modele[x, y]
        // Le vide compte aussi, sauf en bas de la tête (le corps bouge) : c'est lui qui donne le contour.
        if c.w > 0 || Double(y) > m.tete.minY + m.tete.height * 0.35 { points.append((Double(x), Double(y), c)) }
    } }
    var mieux = (dx: 0.0, dy: 0.0, e: 1.0, erreur: Float.infinity)
    for e in [1.0, 0.92, 1.08, 0.84] {
        for dy in -40...16 { for dx in -34...34 {
            var somme: Float = 0
            for q in points {
                let c = cible[Int((m.tete.midX + (q.x - m.tete.midX) * e).rounded()) + dx, Int((m.tete.midY + (q.y - m.tete.midY) * e).rounded()) + dy]
                somme += c.w != q.c.w ? 1 : c.w == 0 ? 0 : abs(c.x - q.c.x) + abs(c.y - q.c.y) + abs(c.z - q.c.z)
                if somme > mieux.erreur * Float(points.count) { break }
            }
            let erreur = somme / Float(points.count) + (e == 1 ? 0 : 0.01)
            if erreur < mieux.erreur { mieux = (Double(dx), Double(dy), e, erreur) }
        } }
    }
    return mieux
}

extension Ancre {
    func deplacee(dx: Double, dy: Double, e: Double, centre: CGPoint) -> Ancre {
        func pt(_ q: [Double]) -> [Double] {
            let x = centre.x + (q[0] - centre.x) * e + dx, y = centre.y + (q[1] - centre.y) * e + dy
            return [(x * 2).rounded() / 2, (y * 2).rounded() / 2] + q.dropFirst(2).map { ($0 * e).rounded() }
        }
        return Ancre(chapeau: pt(chapeau), yeux: yeux.map(pt), cou: pt(cou), oreilles: pt(oreilles))
    }
}

let dossier = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "Ressources/Images")
let noms = try FileManager.default.contentsOfDirectory(atPath: dossier.path)
    .filter { $0.hasSuffix(".png") && !$0.hasSuffix("-lueur.png") }.map { String($0.dropLast(4)) }
nonisolated(unsafe) var resultat: [String: [String: Ancre]] = [:]
let verrou = NSLock()
let travaux = modeles.keys.sorted().flatMap { e in
    noms.filter { $0.hasPrefix(e + "-") }.map { (espece: e, pose: String($0.dropFirst(e.count + 1))) }
}.filter { !["lunettes", "manette", "plume"].contains($0.pose) }
DispatchQueue.concurrentPerform(iterations: travaux.count) { i in
    let (espece, pose) = travaux[i]
    guard let cible = Dessin(dossier.appending(path: "\(espece)-\(pose).png")) else { return }
    var mieux: (ancre: Ancre, erreur: Float, modele: String)? = aLaMain["\(espece)-\(pose)"].map { ($0, 0, "à la main") }
    for m in mieux == nil ? modeles[espece]! : [] {
        if m.pose == pose { mieux = (m.ancre, 0, m.pose); break }
        let t = chercher(m, dans: Dessin(dossier.appending(path: "\(espece)-\(m.pose).png"))!, cible: cible)
        if t.erreur < mieux?.erreur ?? .infinity {
            mieux = (m.ancre.deplacee(dx: t.dx, dy: t.dy, e: t.e, centre: CGPoint(x: m.tete.midX, y: m.tete.midY)), t.erreur, m.pose)
        }
    }
    verrou.withLock {
        guard var a = mieux?.ancre else { return }
        if pose.hasPrefix("dos") { a.yeux = [] }
        resultat[espece, default: [:]][pose] = a
        if mieux!.erreur > 0.45 { print("à vérifier : \(espece)-\(pose) (\(mieux!.modele), erreur \(mieux!.erreur))") }
    }
}
let encodeur = JSONEncoder()
encodeur.outputFormatting = [.sortedKeys]
try encodeur.encode(resultat).write(to: dossier.appending(path: "Ancres.json"))
print("\(resultat.values.reduce(0) { $0 + $1.count }) poses")
