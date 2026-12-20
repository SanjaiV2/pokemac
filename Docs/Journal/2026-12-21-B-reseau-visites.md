# V3-2 — Le réseau des visites

Branche `b3/reseau-visites` · 21/12/2026 · Personne B (Sanjai + Claude)

## Ce qui est fait
- `Reseau/ServiceVisite.swift` : demander une visite, répondre, rentrer ; pendant la visite seulement, un appel toutes les 0,4 s (`etat_visite`) donne la position de ta créature et lit celle de l'ami. Hors visite, rien de plus que le signal de vie habituel. Au lancement, une visite oubliée est terminée.
- `Reseau/Logique/SuiviVisite.swift` (Swift pur, testé) : transforme les réponses du serveur en événements, une fois chacun (départ, position de l'ami, fin).
- `Commun/ContratV2.swift` (fichier commun, ajout seulement) : `Visite`, `EtatVisite`, `FinVisite`, `RoleVisite` ; événements `demandeVisite`, `visiteCommence`, `etatVisite`, `visiteFinie` ; demandes `allerVoir`, `repondreVisite`, `rentrer`, `monEtat`.
- `Commun/ReglagesV2.swift` : `intervalleVisite` (0,4 s) et `echecsVisiteMax` (12 : environ 5 s sans réseau et la visite est finie).
- Nouvelles phrases d'erreur (`pas_dispo`, `deja_en_visite`, `ami_occupe`, `visite_inconnue`).
- Tests : 7 tests de logique (`LogiqueVisitesTests`) et un test de bout en bout à deux comptes (`uneVisiteDeBoutEnBout`) : demande, acceptation, positions échangées, « Rentrer », refus. Lancé contre le serveur local : vert. Au total 248 tests verts.

## À relire par A
- `Creature/Visites/Facteur.swift` : seulement quatre `case` ajoutés au `switch` des événements (ils ne font rien : la suite est dans V3-3).
