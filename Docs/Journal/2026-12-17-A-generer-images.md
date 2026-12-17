# Génération des planches avec l'API Gemini (2026-12-17, personne A, branche `a/generer-images`)

## Ce qui a été fait

- **Outil `generer-images`** : génère une planche avec l'API Gemini et l'écrit dans `Ressources/Brut/<Espece>/`, prête pour `nettoyer-images`.
  - La référence de l'espèce est jointe automatiquement, et des règles de style sont ajoutées au prompt : mêmes couleurs que la référence (aucune nouvelle), fond vert, lueur cyan, pixels nets.
  - Modèle `pro` (le plus fidèle, par défaut) ou `rapide`.
  - Pour une image qui doit rester identique à une pose existante, on joint cette pose (`--ref`, `--sans-reference`) et on demande de la retoucher : Gemini garde le corps au pixel près au lieu de redessiner le personnage.
- **Le Bavard chante** (son animation d'attente) : bec fermé, bec ouvert avec une note, en alternance. L'image a été faite en retouchant sa pose de face.
- **`nettoyer-images`** :
  - une vue est centrée sur son corps, pas sur les symboles qui flottent à côté (les images du Codeur qui tape sont refaites, mieux alignées) ;
  - un morceau détaché peut faire jusqu'à 14 colonnes ;
  - nouvel ajustement `"decaler"` pour aligner une pose sur une autre quand un détail collé au corps le décentre.
- `.env` (la clé Gemini) est ignoré par git.

## Fichiers touchés

- `Outils/GenerationImages/` (nouveau : `Logique/Generation.swift`, `Commande/main.swift`), `Package.swift` (partagé : cible et commande `generer-images`).
- `Outils/NettoyageImages/` (centrage sur le corps, `decaler`, planche `chante`).
- `Creature/Corps/Pose.swift` (`chante`), `AnimationAttente.swift`. `Ressources/Brut/Bavard/`, `Ressources/Images/Bavard-chante*`, `Codeur-code1*`, `Codeur.json`.
- Tests : `GenerationTests.swift` (4), `NettoyageTests.swift` (+1), `AnimationAttenteTests.swift` (+1).

## Comment ça marche

```
swift run generer-images Bavard chante "<ce qui change>" [--ref image] [--sans-reference] [--modele rapide] [--format 1:1]
swift run nettoyer-images Ressources/Brut/Bavard Ressources/Images Bavard
```
La clé est lue dans la variable `GEMINI_API_KEY` ou le fichier `.env` à la racine (jamais affichée).

## Limites connues

- Gemini garde mal un personnage d'une image à l'autre sur une planche entière (il a dessiné le Bavard de profil pour chanter) : pour une animation, retoucher une pose existante marche bien mieux.
- Chaque génération est payante au-delà du quota gratuit (4 images pour ce travail).
