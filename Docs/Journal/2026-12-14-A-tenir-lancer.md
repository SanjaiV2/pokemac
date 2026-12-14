# Tenir et lancer la créature (2026-12-14, personne A, branche `a/tenir-lancer`)

## Ce qui a été fait

- **Lancer** : la créature restait parfois collée à la souris après avoir relâché le bouton. macOS ne transmet pas toujours le « bouton relâché » quand la zone de jeu se déplace sous la souris pendant qu'on la tient. Maintenant, si le bouton est vu relâché à l'image suivante, elle est lâchée ou lancée quand même (avec la vitesse de la souris).
- **Tenue** : au lieu de gigoter autour de ses pieds, elle se balance comme un pendule depuis le haut de sa tête, pour qu'on voie bien qu'elle est suspendue au curseur.

## Fichiers touchés

- `Creature/Scene/DetecteurGestes.swift` : `observer` relâche la créature tenue quand le bouton n'est plus enfoncé.
- `Creature/Corps/Apparence.swift` : `gigoter` devient un balancement autour du haut du corps.
- `Commun/Reglages.swift` (partagé) : `balancementTenue` et `dureeBalancementTenue`.
- `Tests/GestesTests.swift` : 2 tests (lancer et lâcher sans l'événement « bouton relâché »).

## Vérification

- `swift test` : 154 tests passent ; builds Debug et Release sans erreur.
- Banc d'essai : pose tenue balancée autour du haut de la tête.
