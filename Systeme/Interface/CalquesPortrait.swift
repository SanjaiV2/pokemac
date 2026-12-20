// Le dessin animé du portrait, en calques Core Animation : c'est macOS qui change les poses et
// fait flotter la créature. L'app ne calcule rien, que la fenêtre soit ouverte ou fermée.
// (En SwiftUI, la fiche et le menu étaient recalculés à chaque image, même fermés : 10 % de CPU.)

import SwiftUI

/// Une pose prête à montrer : le corps, sa lueur, le liseré (stade Adulte) et les objets portés.
struct ImagesPortrait: Equatable {
    let corps: CGImage
    var lueur: CGImage?
    var contour: CGImage?
    var habits: CGImage?
}

struct CalquesPortrait: NSViewRepresentable {
    let images: [ImagesPortrait]
    let teinte: CGColor
    /// De combien elle monte et descend, en points ([] : immobile).
    let flottement: [CGFloat]

    func makeNSView(context: Context) -> VuePortrait { VuePortrait() }

    func updateNSView(_ vue: VuePortrait, context: Context) { vue.contenu = self }

    static func memeDessin(_ a: CalquesPortrait, _ b: CalquesPortrait) -> Bool {
        a.images == b.images && a.teinte == b.teinte && a.flottement == b.flottement
    }
}

final class VuePortrait: NSView {
    var contenu: CalquesPortrait? {
        didSet {
            if let contenu, let oldValue, CalquesPortrait.memeDessin(contenu, oldValue) { return }
            dessiner()
        }
    }
    private let flotteur = Calque()
    private let contour = Calque()
    private let masqueContour = Calque()
    private let corps = Calque()
    private let lueur = Calque()
    private let masqueLueur = Calque()
    private let habits = Calque()

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = false
        for calque in [masqueContour, corps, masqueLueur, habits] { calque.magnificationFilter = .nearest }
        contour.mask = masqueContour
        lueur.mask = masqueLueur
        [contour, corps, lueur, habits].forEach(flotteur.addSublayer)
        layer?.addSublayer(flotteur)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) n'est pas utilisé")
    }

    /// Les clics vont au bouton qui contient le portrait.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        let cote = bounds.width
        flotteur.frame = bounds
        for calque in [corps, lueur, masqueLueur] { calque.frame = flotteur.bounds }
        // Le cadre élargi des habits, posé pile sur la créature (mêmes pixels).
        let pixel = cote / CGFloat(TenueDessinee.grille)
        let large = CGRect(x: -CGFloat(TenueDessinee.margeCotes) * pixel, y: 0,
                           width: CGFloat(TenueDessinee.grille + 2 * TenueDessinee.margeCotes) * pixel,
                           height: CGFloat(TenueDessinee.grille + TenueDessinee.margeHaut) * pixel)
        habits.frame = large
        contour.frame = large
        masqueContour.frame = CGRect(origin: .zero, size: large.size)
        dessiner()
    }

    /// macOS oublie les animations d'une vue retirée de sa fenêtre : on les remet à son retour.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        dessiner()
    }

    private func dessiner() {
        guard let contenu, window != nil else { return }
        lueur.backgroundColor = contenu.teinte
        contour.backgroundColor = contenu.teinte
        let images = contenu.images
        montrer(images.map(\.corps), sur: corps)
        montrer(images.map(\.lueur), sur: masqueLueur)
        montrer(images.map(\.contour), sur: masqueContour)
        montrer(images.map(\.habits), sur: habits)
        lueur.isHidden = images.allSatisfy { $0.lueur == nil }
        contour.isHidden = images.allSatisfy { $0.contour == nil }

        flotteur.removeAnimation(forKey: "flotte")
        guard contenu.flottement.count > 1 else { return }
        let flotte = CAKeyframeAnimation(keyPath: "position.y")
        flotte.isAdditive = true
        flotte.values = contenu.flottement + [contenu.flottement[0]]
        flotte.timingFunctions = contenu.flottement.map { _ in CAMediaTimingFunction(name: .easeInEaseOut) }
        repeter(flotte, duree: Double(contenu.flottement.count) * ReglagesFiche.dureePosePortrait, sur: flotteur, cle: "flotte")
    }

    private func montrer(_ images: [CGImage?], sur calque: CALayer) {
        calque.removeAnimation(forKey: "poses")
        calque.contents = images.first ?? nil
        guard Set(images.map { $0.map(ObjectIdentifier.init) }).count > 1 else { return }
        let poses = CAKeyframeAnimation(keyPath: "contents")
        poses.values = images.map { $0 ?? Self.vide }
        poses.calculationMode = .discrete
        repeter(poses, duree: Double(images.count) * ReglagesFiche.dureePosePortrait, sur: calque, cle: "poses")
    }

    private func repeter(_ animation: CAKeyframeAnimation, duree: TimeInterval, sur calque: CALayer, cle: String) {
        animation.duration = duree
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        // Toutes calées sur la même horloge : les poses, la lueur et les habits changent ensemble.
        animation.beginTime = 0.001
        calque.add(animation, forKey: cle)
    }

    /// Une image transparente, pour une pose sans lueur.
    private static let vide: CGImage = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                                 space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                                 bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
}
