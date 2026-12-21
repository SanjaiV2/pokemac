# Plan de la V3 : ensemble, en direct

**Qui fait quoi : Sanjai et son Claude font tout.** Hariz (A) ne participe pas à la V3. Les dossiers de A (`Creature/`, `Ressources/`) ne sont donc plus « à lui seul » pour cette version : on peut y écrire, mais chaque fiche de journal garde une section « À relire par A », pour qu'il sache ce qui a bougé s'il revient.

Le but : **deux créatures sur le même écran, en même temps.** Tu cliques « Aller voir » sur un ami en ligne, ta créature part chez lui, il accepte, et vous la voyez tous les deux. La V2 portait des mots ; la V3 fait des visites.

Ce plan vaut accord quand Sanjai l'a lu et validé. Avant ça, on ne code pas la V3.

## 0. Avant de commencer : finir la V2

La V3 s'appuie sur le serveur et le réseau de la V2. Il faut d'abord que la V2 soit dans `main`.

- [x] Le build Release plantait dans le compilateur (Swift 6.3.3) : corrigé (PR #42).
- [x] Essai à deux, sur deux vrais Mac : fait par Sanjai et Hariz, tout marche.
- [x] PR `v2` → `main` : fusionnée (PR #40).
- [x] Le raccourci ⌥⌘M : **pas un problème**. La règle « pas de raccourcis clavier globaux » de `CLAUDE.md` est dans la section « Tests à la souris » : elle dit de ne pas *utiliser* de raccourcis globaux pendant nos essais. Le cahier des charges prévoit ⌥⌘M pour « Écrire un mot », et on peut le changer ou le retirer dans les réglages.
- [x] Le rythme de frappe : **pas un problème non plus**. Il demande « Surveillance de l'entrée », que le cahier des charges liste comme permission bonus (éteinte par défaut, jamais écran ni accessibilité). Il ne garde aucune touche.
- [x] `Nettoyage.swift` : la variable locale `reseau` cachait la fonction du même nom (corrigé). `swift test` passe dans le dépôt : 241 tests.
- [ ] La version `0.2.0` du `.dmg` (si on veut la publier).

## 1. Ce qu'on a déjà, et ce qui manque

**Déjà là (V2)**
- Un compte anonyme, des amis, la présence (en ligne, absent, hors ligne).
- Un serveur Supabase gratuit, appelé toutes les 5 à 30 secondes (`battement`).
- Une créature invitée qui entre par le bord de l'écran, au ras du Dock (`BandeVisite`), pour tendre un mot.
- Un faux réseau dans le panneau de test, pour jouer les scènes sans ami.

**Manque pour la V3**
- Un échange **rapide** entre deux Macs (plusieurs fois par seconde).
- Une créature invitée qui **vit** sur ton écran : elle marche sur tes fenêtres, pas seulement au ras du Dock.
- Des demandes de visite, des interactions, un état « en visite ».

## 2. À décider avant de commencer

Chaque ligne a un choix par défaut. Sans remarque de Sanjai, on prend le défaut.

| Sujet | Problème | Choix par défaut |
|---|---|---|
| Temps réel | Le serveur n'a pas de connexion ouverte. Le Realtime de Supabase est dans l'offre gratuite (200 connexions, 100 messages par seconde) | **Étape 1 : appels rapides** (2 à 3 par seconde, seulement pendant une visite), simples et déjà testables. **Étape 2, si ça saccade :** passer au Realtime (Broadcast) |
| Position | Deux écrans n'ont pas la même taille | On envoie la position en **pourcentage d'écran**. Chaque Mac recalcule la plateforme la plus proche sur ses propres fenêtres |
| Dessins | Hariz ne dessine plus : pas de nouvelles images | Les interactions sont faites avec les poses **déjà dessinées**, plus du mouvement et des petits objets dessinés en code (comme les cartes et les objets de la V2) |
| Nombre de créatures | Le cahier prévoit 4 par visite | **2** (vous êtes deux). On garde la porte ouverte, sans le construire |
| Qui peut entrer chez moi | Une visite surprise peut gêner | **Toujours une demande**, jamais d'entrée seule. Pas de visite si tu es en réunion, en plein écran ou absent |
| Visites spontanées | Une créature qui part seule chez l'ami | **Option éteinte par défaut**, en fin de V3 |
| Images jointes aux mots | Il faut un filtre côté serveur | **Pas en V3** : entre deux amis, c'est inutile |
| Messages « à tous » | Vous êtes deux | **Retiré** |
| Maison commune, étude Windows, iPhone | Trop gros pour deux | **Après la V3** |

## 3. Règles de travail

1. Une branche par tâche, une PR par tâche, `b3/<nom>`. Partir de `main` à jour (la V2 doit y être).
2. Commits en Conventional Commits, **sans mention de co-auteur**.
3. Avant une fusion : build Debug **et** Release sans avertissement, `swift test` vert.
4. Une fiche de journal par tâche, `Docs/Journal/AAAA-MM-JJ-B-nom.md`, avec « À relire par A » quand on touche `Creature/`.
5. Le dépôt est public : seule la clé publique de Supabase peut y être. Jamais la clé `service_role` ni un mot de passe.
6. **Vie privée : seule la position (en pourcentage), l'animation et l'état « en visite » quittent le Mac pendant une visite.** Les apps utilisées, l'heure de coucher, le temps d'écran, la ville et le rythme de frappe ne partent jamais.
7. On sauvegarde la base locale avant un essai à la souris, et on la remet ensuite.
8. Le serveur gratuit se met en pause après une semaine sans activité : on le relance à la main depuis le tableau de bord du compte qui le possède (celui de Hariz).

## 4. Les tâches

### Vague 1 : la visite en direct (le cœur de la V3)

| Tâche | Contenu |
|---|---|
| **V3-1 `b3/serveur-visites`** | Nouvelle migration : table des visites (qui visite qui, état, début, fin), fonctions `demander_visite`, `repondre_visite`, `terminer_visite`, `envoyer_etat` / `lire_etat` (le dernier état de chacun, sans historique). Règles d'accès : seuls les deux amis voient la visite. Fin automatique après 30 minutes sans échange ou si l'un passe hors ligne |
| **V3-2 `b3/reseau-visites`** | `Reseau/ServiceVisite.swift` : appels rapides pendant une visite seulement, retour au rythme calme après. Nouveaux événements dans `Commun/ContratV2.swift` (`EvenementSocial` : demande de visite, visite acceptée, état de l'ami, fin) et demandes (`DemandeSociale` : aller voir, accepter, refuser, rentrer). Tests avec le faux serveur de `Serveur/local/` |
| **V3-3 `b3/visite-creature`** | La créature qui part (« prend son sac, sort par le bord ») et la créature invitée qui **marche sur tes fenêtres** (au lieu de la bande au ras du Dock). Position envoyée en pourcentage. Bulle « Sanjai veut entrer » avec Accepter / Refuser. Bouton « Rentrer ». Fin si l'un est hors ligne |
| **V3-4 `b3/visite-interface`** | Dans la fenêtre « Amis » : bouton « Aller voir » sur un ami en ligne, état « en visite chez Sanjai ». Une ligne dans le menu quand une visite est en cours. Le faux réseau du panneau de test gagne : « Sanjai veut entrer », « visite en cours », « il rentre » |

**Rendez-vous 1 :** une visite entre les deux Mac, du « Aller voir » au « Rentrer ».

> **État au 21/12/2026 : la vague 1 est écrite et testée en local** (serveur local, deux comptes de bout en bout, 252 tests, builds Debug et Release propres). Reste : appliquer la migration au vrai serveur (`Serveur/mettre-en-ligne.sh`) et l'essai à deux vrais Mac. Écarts avec ce qui est écrit plus haut : l'invitée marche sur la bande au ras du Dock (comme les mots), pas encore sur les fenêtres ; l'état « en visite chez Sanjai » n'est pas affiché dans la fenêtre Amis.

### Vague 2 : les interactions

| Tâche | Contenu |
|---|---|
| **V3-5 `b3/interactions-1`** | Les 4 premières : Coucou (2 s), Câlin (3 s), S'asseoir ensemble, Danse (10 s). Un menu rond au clic sur la créature invitée. Chaque interaction est jouée sur les deux écrans |
| **V3-6 `b3/interactions-2`** | Les 6 autres : Sieste, Balle, Imitation (20 s), High five, Cadeau (3 s), Selfie. Si une demande un dessin qu'on n'a pas, on la laisse de côté plutôt que d'en inventer un |

**Rendez-vous 2 :** vous essayez les 10 interactions à deux.

> **État au 21/12/2026 : la vague 2 est écrite et testée en local** : 9 interactions sur 10 (l'Imitation est laissée de côté : elle demande des poses miroir qu'on n'a pas). Menu classique au clic sur une créature de la bande.

### Vague 3 : ce qui reste après la visite

| Tâche | Contenu |
|---|---|
| **V3-7 `b3/niveau-amitie`** | Un niveau par ami, calculé sur les visites et les mots. Affiché dans la fenêtre « Amis ». Enregistré sur le serveur seulement sous forme de nombre |
| **V3-8 `b3/traces`** | Après une visite, une trace : un souvenir dans la fiche (« Visite de Sanjai, 20 min ») et un petit objet laissé sur l'écran (dessiné en code) |
| **V3-9 `b3/messages-speciaux`** | Mot **programmé** (part à une heure donnée) et **anniversaire** (le jour de naissance de la créature de l'ami). L'« à tous » et l'« éphémère » ne sont pas faits |
| **V3-10 `b3/stade-ancienne`** | Le stade « Ancienne » à 180 jours actifs : cérémonie de passage, aura dessinée en code, annonce aux amis. Solo, ne dépend pas du réseau |

> **État au 21/12/2026 : la vague 3 est écrite et testée en local.** Écarts : le niveau d'amitié n'est pas envoyé au serveur (calculé et gardé sur chaque Mac) ; l'anniversaire de la créature de l'ami n'est pas fait (le serveur ne connaît pas la date).

### Vague 4 : si on a le temps (chacune seule, sans rien casser)

| Tâche | Contenu |
|---|---|
| **V3-11** `b3/co-working` | Un minuteur partagé de travail avec un ami (25 min), les deux créatures à côté |
| **V3-12** `b3/visites-spontanees` | L'option, éteinte par défaut : une visite seule au plus toutes les 2 heures, 3 minutes |
| **V3-13** `b3/evenements` | Événements de saison (Noël, Halloween…), sans serveur, par la date |
| **V3-14** `b3/raccourcis` | Actions pour l'app Raccourcis (« Écrire un mot », « Cacher la créature ») |

## 5. Comment on teste sans se gêner

- **Faux réseau** : le panneau de test joue chaque scène sans ami (comme en V2). Chaque tâche de la vague 1 ajoute ses boutons.
- **Deux comptes, un vrai serveur** : un test automatique (comme `DeuxComptesTests`) qui lance une visite, envoie des états et la termine, puis efface ses comptes.
- **Deux vrais Mac** : aux rendez-vous. Raccrochez tout appel avant : une app qui utilise le micro compte comme une réunion, et la créature se cache.
- **Vitesse** : on garde les chiffres de la V2 (environ 1,5 % de processeur, 30 Mo). Le rythme rapide ne tourne que pendant une visite.

## 6. Ce qui peut mal tourner

- **Ça saccade** : 2 à 3 appels par seconde donnent une créature qui avance par à-coups. On lisse côté Mac (on déplace doucement vers la dernière position reçue). Si ça ne suffit pas, passage au Realtime.
- **Serveur en pause** : une semaine sans ouvrir l'app, et il s'arrête. On le relance.
- **Deux écrans très différents** (par exemple un MacBook et un grand écran) : la créature de l'ami peut tomber sur une plateforme différente. C'est voulu : chacun la voit sur ses propres fenêtres.
- **Une visite qui gêne** : jamais d'entrée sans accord, et rien en réunion, en plein écran ou en absence.
- **Les dessins** : sans A, rien de nouveau à dessiner. Si une interaction ne passe pas avec les poses existantes, on la retire plutôt que de la bâcler.

## 7. Critère de fin

Vous faites tous les deux au moins une visite par semaine, et les 10 interactions marchent à deux sans que la créature gêne. (Le critère du cahier des charges, 30 % des actifs, n'a pas de sens à deux.)
