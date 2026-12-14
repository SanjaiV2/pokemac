# Effacer le profil ramène à l'accueil (2026-12-14, personne A, branche `a/effacer-profil`)

## Ce qui a été fait

- Avant : « Effacer le profil… » (réglages) supprimait le profil, mais la créature restait et l'accueil ne revenait qu'au prochain lancement.
- Maintenant : la créature s'en va en fondu et l'écran d'accueil s'ouvre tout de suite. La nouvelle créature choisie arrive par le haut de l'écran, avec un cerveau neuf.

## Fichiers touchés

- `Creature/Scene/ControleurCreature+Visibilite.swift` : raison d'absence `sansProfil`, `partir()` et `renaitre(_:)`.
- `Creature/Scene/ControleurCreature.swift` : `apparaitre()` n'est plus privée.
- `App/PokeMacApp.swift` (partagé) : `recommencer()` (efface, fait partir la créature, rouvre l'accueil) ; une 2e naissance utilise `renaitre` au lieu de tout redémarrer.

## Vérification

- Banc d'essai (vrai contrôleur) : née → partie (invisible, même avec « Cacher 1 heure » actif) → renaît dans la nouvelle espèce, tombe et se pose.
- `swift test` et builds Debug/Release sans erreur.

## Limites connues

- Si on ferme l'accueil sans choisir, il n'y a plus de créature jusqu'au prochain lancement (l'accueil revient alors).
- La fiche (B), si elle était ouverte, garde l'ancien profil affiché jusqu'à sa fermeture.
