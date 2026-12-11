# 2026-12-12 — B7 Réglages et menus (B)

## Ce qui a été fait

- **Icône dans la barre de menu** (`MenuBarExtra`, une patte) : afficher / cacher la créature, ouvrir la fiche, réglages, quitter.
- **Clic droit sur la créature** : un vrai menu (ouvrir la fiche, cacher 1 heure, réglages, quitter). Le panneau de test et « Afficher les plateformes » n'y apparaissent que dans le build de debug. Le menu provisoire de A est supprimé, comme son propre commentaire le prévoyait (« à débrancher quand B les fournit »).
- **Fenêtre de réglages** (SwiftUI) : une seule à la fois, passe au premier plan à l'ouverture, comme la fiche. Elle contient :
  - l'ouverture au démarrage de session (`SMAppService`), avec un message si macOS demande une validation, et un bouton vers Réglages Système ;
  - le volume des sons (40 % par défaut), la fréquence des réactions (calme / normale / bavarde), l'heure de coucher (21 h à 1 h, 23 h par défaut) ;
  - 6 familles de réactions à couper : vidéo, musique, réunion, batterie, heure, micro-réactions ;
  - « Effacer le profil… » et « Réinitialiser les réglages… », chacun avec confirmation ;
  - un court texte sur la vie privée.
- Les réglages s'appliquent **tout de suite** (sans relancer l'app) et sont **gardés** d'un lancement à l'autre.
- 15 tests (`Tests/Systeme/ReglagesTests.swift`).

## Fichiers touchés

- B :
  - `Systeme/Interface/PreferencesUtilisateur.swift` : modèle et sauvegarde ;
  - `ModeleReglages.swift` : application, ouverture au démarrage ;
  - `VueReglages.swift` et `FenetreReglages.swift` ;
  - `Menus.swift` : barre de menu et clic droit ;
  - `Systeme/Capteurs/FiltreReactions.swift` : nouveau ;
  - `CapteurHeure.swift` : heure de coucher.
- Communs :
  - `App/PokeMacApp.swift` : entrée SwiftUI pour `MenuBarExtra`, câblage ;
  - `Commun/Reglages.swift` : `volumeSons` et `reposReactionForte` deviennent `var` (mêmes valeurs par défaut), nouvel enum `ReglagesPreferences`.
- A :
  - `Creature/Cerveau/Cerveau.swift` : `oublierCreneau()` ;
  - `Creature/Debug/PanneauDebug.swift` : entouré de `#if DEBUG` ;
  - `Creature/Debug/MenuProvisoire.swift` : supprimé.
- Tests : `Tests/Systeme/ReglagesTests.swift`.

## Comment ça marche

- **Filtre** : les événements des capteurs passent par `FiltreReactions` avant le cerveau de A. Une famille coupée y est arrêtée. Pour la vidéo et la musique, l'app est vue comme « inconnue », donc la créature flâne. La **mémoire reçoit toujours les vrais événements**, pour que les statistiques et les curseurs restent justes. Le sommeil, le plein écran, la veille et le verrouillage ne sont jamais coupés.
- **Table catégorie → famille** : `ReglagesPreferences.familleDeCategorie` (vidéo → vidéo, musique → musique, réunion → réunion). Pour qu'une autre catégorie puisse être coupée, on l'ajoute à la table.
- **Tout de suite** : quand un réglage change, le filtre renvoie au cerveau ce qu'il faut pour qu'il suive.
  - App vidéo ou musique au premier plan : `appActive(inconnue)` (ou la vraie catégorie quand on rétablit la famille).
  - Réunion en cours : `reunion(false)`, et elle réapparaît.
  - Batterie : `batterie(100)` quand on coupe, le vrai niveau quand on rétablit.
  - Heure coupée : `Cerveau.oublierCreneau()`. Sans ça, le cerveau resterait sur « nuit » : fatiguée, et « au lit ? » toutes les heures. Heure rétablie ou coucher changé : le créneau est relu tout de suite.
- **Volume et fréquence** : `Reglages.volumeSons` (lu par `Son` à chaque son) et `Reglages.reposReactionForte` (5 min ×2 en calme, ×0,5 en bavarde) sont changés en direct.
- **Heure de coucher** : `CapteurHeure.creneau(pour:coucher:)` décale le soir (1 h), la nuit (2 h) et le tard dans la nuit (jusqu'à 6 h). À 23 h, rien ne change.
- **Sauvegarde** : JSON dans les préférences de l'app, clé `preferencesUtilisateur`. Lecture tolérante : une valeur inconnue garde la valeur par défaut.
- **Quitter** : `NSApp.terminate`, puis fermeture forcée après 2 s si quelque chose bloque. La mémoire est déjà enregistrée à chaque changement.

## Pour changer

- Valeurs par défaut, heures de coucher proposées, facteurs de fréquence, table catégorie → famille, taille de la fenêtre : `ReglagesPreferences` dans `Commun/Reglages.swift`.
- Ajouter une famille : un cas dans `FamilleReactions` (titre et détail), puis son filtrage dans `FiltreReactions.filtrer` et `changer`.

## Limites connues

- Pas encore faits, alors que le cahier les liste :
  - **taille** (32-96) : 21 usages de `tailleCreature` dans la physique et les fenêtres de A, trop risqué sans A ;
  - **écrans où elle vit** : carte du monde de A ;
  - **rappels de santé** (V2) et **raccourcis** (V3) ;
  - **case « ouvrir au démarrage » dans l'accueil** : écran de A.
- Micro-réactions coupées : le « bonjour » à la sortie de veille reste, car l'événement `.reveil` sert aussi à A pour sortir de pause. On ne peut pas le bloquer.
- « Effacer le profil » : la créature reste jusqu'au prochain lancement, puis l'accueil s'ouvre (même comportement qu'avant).
- Test à l'écran incomplet : l'icône de la barre de menu s'affiche bien, mais l'accès Accessibilité du Terminal a été retiré pendant le test. Les clics simulés étaient donc ignorés, et l'ouverture des menus est à vérifier à la main.
