# Le build Release ne plante plus (2026-12-20, personne B, branche `b2/fix-release`)

## Ce qui a été fait

- Le build Release de `v2` plantait dans le compilateur (Swift 6.3.3, passe « EarlyPerfInliner », sur le destructeur de `VueClicDirect`). `VueClicDirect` a maintenant un destructeur vide marqué `@_optimize(none)` : le plantage disparaît, rien ne change pour l'utilisateur.

## Fichiers touchés

- `Creature/Visites/BullePhrase.swift` (une ligne, avec un commentaire qui explique pourquoi).

## À relire par A

- Le destructeur vide de `VueClicDirect` est voulu : ne pas le retirer tant que Xcode n'est pas mis à jour.

## Vérifié

- Builds Debug et Release sans avertissement. Les tests n'ont pas changé (aucune logique touchée).
