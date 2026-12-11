# A4 — Gestes souris (2026-12-11, personne A, branche `a/gestes`)

## Ce qui a été fait
On peut maintenant jouer avec la créature : la survoler (elle se pousse si on insiste), cliquer (sursaut + son), cliquer 5 fois vite (elle boude 30 s, grisée), la caresser (3 passages de gauche à droite : ronronnement et cœurs), l'attraper (elle gigote au bout du curseur), la lancer (elle vole, rebondit sur les bords ; 3 lancers rapprochés = tournis), double-cliquer (demande « ouvrir la fiche »), clic droit (demande « ouvrir le menu »), et lui faire chasser le curseur (petits cercles rapides : elle court dessous et bondit ; si on s'arrête sur elle, elle est fière). Elle s'écarte quand on glisse une fenêtre ou un fichier près d'elle.

**Gros changement technique** : le rendu passe de SpriteKit à Core Animation, et la fenêtre plein écran par écran est remplacée par une « zone de jeu » (fenêtre de 576 × 384 points) qui reste fixe pendant que la créature bouge dedans. Mesuré : SpriteKit plein écran = 7 à 10 % de CPU, déplacer une petite fenêtre à chaque image = ~5 %, Core Animation + zone de jeu = **1,45 %**.

## Fichiers touchés
- `Creature/Scene/DetecteurGestes.swift` : reconnaît tous les gestes et décide quand capter les clics (Swift pur).
- `Creature/Scene/ControleurCreature+Gestes.swift` : la réponse à chaque geste (son + animation tout de suite).
- `Creature/Scene/VueCreature.swift` : vue à calques Core Animation, horloge synchronisée avec l'écran, transmission des clics.
- `Creature/Scene/FenetreScene.swift` : panneau « non activant » (ne vole jamais le focus).
- `Creature/Scene/GestionnaireFenetres.swift` : la zone de jeu qui se recentre, les calques debug des plateformes.
- `Creature/Corps/Apparence.swift` : réécrite en calques (écrasement, sursaut, tremblement, gigote, bulles, cœurs, étoiles, fumée).
- `Creature/Corps/Dessin.swift` : calques sans animation implicite, images de symboles et de bulles.
- `Creature/Corps/Comportement.swift` : `etourdir`, `bondir`.
- `Creature/Debug/MenuProvisoire.swift` : **provisoire**, menu du clic droit (afficher les plateformes, quitter) en attendant celui de B.
- `Creature/Tests/GestesTests.swift` : 8 tests des gestes.
- *(communs)* `Commun/Contrat.swift` (contrat de départ + `DemandeCreature`), `Commun/Reglages.swift`, `App/PokeMacApp.swift`, `project.yml`.

## Comment ça marche
1. À chaque image, le contrôleur lit la souris (`NSEvent.mouseLocation`, aucune permission) et la donne au `DetecteurGestes`.
2. Les clics ne sont captés que si la souris est sur la silhouette (48 × 48 + 4 points) depuis plus de 300 ms, et jamais si le bouton était déjà enfoncé en arrivant : sinon la fenêtre laisse tout passer (`ignoresMouseEvents`).
3. Quand elle capte, la vue transmet appui / glisser / relâcher / clic droit ; le détecteur en déduit clic, attraper, lancer (vitesse des 80 dernières ms), double-clic…
4. Chaque geste déclenche immédiatement un son et une animation (jouée par macOS, sans coût CPU pour l'app).
5. Double-clic et clic droit envoient une `DemandeCreature` à `App/`, qui la passe pour l'instant au menu provisoire.
6. 60 images/s quand elle bouge vite (en l'air, tenue, course), 30 quand elle marche ou reste sur place ; fenêtres relues 8 fois/s, 30 fois/s si un bouton de souris est enfoncé.

## Pour changer
Tout dans `Commun/Reglages.swift`, section « Gestes souris » : `delaiAvantCapture`, `delaiSePousser`, `nombreClicsRapides`, `dureeBoude`, `vitesseMinLancer`, `nombreLancersRepetes`, `passesCaresse`, `rayonMaxCercles`, `dureeChasse`, `distanceEcart`… Taille de la zone de jeu : `facteurLargeurZone`, `facteurHauteurZone`. Images/s : `imagesParSeconde`, `imagesParSecondeCalme`. Lectures des fenêtres : `lecturesFenetresParSeconde`, `lecturesFenetresRapides`. Sons : `Creature/Corps/Sons.swift`.

## Limites connues
- **À valider avec B** : l'ajout `DemandeCreature` dans le Contrat, et le passage de SpriteKit à Core Animation (le CLAUDE.md prévoyait SpriteKit).
- La fiche (double-clic) affiche juste une bulle 📇 : la vraie fiche est côté B.
- Pendant qu'elle est captée, un clic très rapide juste à côté d'elle peut être pris par la zone de jeu (la capture se met à jour 30 à 60 fois/s).
- Pas encore testé à la main sur plusieurs écrans.
