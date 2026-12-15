# Nouveau design de l'accueil et des bulles (2026-12-15, personne A, branche `a/design-interface`)

## Ce qui a été fait

- **Écran d'accueil en un seul écran** (avant : deux écrans de cartes grises) :
  - une scène de nuit (fond indigo) où la créature choisie est en grand, éclairée par un rond de lumière de la couleur choisie ;
  - l'étagère en bas avec toutes les espèces en petit (clic = elle monte sur scène) ;
  - à droite, le nom (un nom est déjà proposé, le dé en propose d'autres), la couleur, et le bouton « Adopter <nom> » de la couleur choisie.
  - Deux clics suffisent pour commencer. Une seule police (SF Rounded), la couleur de la créature comme seul accent.
- **Bulles** au-dessus de la créature : même style (indigo, texte clair arrondi, petite pointe vers elle) au lieu du rectangle blanc. La bulle « CONTINUE? » du Gamer suit le même style.

## Fichiers touchés

- `Creature/Accueil/FenetreAccueil.swift` : `VueAccueil` réécrite, `PetiteCreature` accepte une échelle (2,5 sur scène : pixels nets sur Retina) et peut rester immobile ; l'emoji des cartes est retiré (les dessins suffisent).
- `Creature/Corps/Dessin.swift` (`bulle`), `Apparence.swift` (place de la bulle), `ControleurCreature+ChuteEvitee.swift` (bulle CONTINUE?).

## Limites connues

- La fiche, les réglages et les menus appartiennent à B (`Systeme/Interface/`) : pas touchés. Pour un style commun, B peut reprendre les couleurs de `Nuit` (dans `FenetreAccueil.swift`).
- Vérifié par captures d'un banc d'essai ; pas cliqué dans l'app (pas de clics simulés).
