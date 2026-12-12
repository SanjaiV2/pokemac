// Dessine l'icône de l'app à partir du Codeur (Ressources/Images) et remplit AppIcon.appiconset.
// À relancer si le dessin change, depuis la racine du dépôt :
//     swift scripts/dessiner-icone.swift

import AppKit

let images = URL(fileURLWithPath: "Ressources/Images")
let sortie = URL(fileURLWithPath: "PokeMac/PokeMac/Assets.xcassets/AppIcon.appiconset")

func lire(_ nom: String) -> CGImage {
    guard let source = CGImageSourceCreateWithURL(images.appendingPathComponent(nom) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { fatalError("Image introuvable : \(nom) (lancer le script depuis la racine du dépôt)") }
    return image
}

func couleur(_ hexa: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hexa >> 16 & 255) / 255, green: CGFloat(hexa >> 8 & 255) / 255,
            blue: CGFloat(hexa & 255) / 255, alpha: 1)
}

func contexte(_ cote: Int) -> CGContext {
    CGContext(data: nil, width: cote, height: cote, bitsPerComponent: 8, bytesPerRow: 0,
              space: CGColorSpace(name: CGColorSpace.sRGB)!,
              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

/// L'icône en 1024 × 1024 : une tuile aux coins ronds (824 points, la grille d'Apple), la tête du Codeur dedans.
func dessiner() -> CGImage {
    let c = contexte(1024)
    let tuile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let forme = CGPath(roundedRect: tuile, cornerWidth: 185, cornerHeight: 185, transform: nil)

    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: CGColor(gray: 0, alpha: 0.3))
    c.addPath(forme)
    c.setFillColor(couleur(0xFFA65C))
    c.fillPath()
    c.restoreGState()

    c.addPath(forme)
    c.clip()
    let degrade = CGGradient(colorsSpace: nil, colors: [couleur(0xFFD08A), couleur(0xFF8A5C)] as CFArray, locations: nil)!
    c.drawLinearGradient(degrade, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])

    // Chaque pixel du dessin reste un carré net. Le corps dépasse en bas : il est coupé par la tuile.
    let corps = lire("Codeur-face.png"), lueur = lire("Codeur-face-lueur.png")
    let pixel: CGFloat = 22
    let cote = CGFloat(corps.width) * pixel
    // La tête est centrée sur x = 27,5 pixels ; le haut de l'antenne est à 8 pixels du haut de l'image.
    let cadre = CGRect(x: 512 - 27.5 * pixel, y: 924 - 60 - cote + 8 * pixel, width: cote, height: cote)
    c.interpolationQuality = .none
    c.draw(corps, in: cadre)
    let clair = couleur(0x8DEBFF)
    c.saveGState()
    c.clip(to: cadre, mask: masque(lueur))
    c.setFillColor(clair)
    c.fill(cadre)
    c.restoreGState()
    c.setFillColor(clair)
    for x in [21.0, 31.0] { // Les pupilles : 3 × 3 pixels au centre des verres (voir Codeur.json).
        c.fill(CGRect(x: cadre.minX + x * pixel, y: cadre.minY + 26 * pixel, width: 3 * pixel, height: 3 * pixel))
    }
    return c.makeImage()!
}

/// L'image de lueur (blanche sur fond transparent) en niveaux de gris, pour servir de masque.
func masque(_ image: CGImage) -> CGImage {
    let c = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    c.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return c.makeImage()!
}

let grande = dessiner()
var entrees: [[String: String]] = []
for taille in [16, 32, 128, 256, 512] {
    for echelle in [1, 2] {
        let cote = taille * echelle
        let c = contexte(cote)
        c.interpolationQuality = .high
        c.draw(grande, in: CGRect(x: 0, y: 0, width: cote, height: cote))
        let nom = "icone-\(taille)@\(echelle)x.png"
        let png = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
        try png.write(to: sortie.appendingPathComponent(nom))
        entrees.append(["filename": nom, "idiom": "mac", "scale": "\(echelle)x", "size": "\(taille)x\(taille)"])
    }
}
let contenu: [String: Any] = ["images": entrees, "info": ["author": "xcode", "version": 1]]
try JSONSerialization.data(withJSONObject: contenu, options: [.prettyPrinted, .sortedKeys])
    .write(to: sortie.appendingPathComponent("Contents.json"))
print("Icône écrite dans \(sortie.relativePath)")
