# PokéMac
Créature de bureau macOS (Swift + SpriteKit) construite à deux.

## Partage du travail
- **A — la créature** : fenêtre transparente, carte du monde, physique, gestes, cerveau, animations.
- **B — les systèmes** : capteurs, mémoire locale, espèces/objets, fiche, réglages, serveur/réseau.
- Lien entre les deux : `Commun/Contrat.swift` (événements + états), écrit ensemble.

## Règles
- `main` marche toujours. Une branche par tâche (`a/physique`, `b/batterie`).
- Fin de tâche = pull request, l'autre relit et fusionne.
- Les fichiers communs (`Commun/`, `App/`) se changent d'accord ensemble.
