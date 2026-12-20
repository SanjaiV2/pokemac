# V2 : plus solide, plus simple, plus claire (2026-12-19, personne A, branche `v2`)

## Ce qui a été corrigé

- **Compte perdu sur un Wi-Fi d'école ou d'hôtel** : une réponse bizarre du réseau suffisait à fermer le compte. Il ne se ferme plus que si le serveur dit clairement qu'il n'existe plus.
- **Onglet Amis bloqué** sur une roue qui tourne quand la création du compte était coupée.
- **Récap du dimanche perdu** si le Mac était éteint ce soir-là : elle l'apporte le lendemain.
- **Erreurs muettes** (accepter une demande, bloquer…) : elle les dit dans une bulle.
- **Toc-toc proposé** à un ami en « Ne pas déranger », alors que le serveur le refuse.
- Au lancement, elle n'annonce plus ton statut alors qu'il n'a pas changé.
- **Serveur** : les mauvais codes d'ami comptent dans la limite de 20 par heure, et 50 mots au plus arrivent à la fois.

## Ce qui a été amélioré

- **Sans Internet** : les amis restent affichés, et on peut écrire. Le mot part tout seul au retour du réseau, même après un redémarrage.
- **Plusieurs mots du même ami** : une seule visite (« 3 mots de Sanjai »), puis un bouton « Encore 2 mots » sous la carte (touche →).
- **Répondre** : le mot reçu reste visible au-dessus de la feuille.
- **Toc toc** : on la voit partir, puis revenir (« J'ai fait coucou à Sanjai 👋 »).
- **Menu** : « Lire tes 3 mots » et « Voir ta demande d'ami », seulement quand il y en a. Le portrait porte ses objets.
- **Amis** : « Ruby, en ligne il y a 2 heures », pastille des demandes sur l'onglet, invitation entière à coller dans le champ, messages de réussite et d'erreur toujours visibles.
- **Notification du Mac** : cliquer dessus ouvre le mot.
- **Boutons** : réaction au survol, état désactivé lisible. Le réglage macOS « Réduire les animations » est respecté par les cartes, les bulles et les fenêtres.
- Une confirmation avant de jeter un mot gardé ; un bouton pour copier le code de secours.

## Fichiers touchés

- `Reseau/` : `ServiceSocial`, `ClientSupabase`, `Conservation` (`a-envoyer.json`, `carnet.json`), `Logique/Invitation.swift` (nouveau), `Recap`, `TriDesArrivees`, `EchangesServeur`
- `Serveur/supabase/migrations/20261220000000_v2_limites.sql` (nouveau, déjà en ligne), `Serveur/local/essais.py`
- `Creature/Visites/` : `Facteur`, `FenetreCarte`, `FenetreEcriture`, `BandeVisite`, `BullePhrase`, `CourrierDock`, et `Logique/`
- `Systeme/Interface/` : `VueAmis`, `VueFiche`, `VueReglages`, `Menus`, `NotificationsMac`, `StyleNuit`
- `Commun/ContratV2.swift` (`lireCourrier`, `tocTocParti`, `souci`, `attendLeReseau`), `Reglages.swift`, `ReglagesV2.swift`, `App/PokeMacApp.swift`
- `Tests/Reseau/PanneTests.swift` (nouveau) : un faux serveur qui tombe en panne de toutes les façons

## Vérifié

- 240 tests, 67 essais du serveur local, 66 essais du serveur en ligne, builds Debug et Release.
- Vitesse, les deux versions mesurées en même temps : éveillée 1,3 % (1,2 % avant), fiche refermée 1,5 % (1,9 % avant), endormie 0,5 %. Mémoire : 29 Mo.

## Pour changer

- `dureeAvis`, `dureeErreur` dans `Reglages.swift` ; `dureeCoucouChezLui` dans `ReglagesV2.swift`.
- Essayer deux comptes contre le vrai serveur : `POKEMAC_SERVEUR=<adresse> POKEMAC_CLE=<clé publique> swift test --filter DeuxComptes`. Le test supprime ses comptes à la fin.

## Limites connues

- Toujours pas essayé entre deux vrais Mac, ni à la souris dans l'app complète.
- Un mot écrit sans réseau à un ami qui t'a retiré entre-temps : elle le dit au retour du réseau, le mot n'est pas gardé.
