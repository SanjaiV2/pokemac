# Le Touche-à-tout au complet et les activités à la façon de chacun (2026-12-18, personne A, branche `a/encore-plus`)

## Ce qui a été fait

- **Le Touche-à-tout est au niveau des autres** : 15 poses en plus.
  - `dort`, `assise` (refaite, vraiment assise), `assise2`.
  - La marche en 4 temps : `marche3`, `marche4`.
  - `tombe2`, `tenue2`, `atterrit`, `content`, `etourdie`.
  - Il tape au clavier : `frappe1` / `frappe2`.
  - **Son animation d'attente** : il bricole avec sa clé (`bricole1` / `bricole2`), et de petites étincelles ✦ montent dans sa teinte.
- **Les activités à la façon de chacun** : de nouvelles poses remplacent l'objet posé à côté du perso.
  - Poses `danse1/2` (danser), `peint1/2` (peindre), `livre1/2` (lire un livre, sauf pour le Lecteur qui garde `lit1/2`), `jeu1/2` (jouer à la manette, sauf pour la Gamer qui garde `joue1/2`).
  - Sans ces dessins, l'objet d'avant revient.
  - Elles ne changent pas l'animation d'attente des persos : elle reste propre à chacun.
- **Déjà dessinés** :
  - le Codeur fait tout (danse, peinture, livre, jeu) ;
  - le Rêveur danse, peint et lit.
- Les verres du Codeur sortaient violets : ils ont été remis en magenta pur avant le nettoyage.

## Fichiers touchés

- `Creature/Corps/Pose.swift`, `ActiviteDessinee.swift`, `AnimationAttente.swift`, `Creature/Scene/ControleurCreature+Attente.swift`.
- `Commun/Reglages.swift` (commun) : `intervalleEtincelles = 0.25`.
- `Outils/NettoyageImages/Commande/main.swift` : les nouvelles planches.
- `Ressources/Brut/…`, `Ressources/Images/…`.
- Tests : `ActiviteDessineeTests` (+1), `AnimationAttenteTests` (+1).

## Pour changer

- Ajouter une activité dessinée à un perso : générer `danse1` puis `danse2` (retouche de `danse1`), etc. Le code la prend dès que les deux images existent.

## Limites connues

- **Le plafond de dépenses mensuel du projet Gemini est atteint** : la génération s'est arrêtée au milieu.
- Il manque encore :
  - le Lecteur : danse (il n'a que `danse1`), peinture et jeu ;
  - la Gamer : danse, peinture et livre ;
  - le Bavard et le Touche-à-tout : les 4 activités ;
  - le Rêveur : le jeu.
  - Il faut environ 28 images.
- `dos2` du Touche-à-tout est refusé par Gemini : il garde `dos` quand il grimpe.
