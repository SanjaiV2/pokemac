# Installer PokéMac

PokéMac est une petite créature qui vit sur ton écran. Il faut un Mac avec **macOS 14 ou plus récent** (Apple Silicon ou Intel). L'installation prend deux minutes.

## 1. Installer

1. Télécharge le fichier `PokeMac-0.1.0.dmg` et double-clique dessus.
2. Dans la fenêtre qui s'ouvre, **glisse PokeMac sur le dossier Applications**.
3. Ferme la fenêtre, puis éjecte « PokéMac » dans la barre latérale du Finder (la petite flèche ⏏).

Ne lance pas l'app depuis la fenêtre du `.dmg` : ouvre toujours celle du dossier Applications.

## 2. L'ouvrir la première fois

PokéMac est un projet d'amis, sans compte développeur Apple payant. macOS ne reconnaît donc pas l'app et **la bloque au premier lancement. C'est normal**, et il n'y a qu'une fois à le faire :

1. Ouvre le dossier **Applications** et double-clique sur **PokeMac**.
2. Un message dit que l'app n'a pas été ouverte. Clique sur **Terminé** (surtout pas sur « Placer dans la corbeille »).
3. Ouvre le menu Pomme (en haut à gauche de l'écran) → **Réglages Système** → **Confidentialité et sécurité**.
4. Descends jusqu'à la partie **Sécurité**. Une ligne parle de PokeMac : clique sur **Ouvrir quand même**.
5. Confirme avec **Ouvrir quand même**, puis ton mot de passe ou Touch ID.

La créature te demande alors de choisir ton compagnon. Les fois suivantes, un double-clic suffit.

**Tu ne vois pas « Ouvrir quand même » ?** Le bouton n'apparaît qu'après un premier essai, et seulement pendant une heure environ. Refais l'étape 1, puis retourne dans les réglages.

**Sur macOS 14 seulement**, il y a un raccourci : clic droit sur PokeMac → **Ouvrir** → **Ouvrir**. Il ne marche plus à partir de macOS 15.

N'ouvre de cette façon que le fichier reçu directement de notre part.

## 3. S'en servir

PokéMac n'a pas d'icône dans le Dock. Tout passe par **la patte 🐾 en haut à droite de l'écran**, dans la barre de menu :

- **Afficher / cacher la créature**
- **Ouvrir la fiche** (ou double-clic sur la créature)
- **Réglages…**
- **Quitter PokéMac**

La créature disparaît toute seule quand une app est en plein écran, et revient ensuite.

**Tu ne vois pas la patte ?** Sur un Mac à encoche, elle peut être cachée s'il y a trop d'icônes en haut de l'écran : quitte une ou deux apps qui en affichent.

### L'ouvrir toute seule au démarrage

Patte → **Réglages…** → active **Ouvrir PokéMac au démarrage de la session**. L'app doit être dans le dossier Applications. Si macOS demande une validation, clique sur **Ouvrir Réglages Système…** et autorise PokeMac dans la liste.

## 4. Effacer ses données

- **Recommencer avec une nouvelle créature :** patte → **Réglages…** → **Effacer le profil…**. Son nom, ses objets et ses souvenirs sont perdus ; l'accueil s'ouvre au prochain lancement. Tes réglages et les durées d'utilisation par catégorie restent.
- **Tout effacer :**
  1. Quitte PokéMac avec la patte.
  2. Dans le Finder, menu **Aller** → **Aller au dossier…**, colle `~/Library/Containers` et valide.
  3. Mets à la corbeille le dossier **PokeMac** (il peut aussi s'appeler `com-sanjai.PokeMac`). Ne touche pas aux autres dossiers.

C'est définitif une fois la corbeille vidée.

## 5. Désinstaller

1. Si tu l'avais activée, coupe l'ouverture au démarrage dans les réglages de PokéMac.
2. Quitte PokéMac avec la patte.
3. Mets **PokeMac** (dossier Applications) à la corbeille.
4. Pour ne rien laisser, suis aussi « Tout effacer » ci-dessus.

## 6. Mettre à jour

Quitte PokéMac, puis glisse la nouvelle version dans Applications et choisis **Remplacer**. Ta créature est gardée. macOS peut te redemander l'étape 2.

## Vie privée

Tout reste sur ton Mac : PokéMac n'a pas le droit d'aller sur Internet et n'envoie rien. L'app regarde quel genre d'app tu utilises pour réagir, mais n'enregistre que des catégories (code, vidéo, musique…) et des durées, jamais le nom des apps. Elle sait si la caméra est allumée, sans jamais l'ouvrir ni voir d'image. Elle ne demande ni l'enregistrement de l'écran, ni l'accessibilité. Si un message te demande une de ces autorisations pour PokéMac, refuse et préviens-nous.

## Un problème ?

Note ce que tu faisais, ta version de macOS (menu Pomme → À propos de ce Mac), et envoie-nous une capture d'écran.
