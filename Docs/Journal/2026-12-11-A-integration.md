# Intégration A + B (2026-12-11, personne A, branche `a/integration`)

## Ce qui a été fait
Les 8 tâches de A (créature) sont réunies avec `main` (projet Xcode de B et capteurs B1) sur une branche à part, sans toucher à `main`. Les capteurs de B sont branchés sur le cerveau de la créature : changer d'app, la batterie, l'heure, l'inactivité, la veille, le plein écran et les réunions la font réagir pour de vrai, sans passer par le panneau de test. **À relire par B avant de fusionner dans `main`.**

## Fichiers touchés
- `Commun/Contrat.swift` *(commun)* : la version de B, plus `EtatCreature`, `Humeur` et `DemandeCreature` à la place de « à définir par A ».
- `App/PokeMacApp.swift` *(commun)* : seul point d'entrée ; démarre la créature puis `CentraleCapteurs`, dont les événements vont à `creature.recevoir(_:)`.
- `PokeMac/PokeMac/PokeMacApp.swift`, `ContentView.swift` *(B)* : **supprimés** (point d'entrée modèle de B, remplacé comme prévu dans sa fiche B1).
- `PokeMac/PokeMac.xcodeproj/project.pbxproj` *(B)* : `INFOPLIST_KEY_LSUIElement = YES` (pas d'icône dans le Dock), rien d'autre.
- `Creature/Accueil/` : utilise `ProfilCreature`, `Espece` et `Couleur` du Contrat. Les textes, symboles et couleurs sont ajoutés par des extensions, et la sauvegarde provisoire passe par une petite structure `Codable`.
- `Creature/Corps/Dessin.swift` : `Calque` est `nonisolated` (le projet de B isole tout sur le fil principal par défaut).
- `Creature/Tests/` → `Tests/` : sortis de `Creature/` pour ne pas être compilés dans l'app (le projet de B inclut tout le dossier).
- `Package.swift` : nouveau, sert **seulement** à lancer les tests (`swift test`).
- `project.yml` (XcodeGen) : **supprimé**, on garde le projet Xcode de B.

## Comment ça marche
1. On ouvre et compile `PokeMac/PokeMac.xcodeproj` (projet de B). Il inclut les dossiers `App`, `Commun`, `Creature`, `Systeme`, `Reseau` et `Serveur`.
2. Au lancement, `App/` ouvre l'accueil s'il n'y a pas de profil, sinon fait naître la créature et démarre les capteurs.
3. Chaque événement d'un capteur → `ControleurCreature.recevoir` → cerveau (réactions) et visibilité (plein écran, réunion, veille).
4. Tests : `swift test` à la racine (48 tests, logique pure).

Vérifié : compile sans erreur ni avertissement avec les réglages de B (Swift 6, `MainActor` par défaut, bac à sable) ; 48 tests OK ; dans le bac à sable, l'accueil s'ouvre, la créature lit bien les fenêtres et marche dessus, et les événements des capteurs arrivent au cerveau. 1,2 % de CPU sur 60 s (version optimisée).

## Pour changer
- Où vont les événements des capteurs : `App/PokeMacApp.swift`, `capteurs`.
- Fichiers compilés dans les tests : `Package.swift`, liste `sources`.

## Limites connues (à voir avec B)
- Le menu du clic droit, le panneau de test et le stockage du profil sont toujours **provisoires** (`Creature/Debug/`, `Creature/Accueil/StockageProvisoire.swift`) : à remplacer par la fiche, le menu et la mémoire locale de B.
- `ReglagesCapteurs` (B) est encore à part, pas dans `Commun/Reglages.swift`.
- La micro-réaction « corbeille vidée » manque au Contrat.
- Le projet de B n'a pas de cible de tests : d'où `Package.swift`. On peut ajouter une vraie cible plus tard.
