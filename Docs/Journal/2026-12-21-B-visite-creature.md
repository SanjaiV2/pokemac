# V3-3 — La créature en visite

Branche `b3/visite-creature` · 21/12/2026 · Personne B (Sanjai + Claude)

## Comment ça marche
Chaque Mac ne donne à l'autre que la position de sa créature (de 0 à 1 sur la largeur de l'écran, le sens, « marche » ou « repos »). Pas de dessin de plus : on réutilise les poses existantes.
- **Chez l'hôte** : sa créature reste la vraie (elle bouge comme d'habitude). Une bande transparente au ras du Dock montre l'invitée, à l'endroit que son Mac indique.
- **Chez le visiteur** : sa créature court jusqu'au bord de l'écran et disparaît (comme quand elle livre un mot). La même bande montre la créature de l'ami et la sienne, qui se promène toute seule (`MarcheInvitee`) en laissant de la place à l'hôte. Un clic sur sa créature = « Rentrer ».
- **Demande** : « X veut venir chez toi » avec **Accepter / Refuser** (55 s). Refus automatique si la créature est cachée, en plein écran, en réunion ou déjà en visite.
- **Fin** : rentrer, refus, pas de réponse, ami parti, 30 minutes sans rien. Au retour, la créature rentre par le bord de l'écran et le dit. Plein écran ou réunion pendant une visite : on rentre.

## Fichiers
- Nouveaux : `Creature/Visites/ScenePartagee.swift` (la bande), `Creature/Visites/VisiteEnDirect.swift` (le chef), `Creature/Visites/Logique/MarcheInvitee.swift` (la promenade, testée).
- Modifiés : `Facteur.swift` (réception des 4 événements et de la demande, `allerVoir`), `ControleurCreature+Visibilite.swift` (nouvelle absence `.visite`), `ControleurCreature+Visites.swift` (`partirLivrer(raison:)`), `ControleurCreature.swift` (`enVisite`).
- Essai visuel : la bande rendue en image (deux créatures, étiquette « Hariz »), voir le journal de test.

## À relire par A
Tous les fichiers de `Creature/` ci-dessus. Le plus sensible : `partirLivrer(raison:)` (un paramètre de plus, même comportement par défaut) et le fait que la créature qui part en visite se cache avec la raison `.visite`.
