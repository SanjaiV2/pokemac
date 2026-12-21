# V3-5 et V3-6 — Les interactions pendant une visite

Branche `b3/interactions` · 21/12/2026 · Personne B (Sanjai + Claude)

## Ce qui est fait
Un clic sur l'une des deux créatures de la bande ouvre un menu : **Coucou (2 s), Câlin (3 s), S'asseoir ensemble, Danser (10 s), Sieste, Jouer à la balle, High five, Faire un cadeau (3 s), Selfie**, puis « Rentrer à la maison ».
- Ça voyage comme le reste : le nom de l'activité est le « mot d'animation » de l'état (déjà accepté par le serveur, lettres et chiffres). Aucun changement de serveur ni de contrat.
- Les deux créatures le jouent : celle qui lance, puis l'autre Mac rejoue la même chose (sauf le cadeau : l'une donne, l'autre est contente). Câlin, high five, cadeau, selfie et balle : l'invitée va se placer à côté de la créature de la maison.
- Aucun nouveau dessin : on rejoue les poses existantes de chaque espèce (assise, danse, dort, joue, victoire, content…) avec un petit symbole, et un flash pour le selfie. Une pose absente chez une espèce est remplacée par une proche (`Pose.repli`).
- **Pas fait : Imitation (20 s)**, qui demande des poses miroir qu'on n'a pas ; laissée de côté comme prévu dans le plan.
- Le panneau de debug gagne un bouton par activité.

## Fichiers
- Nouveau : `Creature/Visites/Logique/ActiviteCommune.swift` (le catalogue, testé). (Le nom `Interaction` était déjà pris par le cerveau.)
- Modifiés : `MarcheInvitee.swift`, `ScenePartagee.swift`, `VisiteEnDirect.swift`, `PanneauDebug.swift`.
- Tests : `ActiviteCommuneTests`, `MarcheInviteeTests`, et le test à deux comptes envoie chacune des 9 activités d'un Mac à l'autre.

## À relire par A
Tous les fichiers de `Creature/` ci-dessus. Le menu est un menu classique (pas un menu rond) ; si A veut le dessiner, tout passe par `VisiteEnDirect.menu()`.
