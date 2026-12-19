# V2 : optimisation

## Ce qui a été fait
Temps de processeur de l'app (Release, M4, % d'un cœur), mesuré avec les deux versions en même temps :

| Situation | Avant | Après |
|---|---|---|
| Créature éveillée, rien d'ouvert | 1,7 % | 0,8 % |
| Menu ouvert, puis refermé | 10 % | 1 à 1,5 % |
| Fiche ouverte, puis refermée | 19 à 22 % | 1,4 à 1,6 % |
| Créature endormie, après avoir ouvert la fiche | 22 % | 0,5 % |

Mémoire : environ 30 Mo, inchangée. Réveils du processeur : presque deux fois moins.

- **Le gros défaut** : le portrait animé de la fiche et du menu continuait à tourner en SwiftUI, fenêtre fermée. Il est maintenant joué par macOS (Core Animation), sans calcul dans l'app. Ses poses ne se fondent plus l'une dans l'autre : il est plus net.
- **La boucle de la créature** : 60 images/s quand elle saute, 30 quand elle marche ou que la souris est près, 15 immobile, 10 endormie.
- **Les fenêtres** : lues 8 fois par seconde quand elles bougent, 3 fois quand rien ne change depuis 3 s.
- **Écran verrouillé ou veille** : les relevés (plein écran, presse-papiers, caméra, corbeille) s'arrêtent.
- **Réseau** : un signal toutes les 30 s au lieu de 15 quand aucun ami n'est en ligne.

## Fichiers touchés
- `Systeme/Interface/CalquesPortrait.swift` (nouveau), `PortraitCreature.swift`
- `Creature/Scene/Cadence.swift` (nouveau), `ControleurCreature.swift`, `Creature/Monde/ObservateurMonde.swift`, `Creature/Corps/Planche.swift`
- `Systeme/Capteurs/CentraleCapteurs.swift`, `Reseau/ServiceSocial.swift`, `Commun/Reglages.swift`, `Commun/ReglagesV2.swift`
- `Tests/CadenceTests.swift` (nouveau)

## Pour changer
- `imagesParSecondeRepos`, `imagesParSecondeSommeil`, `distanceSourisProche`, `lecturesFenetresCalmes`, `delaiFenetresCalmes` dans `Reglages.swift`.
- `battementSeul` dans `ReglagesV2.swift` : toujours sous les 45 s après lesquelles le serveur nous croit hors ligne.

## Limites connues
- Si aucun ami n'est en ligne, l'arrivée d'un ami ou d'un mot se voit en 30 s au plus, au lieu de 15.
- Une fenêtre fermée au clavier alors que rien ne bougeait : la créature tombe un tiers de seconde après, au plus.
- Ne pas animer une vue de la fiche ou du menu en continu avec SwiftUI (`TimelineView`, `repeatForever`) : elle tourne même fenêtre fermée.
