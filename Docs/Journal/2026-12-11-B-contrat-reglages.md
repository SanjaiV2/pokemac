# Contrat, réglages et tests de B (2026-12-11, personne B, branche `b/contrat-reglages`)

## Ce qui a été fait
- **Contrat validé** : B valide les types proposés par A, `EtatCreature`, `Humeur` et `DemandeCreature`. La mention « à valider avec B » est remplacée par « validés par B le 2026-12-11 ». A est absent, la validation est donc faite sans sa relecture.
- **Nouvelle micro-réaction `corbeilleVidee`** dans le Contrat. Elle est détectée par un nouveau capteur sans permission et a 10 min de repos (cahier des charges). La créature répond par une bulle 🗑️, en attendant le dessin « salue les fichiers ».
- **`ReglagesCapteurs` déplacé** de `Systeme/Capteurs/Capteur.swift` vers `Commun/Reglages.swift`. Le nom ne change pas, aucun appel à modifier.
- **`swift test` lance aussi les tests de B** : tout `Systeme/` est compilé dans la cible de test, et 17 tests B1 à B3 sont ajoutés. Au total, 65 tests (48 de A + 17 de B).

## Fichiers touchés
- `Commun/Contrat.swift` *(commun)* : `MicroReaction.corbeilleVidee` ; validation des types de A.
- `Commun/Reglages.swift` *(commun)* : `enum ReglagesCapteurs` ajouté à la fin, plus `releveCorbeille` (5 s) et le repos de `corbeilleVidee`.
- `Package.swift` *(commun)* : `Systeme` ajouté aux sources, `TableApps.json` exclu, outils 6.2 avec `defaultIsolation(MainActor.self)`.
- `Systeme/Capteurs/CapteurCorbeille.swift` *(nouveau)* : le capteur et `SuiviCorbeille`.
- `Systeme/Capteurs/Capteur.swift`, `CentraleCapteurs.swift` : réglages retirés ; capteur branché.
- `Tests/Systeme/CapteursTests.swift`, `TableAppsTests.swift`, `MicroReactionsTests.swift` *(nouveaux)*.
- **Fichiers de A** (à relire par A) :
  - `Creature/Cerveau/Cerveau.swift` : `repos(de:)` gagne `.corbeilleVidee: 600`. Sinon le `switch` ne compile plus.
  - `Creature/Scene/ControleurCreature+Cerveau.swift` : `jouer(_:)` gagne `case .corbeilleVidee: bulle("🗑️")`, pour la même raison.

## Comment ça marche
1. Le bac à sable interdit de lister `~/.Trash`, mais `stat()` sur le dossier reste permis. Pour un dossier, le nombre de liens vaut 2 + son nombre d'éléments. Le capteur ne lit que ce nombre, toutes les 5 s, et jamais un nom de fichier.
2. `SuiviCorbeille` émet quand ce nombre baisse jusqu'à « vide ». Vide veut dire 0 élément, ou 1 s'il y en avait au moins 2 avant, car Finder laisse souvent un `.DS_Store` caché.
3. La Centrale applique le repos de 10 min, puis le cerveau de A applique le sien.
4. Pour les tests SwiftPM, la cible est isolée sur le fil principal par défaut, comme le projet Xcode. Sans ce réglage, le code de B ne compile pas. Les 48 tests de A restent verts.

Vérifié :
- build Xcode sans avertissement ;
- `swift test` : 65/65 ;
- app réelle dans le bac à sable : un fichier de test mis à la corbeille 8 s puis supprimé donne bien `microReaction(corbeilleVidee)` à l'entrée du cerveau (`ControleurCreature.recevoir`).

## Pour changer
- Fréquence du relevé : `Commun/Reglages.swift`, `ReglagesCapteurs.releveCorbeille`. Repos : `reposMicroReactions[.corbeilleVidee]`.
- Règle « vide » : `SuiviCorbeille.observer` dans `CapteurCorbeille.swift`.
- Réaction de la créature : `ControleurCreature+Cerveau.swift`, `jouer(_:)` (côté A).

## Limites connues
- **Faux positif possible.** Si la corbeille contient un seul fichier et qu'on le remet en place (« Remettre »), c'est compté comme vidé.
- **Effet trop bref.** Un fichier jeté puis effacé en moins de 5 s peut passer inaperçu ; en usage normal, ça n'arrive pas.
- **Disques externes.** Seule la corbeille du disque principal est suivie : celles des disques externes (`.Trashes`) sont ignorées.
- **Avertissement `swift test`.** Il signale toujours des fichiers « non gérés » (fichiers de A non compilés dans les tests, Docs, README). Il existait avant cette PR, et le faire taire demanderait d'exclure un à un les fichiers de A.
