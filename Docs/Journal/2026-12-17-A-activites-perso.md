# Les activités dessinées à la place des emojis (2026-12-17, personne A, branche `a/activites-perso`)

## Ce qui a été fait

- Les emojis d'activité (🔍 🍿 🎵 ✉️ 🎨 ✏️ 🎮 🤫) sont remplacés par des objets en pixel art posés à côté d'elle, qui se balancent doucement. Leurs parties lumineuses prennent sa teinte.
  - Objets : loupe, popcorn, notes, lettre, palette, crayon, manette, casque (réunion).
- Chaque perso fait l'activité à sa façon quand il a les dessins :
  - messages et bureautique : il tape à sa façon (comme pour le code), avec la lettre ou le crayon à côté ;
  - navigation : le Lecteur lit son livre ; les autres ont la loupe ;
  - jeu : la Gamer joue avec sa manette ; les autres ont une manette à côté ;
  - vidéo : assis avec le popcorn ;
  - musique : il danse (déjà existant), avec les notes.
- Une seule image Gemini pour les 8 objets : Gemini les avait mis sur 2 rangées, je les ai remis sur une rangée sans en regénérer.
- Nouveau type `ActiviteDessinee` (logique testée) qui choisit les poses et l'objet selon l'activité et les dessins de l'espèce.

## Fichiers touchés

- `Creature/Corps/ActiviteDessinee.swift` (nouveau), `Planche.swift`, `Apparence.swift`, `Creature/Scene/ControleurCreature*.swift`.
- `Commun/Reglages.swift` et `Package.swift` (partagés) : `imagesParPoseActivite`, `ecartObjetActivite`, `balancementObjetActivite`, `dureeBalancementObjet` ; le nouveau fichier dans les sources des tests.
- `Ressources/Brut/Objet/activites.png`, `Ressources/Images/Objet-*`, `Outils/NettoyageImages/Commande/main.swift`.
- `Tests/ActiviteDessineeTests.swift` (4 tests).

## Limites connues

- Pour les activités sans pose propre (dessin, réunion, musique…), le perso est le même pour tous et seul l'objet change : il faudrait environ 80 images Gemini pour tout faire par perso.
- Les notes et le casque sont sombres : peu visibles sur un fond d'écran sombre.
- Pas vérifié dans l'app avec de vraies applis ouvertes : seulement les tests et un aperçu.
