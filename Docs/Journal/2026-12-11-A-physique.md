# A3 — Physique (2026-12-11, personne A, branche `a/physique`)

## Ce qui a été fait
La créature vit maintenant sur les fenêtres : elle arrive par le haut de l'écran, se pose sur la première fenêtre ou sur le Dock, et se promène à 40 points par seconde avec des pauses et des demi-tours. Au bout d'une plateforme, elle saute vers une autre à portée (ou grimpe, 1 fois sur 20), sinon elle fait demi-tour. Si on ferme, minimise ou recouvre sa fenêtre, elle tombe avec un petit cri ; une chute de plus de 400 points l'étourdit 2 secondes avec des étoiles. Si on déplace sa fenêtre, elle est embarquée (bras écartés) ; une secousse forte la fait lâcher prise.

## Fichiers touchés
- `Creature/Corps/MoteurPhysique.swift` : marcher, sauter, tomber, être embarquée, grimper, rebondir (Swift pur).
- `Creature/Corps/Comportement.swift` : décide quand marcher, s'arrêter, sauter, grimper, se téléporter (Swift pur).
- `Creature/Corps/Hasard.swift` : hasard qu'on peut rejouer dans les tests.
- `Creature/Corps/Apparence.swift` : carré provisoire, écrasement, étoiles, bras, nuage de fumée.
- `Creature/Corps/Sons.swift` : sons système préchargés.
- `Creature/Scene/ControleurCreature.swift` : fait avancer physique et comportement à chaque image.
- `Creature/Tests/PhysiqueTests.swift` : 11 tests de physique.
- `Commun/Reglages.swift`, `project.yml` *(communs)* : réglages de physique, fichiers testés.

## Comment ça marche
1. À chaque image, `MoteurPhysique.avancer` déplace la créature : au sol, elle suit sa plateforme (et la fenêtre si celle-ci bouge) ; en l'air, la gravité s'applique et elle se pose seulement en descendant à travers un bord.
2. `Comportement.decider` lit ce qui s'est passé (bout de plateforme, atterrissage, chute…) et donne les ordres : demi-tour, pause, saut en arc de parabole, escalade.
3. Si elle est hors écran ou en l'air depuis 5 s, elle disparaît dans un nuage de fumée et réapparaît sur le Dock de l'écran principal.
4. Quand une fenêtre l'embarque, les fenêtres sont relues à chaque image pour qu'elle suive sans à-coups.
5. Entre deux écrans, elle passe par le côté commun (sol à la même hauteur) ; elle n'est dessinée que sur un écran à la fois.

## Pour changer
Tout est dans `Commun/Reglages.swift` : `vitesseMarche`, `gravite`, `porteeSaut`, `chanceGrimper`, `hauteurEtourdie`, `dureeEtourdie`, `vitesseSecousse`, `dureeAgrippee`, `rebond`, `delaiTeleportation`, et la flânerie (`chanceDemiTourParSeconde`, `chancePauseParSeconde`, `pauseMin`/`pauseMax`, `sautAuHasardMin`/`Max`).

## Limites connues
- L'escalade démarre directement contre le mur (pas de marche jusqu'au mur).
- Le saut est calculé image par image : elle atterrit à quelques points près de la cible.
- Toujours un carré : les vraies poses arrivent en A7.
- CPU : la première mesure (~1 %) était fausse (mauvaise lecture de `ps`). Mesuré correctement : ~7 % avec SpriteKit ; corrigé en A4 (Core Animation, 1,45 %).
