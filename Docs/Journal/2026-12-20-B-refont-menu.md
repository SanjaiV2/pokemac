# Refonte des menus : une fenêtre « Amis » à part (2026-12-20, personne B, branche `b2/Refont-menu`)

## Ce qui a été fait

- **Nouvelle fenêtre « Amis »** (menu de la patte et clic droit : ligne « Amis »). « Mes amis » : la liste, les demandes, son code, l'ajout d'un ami. « Mon compte » : pseudo, petit panneau, mode fantôme, notifications, code de secours, suppression du compte. Avant le compte, un seul écran : choisir son pseudo.
- **La fiche n'a plus d'onglet « Amis »** (Personnalité, Garde-robe, Souvenirs) et **les réglages non plus** (Général, Santé et météo, Bonus) : il n'y avait plus deux endroits pour la même chose.
- **« Ne pas déranger » est retiré des menus.** Les amis voient toujours « ne pas déranger » quand tu es en réunion ou en plein écran (c'est automatique). Les mots arrivent sans bruit dans tous les cas.
- Les invitations `pokemac://`, la ligne « Voir ta demande d'ami » et le bouton « Choisir un pseudo » ouvrent la fenêtre Amis.

## Fichiers touchés

- `Systeme/Interface/FenetreAmis.swift` (nouveau), `Menus.swift`, `VueFiche.swift`, `VueReglages.swift`, `VueReglages+Onglets.swift`, `ContenuFiche.swift`.
- `App/PokeMacApp.swift` (fichier commun) : la fenêtre Amis, `ouvrirAmis`, et la fin du câblage de « Ne pas déranger » (`basculerSilence` supprimé).
- Aussi : `.set: { activerNotifications($0) }` dans `VueReglages+Onglets.swift`, parce que le compilateur (Swift 6.3.3) plantait sur la référence directe à la méthode.

## À relire par A

- Rien dans `Creature/` n'a changé. Les événements `nePasDeranger` du contrat et du cerveau existent toujours (panneau de test) mais l'app ne les envoie plus.

## Limites connues

- Vérifié avec les tests (240 verts sur 241, le seul échec vient d'un contournement jetable de `Nettoyage.swift`, hors dépôt) et des images des écrans ; « Mon compte » et la liste d'amis remplie n'ont pas été vus à l'image (il faut un compte).
