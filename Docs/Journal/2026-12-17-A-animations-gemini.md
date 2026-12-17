# Animations générées avec Gemini pour les 5 persos (2026-12-17, personne A, branche `a/animations-gemini`)

## Ce qui a été fait

- **9 nouvelles images par perso**, faites en retouchant une pose existante avec `generer-images` (modèle rapide : aussi fidèle que le pro pour une retouche, deux fois moins cher) :
  - marche en 4 temps (`marche3`, `marche4` : jambe qui passe sous le corps) ;
  - escalade animée (`dos2`), chute qui gigote (`tombe2`), elle se débat quand on la tient (`tenue2`) ;
  - réactions : contente quand on la caresse (`content`), sonnée après une grosse chute ou trop de lancers (`etourdie`), réception accroupie après une chute (`atterrit`, que seul le Bavard avait) ;
  - assise, elle tourne la tête de temps en temps (`assise2`).
- `Pose.choisir` compte les images d'animation (8 par seconde) : marche1 → marche3 → marche2 → marche4, et les alternances tombe/tombe2, dos/dos2, tenue/tenue2, assise/assise2.
- Sans image intermédiaire, la pose de base reste (`repli`), et « Réduire les animations » montre une seule image par pose (`Pose.base`).
- `nettoyer-images` connaît les nouvelles planches. Le décalage de chaque image est réglé dans `ajustements.json` (`decaler`) pour que le corps ne saute pas d'une image à l'autre.
- Les verres du Codeur et les yeux du Rêveur sont envoyés en magenta à Gemini pour que les pupilles restent placées. Sur les réactions où les yeux sont fermés ou en spirale, il n'y a pas de pupilles.

## Fichiers touchés

- `Creature/Corps/Pose.swift`, `Apparence.swift`, `Creature/Scene/ControleurCreature.swift`, `+Vie.swift`, `+Gestes.swift`, `+Attente.swift`.
- `Commun/Reglages.swift` (partagé) : `changementsDePasParSeconde` devient `imagesDeMarcheParSeconde` (8) ; nouveaux réglages `imagesParPoseAgitee`, `imagesParPoseTenue`, `imagesCycleAssise`, `imagesRegardAssise`, `dureePoseContente`, `hauteurReception`.
- `Outils/NettoyageImages/Commande/main.swift`, `Ressources/Brut/*` (planches brutes et ajustements), `Ressources/Images/*` (44 images et leurs lueurs, yeux dans les `.json`).
- `Tests/PoseTests.swift` (+4 tests).

## Coût

Environ 50 images générées avec le modèle rapide (environ 0,07 $ l'image), dont quelques ratés refaits (le Codeur surtout).

## Limites connues

- Le Rêveur et le Bavard « sonnés » restent debout (Gemini ne les a pas assis) ; ça reste lisible.
- Pas vérifié à la souris dans l'app (caresse, chute, prise) : seulement les tests et un aperçu animé.
