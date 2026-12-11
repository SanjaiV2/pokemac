# A2 — Carte du monde (2026-12-11, personne A, branche `a/monde`)

## Ce qui a été fait
La créature « voit » maintenant l'écran comme un terrain de jeu : le haut du Dock est le sol, et le bord du haut de chaque fenêtre visible est une plateforme. Les parties d'un bord cachées par une fenêtre devant ne comptent pas. La carte est relue 15 fois par seconde. En attendant la physique (A3), le carré se pose sur la plus haute plateforme au milieu de l'écran, et les plateformes sont dessinées en vert (zone interdite des boutons en rouge).

## Fichiers touchés
- `Creature/Monde/CarteMonde.swift` : la carte (sol, plateformes, écrans, encoche), en Swift pur.
- `Creature/Monde/ObservateurMonde.swift` : lit les fenêtres et les écrans, reconstruit la carte quand quelque chose bouge.
- `Creature/Scene/ControleurCreature.swift` : relie la carte, les fenêtres de scène et la créature.
- `Creature/Scene/SceneCreature.swift` : conversion global → écran, dessin debug des plateformes.
- `Creature/Scene/GestionnaireFenetres.swift` : garde les scènes, met en pause les écrans sans créature.
- `Creature/Tests/CarteMondeTests.swift` : 7 tests de la carte.
- `App/PokeMacApp.swift`, `Commun/Reglages.swift`, `project.yml` *(communs)* : démarre le contrôleur, nouveaux réglages, cible de tests.

## Comment ça marche
1. `ObservateurMonde` appelle `CGWindowListCopyWindowInfo` 15 fois par seconde (aucune permission demandée).
2. Il garde les fenêtres normales (couche 0) visibles sur le Bureau actuel ; les fenêtres minimisées, cachées ou sur un autre Bureau n'apparaissent pas.
3. Si rien n'a bougé, il ne fait rien. Sinon, `CarteMonde` calcule les plateformes : bord du haut de chaque fenêtre, moins les parties recouvertes par les fenêtres devant, coupé par écran.
4. Le sol de chaque écran = haut du Dock s'il est en bas, sinon bas de l'écran. L'encoche est lue avec `auxiliaryTopLeftArea` / `auxiliaryTopRightArea`.

Lancer les tests : `xcodebuild -project PokeMac.xcodeproj -scheme PokeMac test` (ou Cmd+U dans Xcode).

## Pour changer
- Fréquence de lecture : `Reglages.swift`, `lecturesFenetresParSeconde` (8 si le CPU dépasse 2 %).
- Zone interdite des boutons : `Reglages.swift`, `zoneInterditeBoutons`.
- Taille min des fenêtres/plateformes : `largeurMinFenetre`, `hauteurMinFenetre`, `largeurMinPlateforme`.
- Apps ignorées (système, ou apps qui mentent sur leur position) : `ObservateurMonde.swift`, `appsIgnorees`.
- Couper les traits verts : `ControleurCreature.swift`, `afficherPlateformes`.

## Limites connues
- CPU : la lecture des fenêtres seule coûte ~1 % à 15 fois/s, d'où 8 fois/s depuis A4 (la mesure de départ, 1,5 à 1,8 %, était fausse). Pas testé sur un vieux Mac Intel.
- Pas encore testé avec des apps Electron ou des jeux (la liste d'exceptions est vide pour l'instant).
- Si le Dock est en masquage automatique, le sol est le bas de l'écran.
