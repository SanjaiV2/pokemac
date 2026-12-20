# V3-1 — Le serveur des visites

Branche `b3/serveur-visites` · 21/12/2026 · Personne B (Sanjai + Claude)

## Ce qui est fait
- Nouvelle migration `Serveur/supabase/migrations/20261221000000_v3_visites.sql` : la table `prive.visites` et cinq fonctions pour l'app :
  `demander_visite`, `repondre_visite`, `terminer_visite`, `etat_visite`, `ma_visite`.
- Une demande est faite à un ami en ligne (jamais absent, jamais « ne pas déranger », jamais en fantôme pour le visiteur) ; une seule visite à la fois pour chacun ; au plus 10 demandes par heure.
- Pendant la visite, chacun écrit l'état de SA créature (position de 0 à 1, sens, mot d'animation) et lit celui de l'ami. Le serveur ne garde que le dernier état, rien d'autre ne passe (pas de texte libre, pas de nom d'app).
- Fin automatique : refus, 60 s sans réponse, un des deux hors ligne (45 s sans signal), 30 minutes sans activité, ou bouton « Rentrer ».
- Une visite finie est effacée au bout d'une heure.
- Essais ajoutés dans `Serveur/local/essais.py` (99 vérifications au total, toutes vertes). `Serveur/local/demarrer.sh` accepte maintenant n'importe quelle version de Postgres 14 à 18.

## Pas fait / à savoir
- La migration n'est PAS appliquée au vrai serveur Supabase (projet de Hariz) : à faire avec `Serveur/mettre-en-ligne.sh` quand Sanjai le décide. Elle n'a tourné qu'en local.
- Appels rapides (2–3 par seconde, pendant une visite seulement). Si ça saccade, on passera à Realtime Broadcast (voir `Docs/PLAN_V3.md`).

## À relire par A
Rien : aucun fichier de `Creature/` ni de `Ressources/` touché.
