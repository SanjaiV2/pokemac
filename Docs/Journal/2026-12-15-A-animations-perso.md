# Animations propres à chaque espèce et phénix qui plane (2026-12-15, personne A, branche `a/animations-perso`)

## Ce qui a été fait

- **Animations d'attente** : de temps en temps, quand elle est debout sans rien faire, chaque espèce joue la sienne (4 s environ) :
  - Codeur : tape sur un clavier holographique, des symboles de code de sa teinte montent au-dessus de lui ;
  - Rêveur : s'étire puis bâille ;
  - Lecteur : lit son livre et tourne les pages ;
  - Gamer : joue à la manette puis saute de joie.
  Elle s'arrête dès qu'elle bouge, s'endort, se cache ou qu'on l'attrape.
- **Le phénix plane** : en tombant, il ouvre les ailes et descend doucement (vitesse de chute plafonnée). En se posant, il déploie ses ailes un instant et lâche une gerbe de plumes. Il n'est plus étourdi après une longue chute.
- **Outil d'images** : un petit morceau détaché du personnage (un symbole qui flotte à côté) est rattaché à la vue la plus proche au lieu de compter comme une vue en plus.

## Fichiers touchés

- `Creature/Corps/AnimationAttente.swift` (nouveau) : la suite de poses de chaque animation, choisie d'après les dessins disponibles.
- `Creature/Scene/ControleurCreature+Attente.swift` (nouveau) : déclenchement, arrêt, symboles de code, atterrissage plané.
- `Creature/Corps/MoteurPhysique.swift` : `vitesseMaxChute` et `plane` (la hauteur de chute devient celle qui donne la vitesse d'arrivée).
- `Creature/Corps/Pose.swift` (11 poses), `Apparence.swift` (`symboleCode`), `ControleurCreature.swift`, `+Vie.swift`.
- `Commun/Reglages.swift` (partagé) : rubriques des animations d'attente et du phénix qui plane. `Package.swift` (partagé) : `AnimationAttente.swift` ajouté aux sources des tests.
- `Outils/NettoyageImages` : `regrouper` + nouvelles planches. `Ressources/Brut/*` (images Gemini, `ajustements.json`), `Ressources/Images/*`.
- Tests : `AnimationAttenteTests.swift` (6), `PhysiqueTests.swift` (+3), `NettoyageTests.swift` (+1).

## Comment ça marche

Tout dépend des dessins : une espèce qui a `code1` et `code2` tape, `baille1`/`baille2` bâille, `lit1`/`lit2` lit, `joue1`/`joue2` (+ `victoire`) joue ; une espèce qui a `plane` plane.

## Pour changer

`Reglages.swift`, rubriques « Animations d'attente » et « Bavard : il plane ».

## Limites connues

- Vérifié sur un banc d'essai (animations lancées par le code) ; le déclenchement au hasard n'a pas été attendu en vrai dans l'app.
- Le Bavard n'a pas encore d'animation d'attente (pas de dessin pour elle).
