# A5 — Disparition plein écran / réunion (2026-12-11, personne A, branche `a/plein-ecran`)

## Ce qui a été fait
Quand B signale le plein écran (vidéo, jeu, présentation, partage d'écran) ou une réunion, la créature disparaît en fondu et revient en fondu à la sortie. En veille ou écran verrouillé, elle se met en pause complète : plus aucun calcul (mesuré : 0 % de CPU). Le menu du clic droit propose aussi « Cacher 1 heure ». Comme les capteurs de B n'existent pas encore, un panneau de test permet d'envoyer à la main tous les événements du Contrat.

## Fichiers touchés
- `Creature/Scene/ControleurCreature+Visibilite.swift` : cacher / réapparaître, avec plusieurs raisons possibles en même temps.
- `Creature/Scene/ControleurCreature+Evenements.swift` : `recevoir(_:)`, la porte d'entrée des événements de B.
- `Creature/Debug/PanneauDebug.swift` : **provisoire**, boutons qui simulent tous les événements de B.
- `Creature/Debug/MenuProvisoire.swift` : ajoute « Cacher 1 heure » et « Panneau de test… ».
- `Creature/Scene/ControleurCreature.swift` : garde les raisons d'absence.
- `Commun/Reglages.swift` *(commun)* : `dureeFondu`, `seCacherEnReunion`.

## Comment ça marche
1. B appelle `creature.recevoir(.pleinEcran(actif: true))` (ou `.reunion`, `.veille`, `.verrouillage`…).
2. La raison est ajoutée à la liste des absences. Si elle était visible, elle s'efface en fondu (0,4 s ; tout de suite pour la veille).
3. Une fois effacée : la fenêtre est retirée, l'horloge des images et la lecture des fenêtres s'arrêtent (0 % de CPU).
4. Quand la dernière raison disparaît, tout redémarre, la carte est relue et elle revient en fondu. Si sa fenêtre a disparu entre-temps, elle tombe.

Pour tester : clic droit sur la créature → « Panneau de test… » → cocher « Plein écran ».

## Pour changer
- Durée du fondu : `Reglages.swift`, `dureeFondu`.
- Se cacher en réunion : `Reglages.swift`, `seCacherEnReunion` (deviendra un vrai réglage de B).

## Limites connues
- La détection du plein écran et des réunions est côté B (capteurs) : pour l'instant, seulement par le panneau de test.
- « Cacher 1 heure » n'est pas gardé si on quitte l'app.
