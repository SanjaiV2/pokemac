# Le Touche-à-tout : un caméléon curieux de tout (2026-12-17, personne A, branche `a/touche-a-tout`)

## Ce qui a été fait

- **Design du 6e perso** : un petit caméléon corail au ventre crème, avec un béret bleu marine et un sac à dos d'où dépassent un pinceau, une clé et un crayon.
  - Sa queue en spirale a des rayures lumineuses dans la teinte choisie.
  - Ses gros yeux ont des pupilles qui suivent la souris.
  - Un caméléon s'adapte à tout : c'est le « touche-à-tout ».
- **8 poses** : `face`, `profil`, `dos`, `marche1`, `marche2`, `assise`, `tombe`, `tenue`. Faites avec le modèle rapide : la référence est une planche de 3 vues, les autres sont des retouches.
  - Gemini a dessiné toute une séquence de chute au lieu d'une image : une seule a été gardée (recadrée), puis agrandie à 42 pixels.
  - Il a refusé « tenu par la peau du cou » : reformulé en « soulevé doucement ».
- `generer-images` : pour la planche `reference` d'un nouveau perso, les images jointes ne donnent que le style (`reglesNouveauPersonnage`).
- `nettoyer-images` accepte `marche1` et `marche2` en images séparées.

## Fichiers touchés

- `Ressources/Brut/ToucheATout/`, `Ressources/Images/ToucheATout-*`, `ToucheATout.json`.
- `Outils/GenerationImages/` (+1 test), `Outils/NettoyageImages/Commande/main.swift`.

## Limites connues

- Il lui manque `dort` (il dort debout, les yeux fermés), une animation d'attente, et les poses en plus des autres (marche en 4 temps, réactions, frappe) : il faudrait environ 20 images de plus.
- La pose assise est plutôt accroupie, et ses yeux y sont cyan.
- Le crédit Gemini est probablement épuisé (environ 5 $ utilisés au total).
