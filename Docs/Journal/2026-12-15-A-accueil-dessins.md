# L'écran d'accueil montre les vrais dessins (2026-12-15, personne A, branche `a/accueil-dessins`)

## Ce qui a été fait

- Sur l'écran d'accueil, chaque espèce déjà dessinée montre son dessin de face (Codeur, Rêveur, Gamer, Lecteur, Bavard) au lieu du carré de couleur provisoire. Les animations de chaque carte sont inchangées et la teinte choisie colore la lueur du dessin.
- Une espèce pas encore dessinée (Touche-à-tout) garde le carré avec des yeux.

## Fichiers touchés

- `Creature/Accueil/FenetreAccueil.swift` : `VuePetiteCreature` affiche le dessin s'il existe (`dessiner`, `teindre`).
- `Creature/Corps/Planche.swift` : `Planche.apercu(espece:)` lit seulement le dessin de face et sa lueur.

## Limites connues

- Une app lancée avant la fusion de la PR #22 n'a pas les images du Gamer et du Bavard : elle les montre en carré. Il faut relancer une version recompilée.
