# La gameuse, le phénix et des objets plus visibles (2026-12-15, personne A, branche `a/gamer-bavard`)

## Ce qui a été fait

- **Dessins de la gameuse (Gamer)** : une écolière en uniforme marin bleu nuit, nœud rouge, longues couettes, manette dans les mains (boutons en lueur). 11 poses + sa manette seule dans `Ressources/Images/Gamer-*.png`.
- **Elle ne tombe jamais** : comme le Lecteur, quand on la lâche, qu'on la lance ou que son sol disparaît, c'est sa manette qui tombe. Elle la récupère façon jeu vidéo :
  1. elle vole en éclats de pixels (ses vraies couleurs) qui s'envolent et s'éteignent ;
  2. la manette tombe en tournant puis se pose ;
  3. une bulle « CONTINUE? 3 », « 2 », « 1 » s'affiche au-dessus de la manette ;
  4. elle réapparaît en clignotant à côté et la ramasse (pose `ramasse`).
- **Dessins du Bavard** : un phénix rouge et noir, crête de flammes en lueur. 10 poses + une plume seule.
  - **En tombant**, il sème des plumes derrière lui : elles descendent en se balançant puis s'effacent.
  - **Tenu à la souris**, il passe en forme éveillée (pose `tenue` : ailes ouvertes, flammes de la couleur choisie à l'accueil) avec une aura qui pulse derrière lui.
- **Lunettes du Lecteur et manette plus grosses** pendant leur chute : leur dessin est maintenant affiché à taille réelle (un pixel du dessin = un point), deux fois plus grand qu'avant pour les lunettes.

## Fichiers touchés

- `Creature/Corps/ChuteEvitee.swift` : deux styles, `teleportation` (Lecteur) et `respawn` (gameuse), et le compte à rebours.
- `Creature/Scene/ControleurCreature+ChuteEvitee.swift` (renommé depuis `+Lunettes.swift`) : déroule les deux styles, la bulle CONTINUE?, les plumes du phénix.
- `Creature/Scene/ControleurCreature.swift` : effets laissés à un endroit fixe de l'écran (éclair, éclats, plumes) alors que la zone de jeu bouge. `+Gestes.swift`, `+Visibilite.swift` : l'aura s'allume quand on l'attrape et s'éteint quand on le lâche ou qu'il part.
- `Creature/Corps/Apparence.swift` : effets `desintegrer`, `clignoterRespawn`, `aura`, `plume`. `Planche.swift` : lit `-lunettes`, `-manette` et `-plume` et les rogne à leur dessin. `Pose.swift` : pose `ramasse`.
- `Commun/Reglages.swift` (partagé) : `hauteurManette`, `echelleObjetQuiTombe` (remplace `echelleLunettes`), réglages du respawn, des plumes et de l'aura.
- `Ressources/Brut/Gamer/`, `Ressources/Brut/Bavard/` (images Gemini + `ajustements.json`), `Ressources/Images/Gamer-*`, `Bavard-*`, `Outils/NettoyageImages/Commande/main.swift` (planches `ramasse`, `manette`, `plume`).
- `Tests/ChuteEviteeTests.swift` : 3 tests de plus pour le respawn (9 en tout).

## Comment ça marche

Tout dépend des dessins, pas de l'espèce : `<Espece>-lunettes.png` donne la téléportation, `<Espece>-manette.png` le respawn, `<Espece>-plume.png` les plumes et l'aura.

## Pour changer

`Reglages.swift`, rubriques « Le Lecteur et la gameuse ne tombent jamais » et « Bavard (le phénix) ».

## Limites connues

- Vérifié sur un banc d'essai (vrai contrôleur, chute et prise déclenchées par le code) ; pas encore essayé à la souris dans l'app.
- Si on attrape la gameuse pendant le compte à rebours, elle réapparaît directement dans la main.
