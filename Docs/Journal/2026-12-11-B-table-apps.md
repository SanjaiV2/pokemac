# 2026-12-11 · B · La table app → catégorie (tâche B2)

## Ce qui a été fait
La créature sait maintenant dans quelle sorte d'app tu es, pour plus de 380 apps connues
(code, navigateurs, vidéo, musique, messageries, créa, bureautique, jeux, visio,
Finder/Réglages). La liste est un simple fichier de données, facile à compléter sans
toucher au code. Une app absente de la liste peut quand même être reconnue grâce à la
catégorie qu'elle déclare elle-même (utile pour les jeux) ; sinon elle est « Inconnue ».

## Fichiers touchés
- `Systeme/Capteurs/TableApps.json` : la table identifiant d'app → catégorie (livrée avec l'app).
- `Systeme/Capteurs/ClassificateurApp.swift` : lit la table et répond à « quelle catégorie pour cette app ? ».
- `Systeme/Capteurs/CapteurAppActive.swift` : passe aussi l'emplacement de l'app (pour le repli).
- `Systeme/Capteurs/CapteurPleinEcran.swift` : idem (détection des apps de visio).

## Comment ça marche
1. Au premier besoin, la table est lue une fois depuis l'app.
2. Pour une app, on cherche son identifiant exact dans la table (majuscules ignorées).
3. Sinon on cherche un préfixe : `com.jetbrains.*` couvre IntelliJ, PyCharm, WebStorm… ; `unity.*` couvre les jeux faits avec Unity ; le préfixe le plus précis gagne.
4. Sinon on lit la catégorie que l'app déclare dans ses informations (sans permission), mais seulement si elle est claire : jeux → Jeu, outils de développement → Code, musique → Musique, vidéo → Vidéo, graphisme/photo → Créa, réseaux sociaux → Messages. Le résultat est gardé en mémoire.
5. Sinon : `inconnue`.

## Pour changer
- **Ajouter une app** : ajouter son identifiant dans la bonne liste de `TableApps.json`.
  Trouver l'identifiant : `osascript -e 'id of app "Nom de l app"'`.
- **Toute une famille** : `"editeur.*"`.
- Les clés du fichier sont les noms de `CategorieApp` (Contrat) : `code`, `navigation`, `video`, `musique`, `messages`, `crea`, `bureautique`, `jeu`, `reunion`, `finderReglages`. Les clés qui commencent par `_` sont des commentaires.
- La table est stricte : une catégorie mal écrite ou une app en double fait échouer la lecture (message dans la console, toutes les apps deviennent « inconnue »). Ça évite les erreurs silencieuses.
- Le repli « catégorie déclarée » : `ClassificateurApp.categorieDeclaree(_:)`.

## Comment tester
Lancer depuis Xcode et changer d'app : la console affiche `appActive(categorie: …)`.

Vérifié ici :
- 34 apps courantes, préfixes, majuscules, app inconnue → `inconnue`, repli, tables invalides (faute de frappe, doublon) : tous les tests passent ;
- sur les ~100 apps installées sur ce Mac, 6 seulement restent inconnues (installeurs, extension Safari, Voicemod) ;
- dans l'app réelle (avec la sandbox) : Finder → `finderReglages`, Safari → `navigation`, Terminal → `code`, le repli lit bien la catégorie déclarée.

## Limites connues
- Choix de rangement discutables (à ajuster librement dans le fichier) : Terminal → Code ; Claude / ChatGPT → Bureautique ; Photos → Créa ; Livres / Kindle → Bureautique ; Téléphone, Partage d'écran, TeamViewer → Réunion (pour que la créature se cache).
- Les apps web (Netflix ou YouTube installées depuis Safari) ne sont pas dans la table : elles passent par le repli, sinon « inconnue ». Une vidéo dans un onglet reste « Navigation ».
- Les identifiants changent parfois avec les versions (ex. Adobe, Capture One) : ajouter la nouvelle variante si une app n'est plus reconnue.
- Pas encore de cible de tests dans le projet Xcode : les tests ont été lancés à part.
