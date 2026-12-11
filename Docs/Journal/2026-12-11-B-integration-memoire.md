# Intégration de la mémoire (2026-12-11, personne B, branche `b/integration-memoire`)

## Ce qui a été fait
La mémoire SwiftData de B4 (ancienne PR #6) est refaite sur le `main` actuel et branchée dans l'app :
- **La naissance passe par la mémoire.** L'écran d'accueil de A ne fabrique plus le profil : il rend les choix (espèce, nom, couleur), et `Memoire.creerProfil` crée le profil. Les curseurs de départ viennent de l'espèce, et non plus des 50/50/50.
- **Un seul tirage de la variante brillante**, dans `creerProfil`, avec `Reglages.chanceBrillante`. Le doublon `ReglagesMemoire.chanceBrillante` est supprimé.
- **Au lancement**, le profil complet (curseurs, objets, souvenirs, jours actifs) est relu dans la mémoire. Il n'y a d'écran d'accueil que s'il n'y a pas de profil.
- **`StockageProvisoire` ne sert plus qu'à reprendre une créature déjà née.** Celles nées avec l'ancien stockage passent dans la mémoire au premier lancement, avec la même espèce, le même nom, la même couleur et le même anniversaire. Ensuite, la clé provisoire est effacée.
- **Chaque caresse appelle `noterCaresse()`**, qui sert au curseur câlin.
- **Le menu provisoire** « Effacer le profil » efface maintenant le profil de la mémoire.
- Les événements des capteurs vont au cerveau **et** à la mémoire (temps éveillé, usage par catégorie, jours actifs).

## Fichiers touchés
- `Systeme/Memoire/*` *(B)* : la mémoire de B4, plus `reprendre(_:)`, `effacerProfil()`, `anniversaire:` dans `creerProfil` et un hasard injectable pour les tests.
- `App/PokeMacApp.swift` *(commun)* : ouvre la mémoire, l'accueil appelle `creerProfil`, le profil est rechargé, la reprise du provisoire, les rappels de caresse et d'effacement.
- `Tests/Systeme/MemoireTests.swift` *(nouveau)* : 13 tests.
- `PokeMac/PokeMac.xcodeproj/project.pbxproj` : exception `Memoire/.gitkeep` retirée (fichier supprimé).
- **Fichiers de A** (à relire par A) :
  - `Creature/Accueil/FenetreAccueil.swift` : nouveau `struct ChoixNaissance` ; `ouvrir(fini:)` rend les choix au lieu d'un `ProfilCreature` ; plus de tirage de brillante ni de `Naissance.profil` ici.
  - `Creature/Scene/ControleurCreature.swift` : nouveau rappel `surCaresse`, à côté de `surDemande`.
  - `Creature/Scene/ControleurCreature+Gestes.swift` : `surCaresse?()` dans le cas `.caresse`. La réponse visible (cœur, ronron) ne change pas.
  - `Creature/Debug/MenuProvisoire.swift` : `surEffacerProfil` remplace `StockageProvisoire.effacer()`.

## Comment ça marche
1. `DelegueApp` ouvre `Memoire()`, qui lit `PokeMac.store` dans le conteneur de l'app, et la démarre (comptage chaque minute).
2. S'il y a un profil provisoire et pas de profil en mémoire, on appelle `memoire.reprendre(ancien)`.
3. Si un profil existe, la créature naît avec ce profil. Sinon, l'accueil s'ouvre, puis `creerProfil(espece:teinte:nom:)` tire la brillante, applique les curseurs de l'espèce et l'anniversaire, et enregistre.
4. Si la base ne s'ouvre pas, la créature vit quand même, sans être gardée (et jamais brillante).

Vérifié :
- build Xcode sans avertissement ;
- `swift test` : 78/78 (48 de A + 17 B1 à B3 + 13 mémoire) ;
- app réelle (bac à sable), sur une copie de la base remise en place ensuite :
  - un profil provisoire est repris (Rêveur 30/70/45, brillante et anniversaire gardés), puis la clé provisoire est effacée ;
  - au 2ᵉ lancement, pas d'accueil : le profil est rechargé ;
  - 65 s de fonctionnement donnent +65 s d'éveil et de l'usage par catégorie dans la base.

## Pour changer
- Ce que fait la naissance : `Memoire.creerProfil`. Chance d'être brillante : `Commun/Reglages.swift`, `chanceBrillante`.
- Curseurs de départ : `EvolutionPersonnalite.initiale(pour:)`.
- Branchements : `App/PokeMacApp.swift`, `applicationDidFinishLaunching`.

## Limites connues
- **Non testé à la main** : remplir l'écran d'accueil et caresser la créature. Le bac à sable et l'absence de permission d'accessibilité empêchent de piloter la souris depuis le terminal. Les deux chemins sont couverts par les tests de la mémoire et par des branchements d'une ligne.
- **`enregistrer(_:)` n'est appelé nulle part pour l'instant** : ni A ni B ne modifient encore le profil après la naissance (objets, stade, souvenirs : B5/B6). C'est le point d'entrée à utiliser quand ce sera le cas.
- `Naissance.tirerBrillante` et `Naissance.profil` (A) ne servent plus à la naissance. Ils sont gardés parce que les tests de A les utilisent, et `Naissance.profil` sert à la reprise et au secours. A peut supprimer `tirerBrillante` avec son test.
- Les curseurs ne servent pas encore au comportement de la créature (c'est à définir avec A).
