import Foundation
import ImageIO
import QuartzCore

/// Les dessins d'une espèce, lus dans le bundle de l'app (dossier `Ressources/Images`) :
/// pour chaque pose, le corps, la lueur (blanc là où ça brille) et le centre des yeux
/// (en pixels de grille, origine en bas à gauche). Fichiers écrits par `nettoyer-images`.
struct Planche {
    let espece: Espece
    let corps: [Pose: CGImage]
    let lueur: [Pose: CGImage]
    let yeux: [Pose: [CGPoint]]
    /// L'objet qui tombe à sa place (`<Espece>-lunettes.png` ou `-manette.png`) ; nil = elle tombe elle-même.
    var objet: ObjetQuiTombe?
    /// Le phénix : la plume qui se détache quand il tombe (`<Espece>-plume.png`).
    var plume: CGImage?

    /// nil si l'espèce n'a aucune image. Nom des fichiers : `Codeur-face.png`, `Codeur-face-lueur.png`, `Codeur.json`.
    static func charger(espece: Espece) -> Planche? {
        let nom = nomDeFichier(espece)
        var corps: [Pose: CGImage] = [:]
        var lueur: [Pose: CGImage] = [:]
        for pose in Pose.allCases {
            // Une pose sans image du corps est absente (elle sera remplacée par `Pose.repli`).
            guard let image = lireImage("\(nom)-\(pose.rawValue)") else { continue }
            corps[pose] = image
            lueur[pose] = lireImage("\(nom)-\(pose.rawValue)-lueur")
        }
        guard !corps.isEmpty else { return nil }
        let objet = lireImage("\(nom)-lunettes").flatMap(rognee).map { ObjetQuiTombe(image: $0, style: .teleportation, hauteur: Reglages.hauteurLunettes) }
            ?? lireImage("\(nom)-manette").flatMap(rognee).map { ObjetQuiTombe(image: $0, style: .respawn, hauteur: Reglages.hauteurManette) }
        return Planche(espece: espece, corps: corps, lueur: lueur, yeux: yeux(nom), objet: objet, plume: lireImage("\(nom)-plume").flatMap(rognee))
    }

    /// Le dessin d'un objet d'activité (`Objet-<nom>.png` et sa lueur), nil s'il n'est pas dessiné.
    static func objetActivite(_ objet: ObjetActivite) -> (corps: CGImage, lueur: CGImage?)? {
        guard let corps = lireImage("Objet-\(objet.rawValue)") else { return nil }
        let lueur = lireImage("Objet-\(objet.rawValue)-lueur")
        return (avecContour(corps, lueur: lueur) ?? corps, lueur)
    }

