# V2 : une demande d'ami n'est plus jamais perdue (2026-12-20, personne A, branche `v2`)

## Ce qui a été fait

Au premier essai entre deux Mac, la demande est bien arrivée sur le serveur, mais rien ne s'est vu chez l'autre. La bulle « X veut être ton ami » était posée une seule fois, 20 secondes, et jetée si la créature était cachée à ce moment-là (plein écran, réunion, « Ne pas déranger »).

- La question attend que la créature soit visible.
- Si elle se cache avant la réponse, elle la repose en revenant.
- Sans réponse, elle la repose 10 minutes après. « Plus tard » : elle n'en parle plus jusqu'au prochain lancement.
- Acceptée ou refusée depuis la fiche : la bulle disparaît.

## Fichiers touchés

- `Creature/Visites/Logique/DemandesSansReponse.swift` (nouveau), `Facteur.swift`, `BullePhrase.swift`
- `Reseau/Logique/TriDesArrivees.swift`, `Reseau/ServiceSocial.swift`
- `Commun/ContratV2.swift` (`demandeAmiFinie`), `Commun/ReglagesV2.swift`

## Pour changer

- `rappelDemandeAmi` et `dureeQuestion` dans `ReglagesV2.swift`.

## Limites connues

- Une app qui utilise le micro (appel, vocal) compte comme une réunion : la créature se cache, et les visites attendent. Pour un essai à deux, il faut raccrocher.
