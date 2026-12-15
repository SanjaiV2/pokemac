# Le Bavard s'attrape et descend plus vite, sans aura (2026-12-15, personne A, branche `a/bavard-prise`)

## Ce qui a été fait

- **Prise en l'air** : une créature en l'air s'attrape presque tout de suite (0,05 s de survol au lieu de 0,3 s) et dans une zone un peu plus large (14 points autour au lieu de 4). Avant, la zone de jeu bougeait sous la souris et on n'arrivait pas à attraper le phénix pendant sa longue descente. Au sol, rien ne change (elle ne vole toujours aucun clic).
- **Descente du phénix** : il tombe normalement, et n'ouvre les ailes qu'à 130 points de ce qu'il y a sous lui ; il freine alors en douceur et se pose ailes déployées (toujours sans être étourdi). Une chute de 300 points dure 0,8 s au lieu de plusieurs secondes.
- **Aura retirée** quand on le tient (elle ne rendait pas bien) ; il garde sa forme éveillée.

## Fichiers touchés

- `Creature/Scene/DetecteurGestes.swift` (`enLAir`), `ControleurCreature+Gestes.swift`, `+Visibilite.swift`.
- `Creature/Corps/MoteurPhysique.swift` (planer seulement près du sol), `Apparence.swift` (aura retirée), `Planche.swift`.
- `Commun/Reglages.swift` (partagé) : `delaiAvantCaptureEnLAir`, `margeCaptureEnLAir`, `hauteurPlane`, `freinagePlane` ; `tailleAura` et `dureePulsationAura` retirés.
- Tests : `GestesTests.swift` (+2), `PhysiqueTests.swift` (tests du phénix revus).

## Limites connues

- Vérifié par tests et banc d'essai ; la prise à la souris n'a pas été essayée en vrai par moi (pas de clics simulés).
