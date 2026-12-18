# Les activités dessinées pour tous les persos (2026-12-18, personne A, branche `a/activites-fin`)

## Ce qui a été fait

- Les 6 persos ont maintenant leurs propres poses pour danser, peindre, lire un livre et jouer à la manette (`danse`, `peint`, `livre`, `jeu`, 1 et 2).
  - Le Lecteur lit toujours avec ses poses `lit1/2`, et la Gamer joue avec `joue1/2`.
  - Avec ça, plus aucune activité n'affiche d'objet posé à côté, sauf la lettre, le crayon, le popcorn et le casque.
- Les images ratées de Gemini ont été rattrapées sans en régénérer :
  - le Lecteur et la Gamer : `danse2` est `danse1` retournée en miroir, avec les yeux retournés aussi ;
  - la Gamer `livre2` et le Bavard `peint2` : Gemini avait dessiné plusieurs vues, une seule a été gardée, puis mise à la même hauteur que la 1re image.

## Fichiers touchés

- `Ressources/Brut/{Reveur,Lecteur,Gamer,Bavard,ToucheATout}/`, `Ressources/Images/…` (images et `.json` des yeux).
- Aucun code : les poses sont prises dès que les deux images existent (voir `2026-12-18-A-encore-plus.md`).

## Limites connues

- Quelques images sont moins réussies : le jeu du Bavard est un peu tordu, la danse du Bavard bouge peu.
