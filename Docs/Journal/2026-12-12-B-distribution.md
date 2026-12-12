# 2026-12-12 — B8 Distribution : .dmg, icône, installation (B)

## Ce qui a été fait

- Un script construit l'app et un `.dmg` à partager : `scripts/construire-dmg.sh` → `build/PokeMac-0.1.0.dmg` (environ 1 Mo, Apple Silicon et Intel).
- Une icône d'app : la tête du Codeur sur fond orangé, dessinée à partir de nos images.
- Un guide pour les testeurs : `Docs/INSTALLATION.md`, et une section « Installer » dans le README.
- Version du projet : 0.1.0.
- Correctif : une app bien rangée dans Applications affichait quand même « range-la dans le dossier Applications ».

## Fichiers touchés

- `scripts/construire-dmg.sh`, `scripts/dessiner-icone.swift` (nouveaux).
- `PokeMac/PokeMac/Assets.xcassets/AppIcon.appiconset/` : l'icône, dans toutes les tailles.
- `PokeMac/PokeMac.xcodeproj/project.pbxproj` (fichier commun) : seulement `MARKETING_VERSION`, de 1.0 à 0.1.0.
- `Systeme/Interface/ModeleReglages.swift` et `Tests/Systeme/ReglagesTests.swift` : le correctif et son test.
- `Docs/INSTALLATION.md` (nouveau), `README.md`.

## Comment ça marche

- **Signature ad hoc :** pas de compte Apple payant, donc macOS bloque le premier lancement. Le guide montre « Ouvrir quand même ».
- **Droits :** Xcode ajoute un droit de débogage (`get-task-allow`). Le script le retire et resigne avec les autres droits (bac à sable, caméra, fichiers choisis).
- **Contrôles :** le script s'arrête si un droit, une architecture ou les images du Codeur manquent, ou si un chemin personnel se trouve dans l'app.
- **Ouverture au démarrage :** macOS répond « introuvable » tant que l'option n'a jamais été activée. On n'affiche l'avertissement que si l'app est hors d'un dossier Applications.

## Comment tester

`scripts/construire-dmg.sh`, puis suivre `Docs/INSTALLATION.md`. Vérifié sur un Mac Apple Silicon (macOS 26) : lancement depuis le `.dmg` puis depuis Applications, accueil, Codeur à l'écran, bulle 👋 quand la caméra s'allume, réglages et créature gardés d'un lancement à l'autre, patte, Quitter, aucun plantage. La partie Intel démarre avec Rosetta.

## Pour changer

- La version : `MARKETING_VERSION` dans le projet ; le nom du `.dmg` suit. Penser aussi au nom du fichier dans `INSTALLATION.md`.
- L'icône : `swift scripts/dessiner-icone.swift` après un changement de `Codeur-face.png`.

## Limites connues

- Pas encore essayé : le blocage de macOS sur un fichier téléchargé, l'ouverture réelle au démarrage de session, un vrai Mac Intel, macOS 14 et 15.
- Pas de mises à jour automatiques.

## À relire par A

- L'icône reprend ton dessin du Codeur (`Codeur-face.png` et sa lueur, pupilles ajoutées). Tes fichiers ne sont pas modifiés.
