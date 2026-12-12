# PokéMac
Créature de bureau macOS (Swift + SpriteKit) construite à deux.

## Installer
Pour essayer l'app, suis le guide : [Docs/INSTALLATION.md](Docs/INSTALLATION.md) (macOS 14 ou plus récent). macOS bloque l'app au premier lancement ; le guide explique quoi faire.

Pour construire soi-même le `.dmg` (il faut Xcode) : `scripts/construire-dmg.sh`. Le fichier arrive dans `build/`.

## Partage du travail
- **A — la créature** : fenêtre transparente, carte du monde, physique, gestes, cerveau, animations.
- **B — les systèmes** : capteurs, mémoire locale, espèces/objets, fiche, réglages, serveur/réseau.
- Lien entre les deux : `Commun/Contrat.swift` (événements + états), écrit ensemble.

## Règles
- `main` marche toujours. Une branche par tâche (`a/physique`, `b/batterie`).
- Fin de tâche = pull request, l'autre relit et fusionne.
- Les fichiers communs (`Commun/`, `App/`) se changent d'accord ensemble.
