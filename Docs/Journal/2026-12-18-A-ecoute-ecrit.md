# Elle écoute en réunion et écrit sur un carnet (2026-12-18, personne A, branche `a/ecoute-ecrit`)

## Ce qui a été fait

- **Réunion** : les 6 persos mettent un casque et écoutent, la tête qui penche (`ecoute1`). `ecoute2` est la même image en miroir, ce qui coûte 0 image.
  - L'objet casque posé à côté ne sert plus.
- **Messages et bureautique** : pour le Codeur, le Rêveur et le Lecteur, le perso écrit sur un carnet puis réfléchit, le crayon sur le menton (`ecrit1` / `ecrit2`).
  - Les autres gardent leur frappe au clavier avec la lettre ou le crayon à côté.
- Pour le Lecteur, Gemini avait dessiné deux personnages sur `ecrit2` : un seul a été gardé, à 48 pixels de haut.

## Fichiers touchés

- `Creature/Corps/Pose.swift`, `ActiviteDessinee.swift`, `Tests/ActiviteDessineeTests.swift`.
- `Outils/NettoyageImages/Commande/main.swift` : les planches `ecoute1`, `ecrit1`, `ecrit2`.
- `Ressources/Brut/…`, `Ressources/Images/…`.

## Limites connues

- Le plafond de dépenses Gemini est de nouveau atteint.
  - Il manque `ecrit2` pour la Gamer et le Touche-à-tout (leur `ecrit1` est prêt), et les 2 images d'écriture du Bavard : 4 images.
  - Tant qu'il manque une image, le perso tape au clavier comme avant.
- Le casque du Bavard lui passe un peu devant le visage.
