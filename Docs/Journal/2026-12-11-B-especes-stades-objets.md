# B5 — Espèces, stades, objets (2026-12-11, personne B, branche `b/b5-especes-stades-objets`)

## Ce qui a été fait
- **Espèces** : les curseurs de départ des 6 espèces sont maintenant une table de réglages, choisie d'après le caractère décrit dans le cahier des charges :

  | Espèce | Énergie | Câlin | Sociabilité |
  |---|---|---|---|
  | Codeur | 40 | 50 | 35 |
  | Rêveur | 30 | 70 | 45 |
  | Gamer | 80 | 40 | 60 |
  | Lecteur | 35 | 60 | 30 |
  | Bavard | 65 | 55 | 85 |
  | Touche-à-tout | 55 | 55 | 55 |

- **Stades** : Bébé à la naissance, puis Jeune dès 7 jours actifs. Le stade du profil se met à jour tout seul, ajoute un souvenir (« Bit est maintenant Jeune ! ») et ne régresse jamais.
- **5 objets**, gagnés en vivant :
  - **bonnet de nuit** : Mac utilisé après minuit, 3 nuits différentes ;
  - **lunettes de soleil** : Mac utilisé avant 7 h, 3 matins différents ;
  - **écharpe** : 7 jours actifs d'affilée ;
  - **badge d'ami et ballon** : ils demandent des amis (V2), donc ne se débloquent pas en V1.

  Chaque objet gagné ajoute un souvenir et est enfilé tout de suite si sa place est libre.
- **Ce qu'elle porte** : 1 objet de tête (bonnet) et 1 accessoire (lunettes, écharpe…), 2 accessoires dès le stade Adulte. `porter(_:)` et `retirer(_:)` sont prêts pour la fiche (B6).
- **`enregistrer` est appelé à chaque changement** de jour actif, de stade, d'objet ou de souvenir : c'est le branchement qui manquait dans la PR #9.

## Fichiers touchés
- `Commun/Reglages.swift` *(commun)* : nouvelle section `ReglagesEvolution`. Elle contient les curseurs de départ, les seuils des stades, les conditions des objets, les plages d'heures et les places des objets. `Reglages` n'est pas modifié.
- `Systeme/Memoire/Progression.swift` *(nouveau)* : la logique pure des stades, des objets mérités et des tenues.
- `Systeme/Memoire/Memoire.swift` :
  - `progresser()` après chaque comptage ;
  - les jours actifs passent par `enregistrer` ;
  - nouvelles fonctions `porter`, `retirer` ;
  - temps d'usage de nuit et du petit matin.
- `Systeme/Memoire/ModelesStockes.swift` : `secondesNuit`, `secondesMatinTot` (optionnels, donc sans risque pour les bases existantes).
- `Systeme/Memoire/CompteurActivite.swift` : l'incrément garde son heure de début.
- `Systeme/Memoire/Personnalite+Evolution.swift` : les curseurs de départ sont lus dans `ReglagesEvolution`.
- `Tests/Systeme/ProgressionTests.swift` *(nouveau)* : 11 tests.
- **Aucun fichier de A.**

## Comment ça marche
1. Chaque minute, la mémoire ajoute le temps d'usage réel (hors inactivité) à la journée, et aussi à la « nuit » (0 h à 5 h) ou au « petit matin » (5 h à 7 h) selon l'heure.
2. Ensuite, `progresser()` relit le profil et les journées depuis la naissance. Elle calcule le stade et les objets mérités. Si quelque chose a changé, elle ajoute les souvenirs, enfile l'objet si la place est libre et appelle `enregistrer`.
3. Une nuit ou un matin compte s'il y a eu au moins 5 min d'usage réel dans la plage. Un Mac resté allumé sans personne ne compte pas.
4. Les journées d'avant la naissance ne comptent pas : les objets se gagnent en vivant avec elle.

Vérifié :
- `swift test` : 89/89 (48 de A, 41 de B) ;
- build Xcode sans avertissement ;
- la vraie base locale (ancien schéma) s'ouvre avec la nouvelle app : colonnes ajoutées, profil intact. La base a été remise en état ensuite.

## Pour changer
- Tous les chiffres : `Commun/Reglages.swift`, section `ReglagesEvolution`.
- Conditions des objets (quel objet pour quelle condition) : `Progression.objetsMerites`.
- Textes des souvenirs : `Progression.nom(_:)` et `Memoire.progresser()`.

## Limites connues
- **Pour A** : le stade et les objets sont dans `memoire.profil`, mais la créature ne les reçoit qu'au lancement (`creature.appliquer(profil)`). Pour la cérémonie de passage de stade et l'affichage d'un objet gagné pendant que l'app tourne, il faudra un signal : un rappel `Memoire.surChangement`, ou un événement du Contrat. **À décider avec A.**
- Les textes descriptifs des espèces (look, caractère, animation signature) restent chez A (`Espece.nom`, `description`, `symbole`) ; je ne les ai pas dupliqués.
- Les journées sont effacées après 90 jours : les nuits, matins et séries comptent donc sur les 90 derniers jours. Un objet gagné, lui, reste gagné.
- « Après minuit » et « avant 7 h » sont des plages que j'ai choisies (0 h à 5 h, 5 h à 7 h), réglables dans `ReglagesEvolution`.
