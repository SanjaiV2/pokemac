# Chaque perso tape au clavier à sa façon (2026-12-17, personne A, branche `a/frappe-perso`)

## Ce qui a été fait

- Quand on code (activité `taperClavier`) et qu'elle est près de la fenêtre active, l'emoji ⌨️ est remplacé par une animation propre au perso :
  - le Codeur tape sur son clavier lumineux (`code1` / `code2`, déjà dessinés) ;
  - le Rêveur piétine le clavier avec ses pattes ;
  - le Lecteur tape sur un petit portable ;
  - la Gamer tape à fond sur un clavier gamer ;
  - le Bavard picore les touches avec son bec.
- Des symboles de code montent pendant qu'elle tape, de sa teinte. L'écran et les touches brillent dans sa teinte (lueur).
- 8 images générées avec Gemini (modèle rapide). La 2e image de chacun est une retouche de la 1re, pour que le clavier ne change pas.
- Sans ces images, l'emoji ⌨️ reste ; avec « Réduire les animations », une seule image.

## Fichiers touchés

- `Creature/Corps/Pose.swift` (`frappe1`, `frappe2`, `Pose.frappe(disponibles:)`), `Creature/Scene/ControleurCreature.swift`, `+Attente.swift`, `+Vie.swift`, `+Cerveau.swift`.
- `Commun/Reglages.swift` (partagé) : `imagesParFrappe`.
- `Outils/NettoyageImages/Commande/main.swift`, `Ressources/Brut/{Reveur,Lecteur,Gamer,Bavard}/frappe*`, `Ressources/Images/*-frappe*`, yeux du Rêveur.
- `Tests/PoseTests.swift` (+1 test).

## Limites connues

- Pas vérifié en tapant dans une vraie appli de code : seulement les tests et un aperçu animé.
- Les autres activités (navigation, vidéo, musique…) gardent leur emoji pour l'instant.
