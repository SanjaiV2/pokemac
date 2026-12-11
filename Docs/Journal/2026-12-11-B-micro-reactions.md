# 2026-12-11 · B · Les micro-réactions sans permission (tâche B3)

## Ce qui a été fait
La créature remarque maintenant les petits événements du quotidien : une capture d'écran,
une clé USB branchée, des AirPods connectés, le passage en thème sombre, une copie, la
caméra qui s'allume et le Mac qui sort de veille. Chacun envoie une `microReaction` du
Contrat, au plus une fois par temps de repos (celui du cahier des charges). Aucune
permission n'est demandée et rien de privé n'est lu (ni le contenu copié, ni les images,
ni les noms de fichiers). Au passage, un défaut des capteurs de B1 a été corrigé : macOS
pouvait « endormir » l'app (App Nap) et lui faire rater des événements.

## Fichiers touchés
- `Systeme/Capteurs/ReposMicroReactions.swift` : le temps de repos par type de micro-réaction.
- `Systeme/Capteurs/CentraleCapteurs.swift` : démarre les nouveaux capteurs, applique les temps de repos à tous, empêche App Nap.
- `Systeme/Capteurs/Capteur.swift` : temps de repos et fréquences de relevé (`ReglagesCapteurs`).
- `Systeme/Capteurs/CapteurCapture.swift` : capture d'écran (Spotlight).
- `Systeme/Capteurs/CapteurVolumes.swift` : clé USB / disque branché.
- `Systeme/Capteurs/CapteurSortieAudio.swift` : AirPods / casque Bluetooth.
- `Systeme/Capteurs/CapteurApparence.swift` : thème sombre.
- `Systeme/Capteurs/CapteurPressePapiers.swift` : copier-coller.
- `Systeme/Capteurs/CapteurCamera.swift` : caméra allumée.
- `Systeme/Capteurs/CapteurVeille.swift` : ajoute `reveilSysteme` au réveil.
- `PokeMac/PokeMac.xcodeproj/project.pbxproj` : droit sandbox « Caméra » (voir plus bas).

## Comment ça marche
| Micro-réaction | Détection | Repos |
|---|---|---|
| `capture` | Spotlight signale un nouveau fichier marqué « capture d'écran » | 1 min |
| `cleUSB` | macOS signale un volume monté ; on ignore images disque (.dmg), disques internes et réseau | 5 min |
| `airpods` | la sortie audio par défaut change et devient un appareil Bluetooth | 10 min |
| `themeSombre` | l'apparence du système passe de clair à sombre (aussi en mode Automatique) | aucun |
| `copierColler` | le compteur du presse-papiers augmente (relevé chaque seconde, contenu jamais lu) | 3 min |
| `camera` | une caméra passe à « en marche » (relevé toutes les 2 s, on ne l'ouvre jamais) | 10 min |
| `reveilSysteme` | le Mac sort de veille (émis en plus de `reveil`) | aucun |

1. Chaque capteur émet sa micro-réaction quand il la détecte.
2. La `CentraleCapteurs` la laisse passer seulement si son temps de repos est écoulé. Sinon elle est ignorée (en Debug, la console affiche « … ignorée (temps de repos) »).
3. La centrale déclare une activité à macOS pour éviter App Nap ; la mise en veille du Mac reste permise.

## Pour changer
- Temps de repos : `ReglagesCapteurs.reposMicroReactions` dans `Capteur.swift` (à déplacer vers `Commun/Reglages.swift` avec A).
- Fréquences de relevé : `relevePressePapiers`, `releveCamera` dans le même fichier.
- Quels disques comptent : `CapteurVolumes.estPeripheriqueBranche(description:)`.
- Quels appareils audio comptent : `CapteurSortieAudio.estBluetooth(_:)`.

## Comment tester
Lancer depuis Xcode et regarder la console :
- ⌘⇧3 ou ⌘⇧4 → `microReaction(capture)` ; une 2ᵉ capture dans la minute → « ignorée (temps de repos) » ;
- brancher une clé USB → `microReaction(cleUSB)` ; ouvrir un .dmg → rien ;
- connecter des AirPods (ou les choisir comme sortie) → `microReaction(airpods)` ;
- Réglages › Apparence › Sombre → `microReaction(themeSombre)` ;
- ⌘C dans n'importe quelle app → `microReaction(copierColler)` ;
- ouvrir Photo Booth ou FaceTime → `microReaction(camera)` ;
- mettre le Mac en veille puis le réveiller → `reveil` + `microReaction(reveilSysteme)`.

Vérifié ici :
- tests de logique : temps de repos (valeurs du cahier, types indépendants), filtre des disques (USB oui ; .dmg, interne, réseau non ; vrai disque système non), détection Bluetooth : tout passe ;
- dans l'app réelle (sandbox) : une image disque montée est bien ignorée ; deux fichiers marqués « capture d'écran » ajoutés au Bureau → 1 réaction puis « ignorée (temps de repos) » ; une copie → 1 réaction, les 3 changements suivants ignorés ; les 3 caméras du Mac sont lisibles ; 0 % CPU, 25 Mo.
- **Non testés ici (pas de matériel / pas sans toucher aux réglages)** : clé USB réelle, AirPods, thème sombre, caméra allumée, sortie de veille.

## Limites connues
- **Ne pas déranger (Concentration) : non fait.** macOS n'offre aucun moyen de connaître l'état de Concentration sans permission : il faut soit l'« Accès complet au disque », soit l'autorisation « Partager l'état de concentration » (`INFocusStatusCenter`). À mettre dans le lot des bonus avec permission, avec le téléchargement. (Au passage : le Contrat n'a pas de `microReaction` pour ça, c'est l'événement `nePasDeranger(actif:)`.)
- **Téléchargement fini** : volontairement laissé de côté (permission dossier).
- **Caméra** : nécessite le droit sandbox « Caméra » (`ENABLE_RESOURCE_ACCESS_CAMERA`) dans le projet, sinon les caméras sont invisibles pour l'app. Ce droit n'affiche aucune fenêtre d'autorisation ; il touche le fichier projet commun, à valider avec A.
- **Capture** : une capture copiée directement dans le presse-papiers (⌃⌘⇧4) n'est pas une capture « fichier » ; elle déclenche `copierColler` à la place.
- **AirPods** : tout appareil Bluetooth choisi comme sortie compte (casque, enceinte). Seul un *changement* de sortie déclenche la réaction (pas l'état au lancement).
- **Copier-coller** : seule la copie se détecte (le collage ne change pas le presse-papiers).
- `reveilSysteme` est émis en même temps que `reveil` (le Contrat a les deux) : à A de choisir lequel anime.
