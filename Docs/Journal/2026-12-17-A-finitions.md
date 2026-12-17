# Finitions : objets contourés, notes de musique, phénix tenu, mesures (2026-12-17, personne A, branche `a/finitions`)

## Ce qui a été fait

- **Objets d'activité** : un contour clair d'un pixel autour de chacun, comme un autocollant. Les notes et le casque se voient maintenant sur un fond d'écran sombre.
- **Musique** : quand elle danse, des notes (♪ ♫ ♬) de sa teinte s'envolent.
- **Bavard tenu dans la main** : des braises de sa teinte montent et une plume se détache de temps en temps. Ça remplace l'ancienne aura.
- `Apparence.symboleCode` devient `symboleMontant` (code, notes, braises) et `ControleurCreature.semerSymboles` le sème.
- **Mesures** (version Release, 2 × 20 s, au repos et en promenade) :
  - processeur moyen entre 1,5 % et 2,3 %, pics à 7,7 % ;
  - mémoire 24 Mo (empreinte physique).
  La version Debug (lancée depuis Xcode) monte à environ 30 % : elle n'est pas optimisée, ce n'est pas représentatif.
- Vérifié sur un banc d'essai : les 8 objets avec chaque perso, les notes, le phénix tenu.

## Fichiers touchés

- `Creature/Corps/Planche.swift` (`avecContour`), `Apparence.swift`, `Creature/Scene/ControleurCreature.swift`, `+Attente.swift`, `+Vie.swift`, `+ChuteEvitee.swift`.
- `Commun/Reglages.swift` (partagé) : `intervalleNotes`, `intervalleBraises`, `intervallePlumesTenu`, `couleurContourObjet`.

## Limites connues

- Le processeur dépasse parfois 2 % : les pics viennent des moments où elle bouge à 60 images par seconde.
