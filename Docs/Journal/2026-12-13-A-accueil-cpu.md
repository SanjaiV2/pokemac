# Écran d'accueil moins gourmand (2026-12-13, personne A, branche `a/accueil-cpu`)

## Ce qui a été fait

- Les six petites créatures de l'écran d'accueil étaient animées par SwiftUI (`TimelineView`), recalculées à chaque image de l'écran (jusqu'à 120 par seconde) : environ 24 % de CPU tant que l'accueil était ouvert.
- Elles sont maintenant faites de calques Core Animation dont le système joue les animations en boucle, comme la vraie créature : environ 0 % de CPU. Même aspect et mêmes mouvements par espèce (sauts, flottement, va-et-vient, tête penchée, gonflement), clignement des yeux décalé selon l'espèce.

## Fichiers touchés

- `Creature/Accueil/FenetreAccueil.swift` : `PetiteCreature` devient une vue AppKit (`VuePetiteCreature`) à calques emboîtés (déplacement, rotation, étirement).

## Vérification

- Mesure hors de l'app (accueil ouvert seul, 30 s, build optimisé) : 24,3 % avant, 15,6 % en limitant SwiftUI à 30 images par seconde, 0,0 % avec Core Animation.
- Captures à 0,3 s d'écart : les créatures bougent et clignent.
- `swift test` : 152 tests passent ; builds Debug et Release sans erreur.

## Pour changer

- Mouvements de chaque espèce : `VuePetiteCreature.animer` (chaque mouvement est une oscillation avec sa période).
