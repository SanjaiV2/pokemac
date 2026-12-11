# A1 — Fenêtre transparente (2026-12-11, personne A, branche `a/fenetre`)

## Ce qui a été fait
L'app se lance sans icône dans le Dock et pose une fenêtre invisible sur chaque écran, au-dessus de tout et sur tous les Bureaux. Cette fenêtre laisse passer tous les clics : on peut travailler comme si elle n'existait pas. Sur l'écran principal, un carré orange de 48 points (la créature provisoire) est posé au-dessus du Dock. Le projet Xcode est maintenant décrit par `project.yml` (XcodeGen).

## Fichiers touchés
- `project.yml` *(commun)* : description du projet Xcode, lue par XcodeGen.
- `.gitignore` *(commun)* : ignore `PokeMac.xcodeproj`, qui est généré.
- `App/PokeMacApp.swift` *(commun)* : point d'entrée de l'app, démarre les fenêtres.
- `Commun/Reglages.swift` *(commun)* : `tailleCreature` (48) et `imagesParSeconde` (60).
- `Creature/Scene/FenetreScene.swift` : la fenêtre transparente qui laisse passer les clics.
- `Creature/Scene/SceneCreature.swift` : la scène SpriteKit à fond transparent, avec le carré.
- `Creature/Scene/GestionnaireFenetres.swift` : une fenêtre par écran, recréées quand un écran change.

## Comment ça marche
1. Au lancement, `GestionnaireFenetres` crée une `FenetreScene` par écran (`NSScreen.screens`).
2. Chaque fenêtre est sans bordure, transparente, au niveau de la barre de menu, visible sur tous les Bureaux, et ignore la souris (`ignoresMouseEvents = true`).
3. Dedans, une vue SpriteKit transparente affiche une `SceneCreature`. Seule celle de l'écran principal reçoit le carré ; les autres sont en pause (0 % de CPU).
4. Si on branche ou débranche un écran, tout est reconstruit.

Pour compiler : `brew install xcodegen` (une fois), puis `xcodegen generate` et ouvrir `PokeMac.xcodeproj`. L'app n'a pas encore de menu : on la quitte avec le bouton Stop de Xcode ou `pkill PokeMac`.

## Pour changer
- Taille du carré : `Commun/Reglages.swift`, ligne `tailleCreature`.
- Images par seconde : `Commun/Reglages.swift`, ligne `imagesParSeconde`.
- Couleur du carré provisoire : `Creature/Scene/SceneCreature.swift`, `afficherCreature`.
- Niveau de la fenêtre / comportement sur les Bureaux : `Creature/Scene/FenetreScene.swift`.

## Limites connues
- La créature ne bouge pas encore (physique = A3) et la hauteur du « sol » vient de la zone utile de l'écran, pas encore du vrai Dock (carte du monde = A2).
- On ne peut pas encore cliquer sur la créature (capture des clics à la volée = A4).
- La fenêtre ne s'affiche pas sur les Bureaux des apps en plein écran, mais la disparition en fondu (A5) n'est pas encore faite.
- Pas d'icône de barre de menu pour quitter (côté B).
- Mesuré sur un seul écran : 0,7 % de CPU et 63 Mo avec le carré immobile à 60 images/s.
