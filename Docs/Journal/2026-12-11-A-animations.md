# A7 — Animations vivantes et coins secrets (2026-12-11, personne A, branche `a/animations`)

## Ce qui a été fait
La créature a des yeux qui suivent la souris quand elle est proche (sinon elle regarde devant elle). Elle respire, cligne des yeux et se balance doucement à des moments et des rythmes toujours un peu différents, pour ne jamais rejouer deux fois la même boucle. Elle rebondit légèrement à chaque pas et danse à 110 battements par minute quand de la musique joue. Endormie, elle ferme les yeux et respire plus lentement. Rarement (au plus une fois toutes les 15 min, une chance sur trois), elle se cache dans un coin secret : suspendue sous la barre de menu, sous l'encoche, ou à moitié cachée derrière le bord d'une fenêtre. Si l'utilisateur a activé « Réduire les animations », respiration, balancement, pas et danse sont coupés.

## Fichiers touchés
- `Creature/Corps/Apparence.swift` : yeux et pupilles, `vivre`, `regarder`, `marcher`, `danser`, `montrerSeulement` (masque).
- `Creature/Corps/CoinsSecrets.swift` : où sont les cachettes possibles (Swift pur, testé).
- `Creature/Scene/ControleurCreature+Vie.swift` : regard et pas à chaque image, entrée et sortie des coins secrets.
- `Creature/Corps/MoteurPhysique.swift` : `percher(a:)`.
- `Creature/Scene/ControleurCreature.swift` : physique en pause pendant qu'elle est cachée.
- `Creature/Tests/CarteMondeTests.swift` : 2 tests des coins secrets.
- *(communs)* `Commun/Reglages.swift` (section « Animations et coins secrets »), `project.yml`.

## Comment ça marche
1. Les animations ponctuelles (souffle, clignement, balancement) sont lancées 4 fois par seconde au plus, chacune avec une durée et une amplitude tirées au hasard, puis jouées par macOS (pas de calcul pour l'app).
2. Le regard et le rebond des pas sont mis à jour à chaque image, seulement quand ils changent.
3. Coins secrets : la carte donne les cachettes possibles. Pour se cacher derrière une fenêtre, elle se place au bout d'une plateforme coupée par une fenêtre posée devant, et un masque cache la moitié de son corps.
4. En partant, elle retombe (coins suspendus) ou ressort à pied. Si on l'attrape, elle quitte sa cachette tout de suite.

CPU mesuré (version optimisée, 60 s) : 1,4 %.

## Pour changer
`Commun/Reglages.swift`, section « Animations et coins secrets » : `tempoDanse`, `distanceRegard`, `intervalleCoinSecret`, `chanceCoinSecret`, `dureeCoinSecretMin/Max`. Rythmes de respiration et de clignement : `Apparence.vivre`.

## Limites connues
- Le coin « corbeille » n'est pas fait : sa position dans le Dock n'est pas connue sans permission (à voir avec B, ou en lisant les préférences du Dock).
- Yeux et corps sont des formes provisoires en attendant les dessins.
- Pas encore testé à la main sur plusieurs écrans.
