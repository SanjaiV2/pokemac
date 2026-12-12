// Reconnaît le plein écran à partir des fenêtres d'une app (Swift pur, testable sans écran).

import CoreGraphics

enum DetectionPleinEcran {
    /// Une fenêtre à l'écran, en coordonnées CoreGraphics (origine en haut à gauche).
    struct Fenetre {
        var cadre: CGRect
        /// Niveau de la fenêtre : 0 = normale, 24 = barre des menus du système.
        var niveau = 0
        var visible = true
    }

    /// Vrai si une de ces fenêtres (toutes de la même app) est en plein écran. Deux cas :
    /// 1. elle couvre exactement un écran entier (écran sans encoche, jeu, vidéo) ;
    /// 2. écran à encoche : macOS l'arrête sous l'encoche. Une fenêtre simplement agrandie, Dock
    ///    masqué, a alors exactement le même cadre. Ce qui les distingue : en plein écran
    ///    seulement, l'app possède sa propre barre des menus, au-dessus de celle du système.
    static func estPleinEcran(fenetres: [Fenetre], ecrans: [CGRect]) -> Bool {
        ecrans.contains { ecran in
            let barre = fenetres.first { estBarreDesMenus($0, de: ecran) }
            return fenetres.contains { fenetre in
                guard fenetre.visible else { return false }
                if quasiEgal(fenetre.cadre, ecran) { return true }
                guard let barre, fenetre.niveau == 0 else { return false }
                let sousLaBarre = CGRect(x: ecran.minX, y: barre.cadre.maxY,
                                         width: ecran.width, height: ecran.maxY - barre.cadre.maxY)
                return quasiEgal(fenetre.cadre, sousLaBarre)
            }
        }
    }

    /// La barre des menus que l'app possède en plein écran : en haut de l'écran, sur toute sa largeur.
    /// Elle est transparente tant que la souris n'est pas en haut : on ne regarde donc pas `visible`.
    private static func estBarreDesMenus(_ fenetre: Fenetre, de ecran: CGRect) -> Bool {
        fenetre.niveau > Int(CGWindowLevelForKey(.mainMenuWindow))
            && abs(fenetre.cadre.minX - ecran.minX) < 1 && abs(fenetre.cadre.minY - ecran.minY) < 1
            && abs(fenetre.cadre.width - ecran.width) < 1
            && fenetre.cadre.height < ecran.height / 10
    }

    private static func quasiEgal(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) < 1 && abs(a.minY - b.minY) < 1 && abs(a.width - b.width) < 1 && abs(a.height - b.height) < 1
    }
}