    /// L'image entourée d'un contour clair d'un pixel (autour du corps et de sa lueur), comme un autocollant.
    static func avecContour(_ corps: CGImage, lueur: CGImage?) -> CGImage? {
        let (l, h) = (corps.width, corps.height)
        func pixels(_ image: CGImage?) -> [UInt8]? {
            guard let image else { return nil }
            var octets = [UInt8](repeating: 0, count: l * h * 4)
            guard let contexte = CGContext(data: &octets, width: l, height: h, bitsPerComponent: 8, bytesPerRow: l * 4,
                                           space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                           bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return nil }
            contexte.draw(image, in: CGRect(x: 0, y: 0, width: l, height: h))
            return octets
        }
        guard var octets = pixels(corps) else { return nil }
        let lumiere = pixels(lueur)
        let plein = (0..<(l * h)).map { octets[$0 * 4 + 3] > 0 || (lumiere?[$0 * 4 + 3] ?? 0) > 0 }
        let c = Reglages.couleurContourObjet
        for y in 0..<h {
            for x in 0..<l where !plein[y * l + x] {
                let voisin = (x > 0 && plein[y * l + x - 1]) || (x < l - 1 && plein[y * l + x + 1])
                    || (y > 0 && plein[(y - 1) * l + x]) || (y < h - 1 && plein[(y + 1) * l + x])
                guard voisin else { continue }
                let i = (y * l + x) * 4
                let a = Double(c.a) / 255
                octets[i] = UInt8(Double(c.r) * a); octets[i + 1] = UInt8(Double(c.v) * a)
                octets[i + 2] = UInt8(Double(c.b) * a); octets[i + 3] = c.a
            }
        }
        return octets.withUnsafeMutableBytes { tampon in
            CGContext(data: tampon.baseAddress, width: l, height: h, bitsPerComponent: 8, bytesPerRow: l * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?
                .makeImage()
        }
    }

    /// L'image réduite à son dessin (sans le vide de la grille autour), pour tourner autour de son centre.
    static func rognee(_ image: CGImage) -> CGImage? {
        let largeur = image.width
        let hauteur = image.height
        var octets = [UInt8](repeating: 0, count: largeur * hauteur * 4)
        guard let contexte = CGContext(data: &octets, width: largeur, height: hauteur, bitsPerComponent: 8,
                                       bytesPerRow: largeur * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        contexte.draw(image, in: CGRect(x: 0, y: 0, width: largeur, height: hauteur))
        var (xMin, xMax, yMin, yMax) = (largeur, -1, hauteur, -1)
        for y in 0..<hauteur {
            for x in 0..<largeur where octets[(y * largeur + x) * 4 + 3] > 0 {
                xMin = min(xMin, x); xMax = max(xMax, x); yMin = min(yMin, y); yMax = max(yMax, y)
            }
        }
        guard xMax >= xMin else { return nil }
        return image.cropping(to: CGRect(x: xMin, y: yMin, width: xMax - xMin + 1, height: yMax - yMin + 1))
    }

    /// Le dessin de face et sa lueur, pour l'écran d'accueil ; nil si l'espèce n'est pas encore dessinée.
    static func apercu(espece: Espece) -> (corps: CGImage, lueur: CGImage?)? {
        let nom = nomDeFichier(espece)
        guard let corps = lireImage("\(nom)-face") else { return nil }
        return (corps, lireImage("\(nom)-face-lueur"))
    }

    /// `gamer` → `Gamer` : le début des noms de fichiers d'images de l'espèce.
    private static func nomDeFichier(_ espece: Espece) -> String {
        espece.rawValue.prefix(1).uppercased() + espece.rawValue.dropFirst()
    }

    private static func lireImage(_ nom: String) -> CGImage? {
        guard let url = Bundle.main.url(forResource: nom, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil)
        else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    private static func yeux(_ nom: String) -> [Pose: [CGPoint]] {
        guard let url = Bundle.main.url(forResource: nom, withExtension: "json") else { return [:] }
        do {
            let infos = try JSONDecoder().decode(InfosPlanche.self, from: Data(contentsOf: url))
            var yeux: [Pose: [CGPoint]] = [:]
            for (cle, points) in infos.yeux {
                guard let pose = Pose(rawValue: cle) else { continue }
                yeux[pose] = points.filter { $0.count == 2 }.map { CGPoint(x: $0[0], y: $0[1]) }
            }
            return yeux
        } catch {
            print("[Planche] \(nom).json illisible (\(error)) : pas de pupilles.")
            return [:]
        }
    }
}

/// L'objet qui tombe à la place de la créature, rogné à son dessin, et sa hauteur de départ au-dessus des pieds.
struct ObjetQuiTombe {
    let image: CGImage
    let style: ChuteEvitee.Style
    let hauteur: CGFloat
}

/// Les calques qui montrent une planche : le dessin de la pose, sa lueur dans la teinte choisie
/// et deux pupilles carrées. Rangé dans le calque `corps` de `Apparence`.
@MainActor
final class CalquesPlanche {
    /// Ancré au milieu du bas comme la forme provisoire : il respire sans décoller les pieds.
    let dessin = Calque()
    /// Retourné (miroir) quand une pose de profil va vers la gauche. Pas `dessin` (qui respire)
    /// ni `corps` (que `ecraser` anime) : une échelle négative s'y mélangerait mal.
    private let miroir = Calque()
    private let image = Calque()
    private let lueur = Calque()
    private let masqueLueur = Calque()
    private let pupilles = [Calque(), Calque()]
    /// Les objets portés, dessinés à la taille de sa tête : ils suivent chaque pose.
    private let habits = Calque()
    /// Stade Adulte : un liseré de sa teinte autour du dessin.
    private let lisere = Calque()
    private let masqueLisere = Calque()
    private let planche: Planche
    private let disponibles: Set<Pose>
    /// Taille d'un pixel de la grille, en points.
    private let pixel: CGFloat
    private var poseActuelle: Pose?
    private var retournee = false
    private var regard = CGPoint.zero
    private var contours: [Pose: CGImage] = [:]
    /// Les habits déjà dessinés de la tenue actuelle (elle change de pose plusieurs fois par seconde).
    private var habitsParPose: [Pose: CGImage?] = [:]
    var tenue = Tenue() {
        didSet {
            guard tenue != oldValue else { return }
            habitsParPose = [:]
            habiller()
        }
    }
    var adulte = false { didSet { if adulte != oldValue { habiller() } } }

    init(planche: Planche, taille: CGFloat) {
        self.planche = planche
        disponibles = Set(planche.corps.keys)
        pixel = Reglages.pointsParPixelDessin

        // La grille (56 pixels) déborde un peu du carré de la créature (48 points) : les pieds
        // restent au milieu du bas, le reste dépasse sur les côtés et vers le haut.
        let cote = CGFloat(planche.corps[.face]?.width ?? planche.corps.values.first?.width ?? 0) * pixel
        let cadre = CGRect(x: 0, y: 0, width: cote, height: cote)
        dessin.bounds = cadre
        dessin.anchorPoint = CGPoint(x: 0.5, y: 0)
        dessin.position = CGPoint(x: taille / 2, y: 0)
        miroir.frame = cadre
        dessin.addSublayer(miroir)

        // Le cadre élargi des habits : la même grille, avec une marge pour ce qui dépasse.
        let large = CGRect(x: -CGFloat(TenueDessinee.margeCotes) * pixel, y: 0,
                           width: CGFloat(TenueDessinee.grille + 2 * TenueDessinee.margeCotes) * pixel,
                           height: CGFloat(TenueDessinee.grille + TenueDessinee.margeHaut) * pixel)
        masqueLisere.frame = CGRect(origin: .zero, size: large.size)
        masqueLisere.magnificationFilter = .nearest
        lisere.frame = large
        lisere.mask = masqueLisere
        lisere.isHidden = true
        miroir.addSublayer(lisere)

        // `.nearest` : chaque pixel de la grille reste un carré net quand l'image est agrandie.
        image.frame = cadre
        image.magnificationFilter = .nearest
        miroir.addSublayer(image)

        // La lueur est un aplat de la teinte, découpé par l'image de lueur (le masque).
        masqueLueur.frame = cadre
        masqueLueur.magnificationFilter = .nearest
        lueur.frame = cadre
        lueur.mask = masqueLueur
        miroir.addSublayer(lueur)

        let cotePupille = Reglages.pupilleEnPixels * pixel
        for pupille in pupilles {
            pupille.bounds = CGRect(x: 0, y: 0, width: cotePupille, height: cotePupille)
            pupille.isHidden = true
            miroir.addSublayer(pupille)
        }
        habits.frame = large
        habits.magnificationFilter = .nearest
        miroir.addSublayer(habits)
    }

    /// Les habits et le liseré de la pose affichée.
    private func habiller() {
        guard let pose = poseActuelle else { return }
        let image = habitsParPose[pose] ?? TenueDessinee.image(tenue, espece: planche.espece, pose: pose)
        habitsParPose[pose] = .some(image)
        habits.contents = image
        lisere.isHidden = !adulte
        guard adulte else { return }
        if contours[pose] == nil { contours[pose] = planche.corps[pose].flatMap(TenueDessinee.contour) }
        masqueLisere.contents = contours[pose]
    }

    /// Change d'image seulement si la pose ou le sens change (sinon rien à faire).
    func montrer(_ demandee: Pose, versLaDroite: Bool) {
        guard let pose = demandee.repli(disponibles: disponibles) else { return }
        let retourner = pose.deProfil && !versLaDroite
        guard pose != poseActuelle || retourner != retournee else { return }
        if pose != poseActuelle {
            poseActuelle = pose
            image.contents = planche.corps[pose]
            masqueLueur.contents = planche.lueur[pose]
            habiller()
        }
        retournee = retourner
        miroir.transform = retourner ? CATransform3DMakeScale(-1, 1, 1) : CATransform3DIdentity
        placerPupilles()
    }

    /// Un pixel du dessin affiché sur `pas` (dans les deux sens), avec sa place par rapport aux pieds
    /// (en points) et sa couleur : de quoi faire voler le dessin en éclats.
    func pixelsVisibles(pas: Int) -> [(point: CGPoint, couleur: CGColor)] {
        guard let pose = poseActuelle, let dessin = planche.corps[pose] else { return [] }
        let largeur = dessin.width
        let hauteur = dessin.height
        var octets = [UInt8](repeating: 0, count: largeur * hauteur * 4)
        guard let contexte = CGContext(data: &octets, width: largeur, height: hauteur, bitsPerComponent: 8,
                                       bytesPerRow: largeur * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return [] }
        contexte.draw(dessin, in: CGRect(x: 0, y: 0, width: largeur, height: hauteur))
        var pixels: [(point: CGPoint, couleur: CGColor)] = []
        for y in stride(from: 0, to: hauteur, by: pas) {
            for x in stride(from: 0, to: largeur, by: pas) {
                let i = (y * largeur + x) * 4
                guard octets[i + 3] > 0 else { continue }
                let dx = (CGFloat(x) + 0.5 - CGFloat(largeur) / 2) * (retournee ? -1 : 1)
                let couleur = CGColor(srgbRed: CGFloat(octets[i]) / 255, green: CGFloat(octets[i + 1]) / 255,
                                      blue: CGFloat(octets[i + 2]) / 255, alpha: 1)
                pixels.append((CGPoint(x: dx * pixel, y: (CGFloat(hauteur - y) - 0.5) * pixel), couleur))
            }
        }
        return pixels
    }

    /// Les pupilles bougent d'un pixel de grille vers la cible (de profil : seulement en hauteur).
    func regarder(_ direction: CGVector) {
        let longueur = max(hypot(direction.dx, direction.dy), 0.001)
        let cible = CGPoint(x: (direction.dx / longueur).rounded(), y: (direction.dy / longueur).rounded())
        guard cible != regard else { return }
        regard = cible
        placerPupilles()
    }

    func cligner(_ clignement: CAAnimation) {
        pupilles.forEach { $0.add(clignement, forKey: "clignement") }
    }

    /// Endormie : pupilles presque fermées (tant que la pose « dort » n'est pas dessinée).
    func fermerYeux(_ fermes: Bool) {
        pupilles.forEach { $0.transform = fermes ? CATransform3DMakeScale(1, 0.12, 1) : CATransform3DIdentity }
    }

    func teindre(_ teinte: CGColor, animer: Bool) {
        for calque in [lueur, lisere] + pupilles {
            if animer {
                let transition = CABasicAnimation(keyPath: "backgroundColor")
                transition.fromValue = calque.backgroundColor
                transition.toValue = teinte
                transition.duration = 0.3
                calque.add(transition, forKey: "couleur")
            }
            calque.backgroundColor = teinte
        }
    }

    /// Chaque pupille est centrée sur son œil puis calée sur la grille, pour rester nette.
    private func placerPupilles() {
        let yeux = poseActuelle.flatMap { planche.yeux[$0] } ?? []
        let cote = Reglages.pupilleEnPixels
        // De profil, l'œil est déjà à l'avant du verre : la pupille ne bouge qu'en hauteur.
        let decalageX = poseActuelle?.deProfil == true ? 0 : regard.x
        for (i, pupille) in pupilles.enumerated() {
            guard i < yeux.count else {
                pupille.isHidden = true
                continue
            }
            let coin = CGPoint(x: (yeux[i].x - cote / 2).rounded() + decalageX,
                               y: (yeux[i].y - cote / 2).rounded() + regard.y)
            pupille.position = CGPoint(x: (coin.x + cote / 2) * pixel, y: (coin.y + cote / 2) * pixel)
            pupille.isHidden = false
        }
    }
}
