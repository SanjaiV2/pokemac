# 2026-12-12 — Correctif : plein écran non détecté sur un écran à encoche (B)

## Ce qui a été fait

- Sur un Mac à encoche, la créature restait visible par-dessus une app en plein écran (vu avec Terminal), et pouvait même se poser sur la barre des menus. C'est contraire à la règle d'or n° 6.
- Le capteur reconnaît maintenant ce plein écran : elle disparaît, puis revient quand on repasse au Bureau.
- Trouvé en vérifiant la PR #14, mais le défaut existait déjà dans `main` depuis B1.

## Fichiers touchés

- `Systeme/Capteurs/DetectionPleinEcran.swift` (nouveau) : la règle, en Swift pur et testable.
- `Systeme/Capteurs/CapteurPleinEcran.swift` : lit aussi le niveau des fenêtres et utilise cette règle.
- `Tests/Systeme/PleinEcranTests.swift` (nouveau) : 5 tests.

## Comment ça marche

Le capteur cherchait une fenêtre de la taille exacte de l'écran. Avec une encoche, macOS arrête la fenêtre plein écran sous l'encoche. Relevé sur un écran de 1470 × 956 :

| Cas | Fenêtre principale | Barre des menus de l'app (niveau 26) |
|---|---|---|
| Plein écran (Terminal, TextEdit, Claude) | 1470 × 923, y = 33 | oui, 1470 × 33, transparente |
| Fenêtre agrandie (« Remplir »), Dock masqué | 1470 × 923, y = 33 | non |

La taille seule ne suffit donc pas : une fenêtre agrandie aurait fait disparaître la créature. On demande les deux : la fenêtre remplit tout ce qui est sous la barre, **et** l'app possède sa propre barre des menus. L'ancienne règle (fenêtre égale à l'écran) reste valable pour les écrans sans encoche.

Toujours aucune permission : on lit la taille, le niveau et la transparence des fenêtres, jamais leur titre ni leur contenu.

## Comment tester

Vérifié sur un vrai écran à encoche : Terminal en plein écran → elle disparaît ; retour au Bureau → elle revient ; TextEdit agrandi → elle reste.

## Pour changer

- La règle : `DetectionPleinEcran.estPleinEcran`.
- La fréquence du relevé : `ReglagesCapteurs.relevePleinEcran`.

## Limites connues

- La barre de niveau 26 n'est pas documentée par Apple : à revérifier à chaque grande version de macOS.
- Deux apps côte à côte en plein écran (Split View) ne sont pas reconnues, comme avant.
- Non testé sur un écran externe.
