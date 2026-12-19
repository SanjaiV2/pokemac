# V2 : elle porte tes mots (2026-12-19, personne A, branche `v2`)

## Ce qui a été fait

- Livraison : elle prend sa sacoche, court hors de l'écran et revient dire « Donné à Sanjai ! ».
- Visite : la créature de l'ami entre, s'arrête près de la souris et tend le mot. Sans clic, elle le pose sur le Dock.
- Écrire et lire un mot : 5 papiers, un emoji, Répondre, Réagir, Garder, Signaler.
- Toc-toc, petit panneau de statut, 8 voyages avec carte postale et souvenir, parapluie et neige, rappels de santé, fichiers qu'on glisse sur elle.
- Les objets portés se voient enfin sur elle. Le stade Adulte a sa cérémonie.
- Fiche en 4 onglets avec les amis, réglages en 4 onglets, « Écrire un mot » et « Ne pas déranger » dans le menu, petit journal du dimanche.

## Fichiers touchés

- `Creature/Visites/`, `Creature/Scene/ControleurCreature+Visites.swift`, `Creature/Corps/`.
- `Systeme/Interface/` (la partie de B) et `App/PokeMacApp.swift`, qui relie tout.

## Comment ça marche

- `Facteur` reçoit les `EvenementSocial` et joue une scène à la fois (`FileDeScenes`).
- `BandeVisite` fait marcher l'invitée dans une bande au ras du Dock. `Trajet` choisit où elle s'arrête, en laissant de la place à la créature de la maison.
- Les cartes, les papiers et les objets sont dessinés en code : aucune nouvelle image.

## Pour changer

- Vitesses, durées et distances : `ReglagesVisites` dans `Commun/ReglagesV2.swift`.
- Tester sans réseau : le panneau de test a des boutons de faux réseau (« Sanjai se connecte », toc-toc, voyage…).

## Limites connues

- Vérifié avec les tests, des images des écrans et les scènes jouées par le vrai contrôleur. L'app complète a démarré sans erreur, mais personne ne l'a encore utilisée à la souris.
- Pas d'images jointes aux mots : prévu en V3, avec les visites en direct.
