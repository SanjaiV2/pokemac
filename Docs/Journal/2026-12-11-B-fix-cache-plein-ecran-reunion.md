# Correctif : plein écran et réunion séparés dans le cerveau (2026-12-11, personne B, branche `b/fix-cache-plein-ecran-reunion`)

## Ce qui a été fait
Le cerveau de A gardait un seul indicateur `cachee` pour le plein écran et pour les réunions. Si on sortait du plein écran pendant une réunion, il repassait à « visible » et les réactions (bulles de micro-réactions, « au lit ? ») pouvaient revenir en pleine réunion. L'affichage, lui, était correct : `ControleurCreature+Visibilite` gardait déjà les deux raisons séparées. Il y a maintenant deux indicateurs, et la créature reste cachée tant que l'une des deux raisons dure.

## Fichiers touchés
- `Creature/Cerveau/Cerveau.swift` *(A)* : `cacheePleinEcran` et `cacheeReunion` ; `cachee` devient leur « ou » (lecture seule, même nom).
- `Tests/CerveauTests.swift` *(A)* : test `sortirDuPleinEcranPendantUneReunionLaLaisseCachee`.

## Comment ça marche
1. `.pleinEcran(actif)` ne change que `cacheePleinEcran`, et `.reunion(actif)` que `cacheeReunion`.
2. Partout où le cerveau lisait `cachee` (refus des réactions fortes, « au lit ? »), il lit maintenant « l'une ou l'autre ». Ces endroits ne changent pas.

Vérifié :
- le nouveau test **échoue sans le correctif** (3 attentes ratées) et passe avec ;
- `swift test` : 66/66 ;
- build Xcode sans avertissement.

## Pour changer
`Creature/Cerveau/Cerveau.swift`, cas `.pleinEcran` / `.reunion` de `recevoir(_:a:)`.

## Limites connues
- Comme avant, le cerveau se considère caché en réunion même si `Reglages.seCacherEnReunion` est à `false`. Seul l'affichage regarde ce réglage. Ce n'est pas changé ici, pour ne pas modifier le comportement de la créature.
