# V3-4 — L'interface des visites

Branche `b3/visite-interface` · 21/12/2026 · Personne B (Sanjai + Claude)

## Ce qui est fait
- Fenêtre « Amis » : un bouton **Aller voir** sur chaque ami en ligne (`Systeme/Interface/VueAmis.swift`, action `allerVoir` ajoutée à `ActionsAmis`).
- Menus : une ligne **Rentrer à la maison**, qui n'existe que pendant une visite (`Menus.swift`, `ActionsMenu.visite`).
- `App/PokeMacApp.swift` (fichier commun, 2 lignes) : branche ces deux actions sur la créature.
- Panneau de debug : section « Visites en direct (faux réseau) » pour voir toute la visite sans serveur (demande, il est chez toi, tu vas chez lui, il bouge à gauche/milieu/droite, refus, fin).

## À relire par A
- `Creature/Debug/PanneauDebug.swift` : une section de boutons de plus et `FauxAmis.visite`.
