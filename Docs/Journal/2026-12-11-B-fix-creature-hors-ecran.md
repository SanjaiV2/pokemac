# 2026-12-11 — Correctif : créature bloquée hors de l'écran (B)

## Ce qui a été fait

- Reproduit le bug : Terminal en plein écran, la créature marche sur le haut de sa fenêtre, puis on revient au Bureau (Finder). Elle peut rester figée hors de l'écran, sans jamais se téléporter.
- Vérifié qu'il existait déjà avant la PR #8 : sur le commit `0d0c6f9`, elle reste figée à x = −605 sur 4 essais. Entre ce commit et `main`, le moteur physique, la carte du monde, la scène et l'horloge sont identiques ; la PR #8 ne touche qu'à la raison du masquage dans le cerveau.
- Correctif : la fenêtre « zone de jeu » garde toujours un morceau (48 pt) sur l'écran le plus proche.
- Ajouté un test qui reproduit le cas. Il échoue sans le correctif (horloge figée, créature à x = 1928) et passe avec.

## Fichiers touchés

- `Creature/Monde/CarteMonde.swift` (A) : nouvelle fonction `CarteMonde.origineZone(pieds:taille:ecrans:)`, en Swift pur et testable.
- `Creature/Scene/GestionnaireFenetres.swift` (A) : `placer(pieds:)` utilise cette fonction, et ne déplace la fenêtre que si l'origine change.
- `Tests/HorsEcranTests.swift` (nouveau) : 3 tests.

## Comment ça marche

La cause tient en trois étapes.

1. Quand on quitte un espace plein écran, macOS fait glisser ses fenêtres hors de l'écran. Pendant l'animation, `CGWindowListCopyWindowInfo` donne au Terminal des positions qui sautent de plusieurs centaines de points d'une lecture à l'autre (relevé réel : 1 → 87 → 293 → 429 → 738 → 1052 → … → 1534).
2. La créature posée dessus est « embarquée » : elle suit la fenêtre. En une seule image, elle se retrouve loin à droite de l'écran. Elle quitte sa plateforme, puis `placer` recentre la zone de jeu sur elle, donc entièrement hors de l'écran.
3. L'horloge de la scène est un `CADisplayLink` attaché à la vue. Une fenêtre qui n'est sur aucun écran ne reçoit plus d'images : la physique s'arrête. Le compteur `horsEcranDepuis` ne monte plus, et la téléportation de secours (5 s) ne se déclenche jamais. La créature reste figée dehors, et l'app tombe à environ 1 % de CPU.

Avec le correctif, la zone est bornée pour garder au moins `Reglages.tailleCreature` points sur l'écran le plus proche. L'horloge continue donc de battre, et la physique existante ramène la créature : le rebond sur le bord de l'écran, ou la téléportation après 5 s.

Le correctif ne change rien quand la créature est sur un écran : on a vérifié que les bornes ne s'appliquent alors jamais (test `surLEcranLaZoneNeChangePas`).

## Pour changer

- La taille du morceau gardé à l'écran : `morceau` dans `CarteMonde.origineZone` (aujourd'hui `Reglages.tailleCreature`).
- Pour éviter qu'elle soit emportée par le glissement lui-même, il faudrait ignorer les déplacements de fenêtre trop grands dans `MoteurPhysique.avancerAuSol`. Ce n'est pas fait ici : on a gardé le changement minimal.

## Limites connues

- Elle est encore emportée un instant par le glissement, puis retombe sur le Dock (souvent près du bord droit). C'est le comportement normal d'une fenêtre qui « disparaît ».
- Le bug dépend du rythme des lectures de fenêtres : il n'apparaît pas à chaque changement d'espace.
- Pendant un coin secret, la physique est en pause par conception. Ce cas n'est pas touché.
