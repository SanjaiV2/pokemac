# 2026-12-11 · B · Les capteurs de base (tâche B1)

## Ce qui a été fait
La créature peut maintenant « sentir » ce qui se passe dans le Mac, sans demander aucune
permission : quelle sorte d'app est au premier plan, l'état de la batterie, le moment de la
journée, la mise en veille et le verrouillage, le plein écran, les réunions et l'inactivité.
Chaque capteur envoie un `EvenementSysteme` du Contrat. En attendant le cerveau de A, ces
événements s'affichent dans la console d'Xcode. Les capteurs ne parlent que quand quelque
chose change, pour rester légers.

## Fichiers touchés
- `Systeme/Capteurs/Capteur.swift` : le modèle commun des capteurs + leurs chiffres (seuils, fréquences).
- `Systeme/Capteurs/CentraleCapteurs.swift` : démarre tous les capteurs et envoie leurs événements à une seule fonction.
- `Systeme/Capteurs/CapteurAppActive.swift` : app au premier plan → catégorie.
- `Systeme/Capteurs/ClassificateurApp.swift` : petite table provisoire app → catégorie (la vraie arrive en B2).
- `Systeme/Capteurs/CapteurBatterie.swift` : niveau, chargeur, seuils 20 / 10 / 5 %.
- `Systeme/Capteurs/CapteurHeure.swift` : créneaux de la journée.
- `Systeme/Capteurs/CapteurVeille.swift` : veille, réveil, verrouillage, déverrouillage.
- `Systeme/Capteurs/CapteurInactivite.swift` : 2, 5, 10 min sans activité, puis retour.
- `Systeme/Capteurs/CapteurPleinEcran.swift` : plein écran et réunion.
- `Systeme/Capteurs/JournalConsole.swift` : affiche les événements dans la console.
- `PokeMac/PokeMac/PokeMacApp.swift` : 2 lignes pour démarrer les capteurs au lancement (point d'entrée de l'app, à remplacer par le cerveau de A).

## Comment ça marche
1. Au lancement, l'app crée une `CentraleCapteurs` et lui donne une fonction qui reçoit les événements (la console).
2. Chaque capteur envoie son état de départ, puis seulement les changements.
3. **App active** : macOS prévient à chaque changement d'app ; on regarde son identifiant et on n'émet que si la catégorie change. Cliquer sur notre propre app est ignoré.
4. **Batterie** : macOS prévient à chaque changement (pas de relevé régulier). On émet au démarrage, quand on branche/débranche, et quand on descend sous 20, 10 ou 5 % sur batterie.
5. **Heure** : relevé toutes les 30 s (et tout de suite au réveil / changement d'heure) ; on émet à l'entrée dans un créneau : matin 6-9 h, midi 12-13 h 30, soir 23-0 h, nuit 0-2 h, tardNuit 2-6 h.
6. **Veille / verrouillage** : notifications système.
7. **Inactivité** : on demande à macOS depuis quand il n'y a eu aucune entrée (sans savoir laquelle). Relevé toutes les 10 s, toutes les 1 s une fois inactif pour voir le retour tout de suite. Retour « après longue absence » = plus de 4 h.
8. **Plein écran** : toutes les 2 s (et à chaque changement d'app / d'espace), on regarde si une fenêtre de l'app au premier plan a exactement la taille d'un écran. On ne lit que la taille des fenêtres.
9. **Réunion** : une app de visio est au premier plan, OU le micro est utilisé par une app (couvre Meet dans le navigateur, un appel en arrière-plan…). On demande seulement « le micro est-il occupé ? », sans l'ouvrir.

## Pour changer
- Seuils, paliers et fréquences : `ReglagesCapteurs` dans `Capteur.swift` (à déplacer dans `Commun/Reglages.swift` lors d'une PR commune avec A).
- Horaires des créneaux : `CapteurHeure.creneau(pour:)`.
- Apps reconnues : `ClassificateurApp.swift` (remplacé en B2).
- Brancher le cerveau de A : remplacer `JournalConsole.afficher` dans `PokeMacApp.swift`.

## Comment tester
Lancer depuis Xcode et regarder la console (`[Capteurs HH:MM:SS] …`) :
- changer d'app (Xcode → Safari → Finder) → `appActive` ;
- brancher / débrancher le chargeur → `batterie` ;
- verrouiller (⌃⌘Q) puis déverrouiller ; mettre en veille → `verrouillage`, `deverrouillage`, `veille`, `reveil` ;
- ne plus toucher le Mac 2 min, puis bouger la souris → `inactivite(120)`, `retourUtilisateur` ;
- vidéo YouTube en plein écran, app en plein écran (⌃⌘F) → `pleinEcran(actif: true/false)` ;
- appel FaceTime ou mémo vocal → `reunion(actif: true/false)`.

Vérifié ici : build OK ; tests de la logique (seuils batterie, créneaux, paliers
d'inactivité) OK ; au lancement, app active, batterie (82 %, identique à `pmset`),
inactivité, plein écran et réunion émis ; les changements d'app sont détectés ; la sandbox
laisse bien lire la taille des fenêtres des autres apps.

## Limites connues
- **Mode Concentration (Ne pas déranger)** : non fait. macOS n'offre aucun moyen public de le lire sans permission (« Accès complet au disque »). À traiter en B3 ou en bonus avec permission.
- **Partage d'écran** : pas détecté directement (couvert en partie par la règle « micro utilisé »).
- **Plein écran** : faux positif possible si la barre des menus est masquée automatiquement et qu'une fenêtre est agrandie au maximum.
- **Réunion** : la dictée ou un mémo vocal comptent comme une réunion (la créature se fait discrète, sans gêne). Ouvrir Zoom sans appel aussi, tant qu'il est au premier plan.
- La table d'apps est provisoire (~40 apps) : tout le reste est `inconnue` jusqu'à B2.
- Pas encore de cible de tests unitaires dans le projet : la logique a été testée à part.
