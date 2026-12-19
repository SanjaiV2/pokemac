# V2 : le serveur et le réseau (2026-12-19, personne A, branche `v2`)

## Ce qui a été fait

- Un serveur Supabase gratuit : comptes anonymes, amis, mots, toc-toc, réactions, voyages. Pas de « Se connecter avec Apple », donc pas de compte développeur payant.
- Le compte est créé seulement quand on ajoute son premier ami. Avant ça, l'app ne parle pas à notre serveur.
- Un code de secours à usage unique permet de retrouver sa créature sur un autre Mac.
- La météo (Open-Meteo, gratuit et sans clé), les voyages, le récap du dimanche, les rappels de santé, le rythme de frappe et le dossier Téléchargements. Les rappels, la météo, le clavier et les téléchargements sont éteints par défaut.

## Fichiers touchés

- `Serveur/` : la migration SQL, `mettre-en-ligne.sh`, et `local/` (un faux Supabase jetable pour les essais).
- `Reseau/` : `ServiceSocial` (le chef), `ClientSupabase`, `ServiceMeteo`, `Conservation`, et `Logique/` (Swift pur, testé).
- `Commun/ContratV2.swift`, `Commun/ReglagesV2.swift`, `Systeme/Capteurs/`, `Systeme/Memoire/`, `Package.swift`, projet Xcode (accès réseau, Téléchargements en lecture, liens `pokemac://`).

## Comment ça marche

- L'app appelle `battement` toutes les 15 s (5 s quand un ami est là) : elle dit « je suis là » et reçoit tout ce qui est arrivé. Pas de connexion ouverte en permanence.
- Les tables sont dans un schéma que l'API n'expose pas. L'app passe seulement par des fonctions, qui vérifient à chaque fois qui parle.
- Sans `Reseau/Serveur.json` rempli, l'app marche en solo, comme en V1.

## Pour changer

- Les durées et les limites : `Commun/ReglagesV2.swift`. Les limites de longueur sont aussi dans la migration : changer les deux.
- Essayer sans internet : `Serveur/local/demarrer.sh`, puis lancer l'app avec `POKEMAC_SERVEUR=http://127.0.0.1:54321`.
- Mettre en ligne : `Serveur/mettre-en-ligne.sh`.

## Limites connues

- Rien n'est encore en ligne : tout a été essayé sur le serveur local, jamais sur le vrai Supabase. `mettre-en-ligne.sh` a seulement été essayé avec une fausse commande `supabase`.
- L'administrateur du serveur pourrait techniquement lire les mots (pas de chiffrement de bout en bout).
- Supabase met un projet gratuit en pause après une semaine sans activité.
