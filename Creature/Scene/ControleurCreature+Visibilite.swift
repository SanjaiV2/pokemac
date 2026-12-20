import AppKit
import QuartzCore

/// Pourquoi la créature est cachée ou en pause.
enum RaisonAbsence: Hashable {
    /// Plein écran sacré (vidéo, jeu, présentation, partage d'écran) : elle disparaît en fondu.
    case pleinEcran
    case reunion
    /// « Cacher 1 heure » demandé depuis le menu.
    case demande
    /// Profil effacé : elle s'en va pendant qu'on en choisit une nouvelle à l'accueil.
    case sansProfil
    /// Veille ou écran verrouillé : pause complète, 0 % de CPU.
    case veille
    case verrouillage
    /// Partie porter un mot à un ami, ou en voyage pendant que le Mac dormait.
    case livraison
    case voyage
    /// Partie chez un ami : sa créature est là-bas, une visite en direct.
    case visite
}

/// Disparaître et revenir (règle d'or n° 6 : le plein écran est sacré).
extension ControleurCreature {
    var estCachee: Bool { !absences.isEmpty }

    /// Cache la créature pour une raison ; elle revient quand toutes les raisons sont levées.
    func cacher(_ raison: RaisonAbsence, sansFondu: Bool = false) {
        let etaitVisible = absences.isEmpty
        absences.insert(raison)
        facteur.actualiserSilence()
        guard etaitVisible else { return }
        let fondu = sansFondu || [.veille, .verrouillage].contains(raison) ? 0 : Reglages.dureeFondu
        animerOpacite(vers: 0, duree: fondu)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(fondu))
            guard let self, self.estCachee else { return }
            self.fenetres.fenetre.orderOut(nil)
            self.fenetres.mettreEnPause(true)
            self.monde.arreter()
        }
    }

    func reapparaitre(_ raison: RaisonAbsence) {
        guard absences.remove(raison) != nil else { return }
        facteur.actualiserSilence()
        guard absences.isEmpty else { return }
        monde.demarrer()
        monde.lire(forcer: true)
        fenetres.fenetre.orderFrontRegardless()
        fenetres.mettreEnPause(false)
        animerOpacite(vers: 1, duree: Reglages.dureeFondu)
    }

    /// Profil effacé : elle disparaît en fondu (et tout ce qu'elle faisait s'arrête) jusqu'à `renaitre`.
    func partir() {
        finirChuteEvitee()
        passage = nil
        scene = nil
        absences.subtract([.livraison, .voyage])
        apparence.gigoter(false)
        cachette = nil
        apparence.montrerSeulement(xMin: nil, xMax: nil)
        tacheRetour?.cancel()
        cacher(.sansProfil)
    }

    /// Une nouvelle créature, choisie à l'accueil après `partir` : cerveau et habitudes neufs,
    /// elle arrive par le haut de l'écran comme au premier lancement.
    func renaitre(_ profil: ProfilCreature) {
        cerveau = Cerveau(maintenant: maintenant)
        comportement = Comportement()
        interaction = EtatInteraction()
        appliquer(profil)
        absences.remove(.demande)
        reapparaitre(.sansProfil)
        apparaitre()
    }

    /// Menu « Cacher 1 heure ».
    func cacherPendant(_ duree: TimeInterval) {
        cacher(.demande)
        tacheRetour?.cancel()
        tacheRetour = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(duree))
            guard !Task.isCancelled else { return }
            self?.reapparaitre(.demande)
        }
    }

    private func animerOpacite(vers cible: Float, duree: TimeInterval) {
        let calque = apparence.racine
        let fondu = CABasicAnimation(keyPath: "opacity")
        fondu.fromValue = calque.presentation()?.opacity ?? calque.opacity
        fondu.toValue = cible
        fondu.duration = duree
        calque.opacity = cible
        calque.add(fondu, forKey: "fondu")
    }
}
