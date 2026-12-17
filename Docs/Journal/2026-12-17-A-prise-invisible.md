# On ne peut plus l'attraper pendant qu'elle est invisible (2026-12-17, personne A, branche `a/prise-invisible`)

## Ce qui a été fait

- Pendant la téléportation du Lecteur ou le respawn de la Gamer, la zone de prise est vide : la souris ne peut plus la saisir. Avant, on pouvait l'attraper alors qu'elle était invisible, et elle réapparaissait dans la main.

## Fichiers touchés

- `Creature/Scene/ControleurCreature+Gestes.swift`, `Tests/GestesTests.swift` (+1 test).

## Limites connues

- Pas vérifié à la souris dans l'app.
