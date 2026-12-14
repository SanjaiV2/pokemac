import Foundation
import ImageIO
import QuartzCore

/// Les dessins d'une espèce, lus dans le bundle de l'app (dossier `Ressources/Images`) :
/// pour chaque pose, le corps, la lueur (blanc là où ça brille) et le centre des yeux
/// (en pixels de grille, origine en bas à gauche). Fichiers écrits par `nettoyer-images`.
struct Planche {
    let corps: [Pose: CGImage]
    let lueur: [Pose: CGImage]
    let yeux: [Pose: [CGPoint]]
    /// L'objet qui tombe à sa place (les lunettes du Lecteur, `Lecteur-lunettes.png`) ; nil = elle tombe elle-même.
    var lunettes: CGImage?

    /// nil si l'espèce n'a aucune image. Nom des fichiers : `Codeur-face.png`, `Codeur-face-lueur.png`, `Codeur.json`.
    static func charger(espece: Espece) -> Planche? {
        let nom = espece.rawValue.prefix(1).uppercased() + espece.rawValue.dropFirst()
        var corps: [Pose: CGImage] = [:]
        var lueur: [Pose: CGImage] = [:]
        for pose in Pose.allCases {
            // Une pose sans image du corps est absente (elle sera remplacée par `Pose.repli`).
            guard let image = lireImage("\(nom)-\(pose.rawValue)") else { continue }
            corps[pose] = image
            lueur[pose] = lireImage("\(nom)-\(pose.rawValue)-lueur")
        }
        guard !corps.isEmpty else { return nil }
        return Planche(corps: corps, lueur: lueur, yeux: yeux(nom), lunettes: lireImage("\(nom)-lunettes"))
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
    private let planche: Planche
    private let disponibles: Set<Pose>
    /// Taille d'un pixel de la grille, en points.
    private let pixel: CGFloat
    private var poseActuelle: Pose?
    private var retournee = false
    private var regard = CGPoint.zero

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
        }
        retournee = retourner
        miroir.transform = retourner ? CATransform3DMakeScale(-1, 1, 1) : CATransform3DIdentity
        placerPupilles()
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
        for calque in [lueur] + pupilles {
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
