# Plan de la V2 : elle porte tes mots

**A = Hariz (la créature). B = Sanjai (les systèmes, le compte, le serveur).** Mêmes rôles qu'en V1.

Le but : envoyer un mot à un ami, et c'est la créature qui l'apporte. Les visites en direct restent pour la V3.

> **Mise à jour du 19 décembre 2026.** A a codé toute la V2, parties de B comprises, sur la branche `v2`. Rien n'est fusionné : B relit d'abord. Le partage ci-dessous reste comme historique. Ce qui a changé par rapport au plan :
>
> - les chiffres de la V2 sont dans `Commun/ReglagesV2.swift` ; `Reglages.swift` n'est pas coupé en trois, et la liste du journal n'est pas coupée en deux ;
> - les liens d'invitation commencent par `pokemac://` ;
> - pas de paquet `supabase-swift` : `URLSession` suffit ;
> - un code de secours à usage unique remplace l'e-mail ;
> - le contrat à jour est `Commun/ContratV2.swift`, pas la section 7.

## 1. À décider avant de commencer

Chaque ligne a un choix par défaut. Sans remarque de B sur la pull request, on prend le défaut.

| Sujet | Problème | Choix par défaut |
|---|---|---|
| Connexion | « Se connecter avec Apple » demande un compte développeur Apple payant, et le projet est prévu sans | Compte anonyme Supabase créé au premier ami, e-mail facultatif pour récupérer sa créature sur un autre Mac |
| Messages « chiffrés » | Un chiffrement de bout en bout fait perdre les messages non lus si on change de Mac | Pas de bout en bout en V2 : connexion chiffrée, accès limité à l'expéditeur et au destinataire, effacement à la lecture. L'app dit clairement que l'administrateur du serveur pourrait techniquement les lire |
| Images jointes | Il faut un filtre de contenu côté serveur | Repoussées en V3. En V2 : texte et emoji |
| Ne pas déranger | macOS ne donne pas le mode Concentration sans permission spéciale | Interrupteur dans le menu de la créature, plus réunion et plein écran, déjà détectés |
| Voyages | 40 destinations, c'est 40 dessins | 8 destinations pour commencer |
| Critère de fin de V1 | 20 testeurs pendant 2 semaines : pas encore fait | On commence la V2, et on fait tester la V1 en même temps |

À savoir : l'offre gratuite de Supabase met le projet en pause après une semaine sans activité. B le relance à la main si ça arrive.

## 2. Qui a le droit d'écrire où

Un fichier a un seul propriétaire. C'est la règle qui évite les conflits.

| A seulement | B seulement | Commun : figé après l'étape 0 |
|---|---|---|
| `Creature/` (dont `Creature/Visites/`) | `Systeme/` | `Commun/Contrat.swift`, `Commun/ContratV2.swift` |
| `Ressources/` | `Reseau/`, `Serveur/` | `Commun/ReglagesPartages.swift` |
| `Commun/ReglagesCreature.swift` | `Commun/ReglagesSysteme.swift` | `App/`, `Package.swift` |
| `Outils/` | `scripts/` | `PokeMac/PokeMac.xcodeproj` |
| `Tests/Creature/` | `Tests/Systeme/`, `Tests/Reseau/` | `README.md`, ce plan |
| `Docs/Journal/*-A-*.md`, `Docs/Journal/LISTE-A.md` | `Docs/Journal/*-B-*.md`, `Docs/Journal/LISTE-B.md` | |

**Changer un fichier commun** : une pull request à part, qui ne contient que ça, approuvée par l'autre. Celui qui a une branche en cours récupère ensuite `main` avant de continuer.

## 3. Étape 0 : le socle (A l'écrit, B l'approuve)

En V1, les fichiers les plus partagés ont été `Docs/Journal/README.md` (41 commits) et `Commun/Reglages.swift` (29 commits). Le socle les coupe en deux, et fait d'un coup tous les changements communs de la V2. Branche : `commun/socle-v2`.

- [ ] Ajouter `Commun/ContratV2.swift` (section 7) et les nouveaux objets : casque, couronne, plante, plus leurs noms.
- [ ] Couper `Commun/Reglages.swift` en `ReglagesCreature`, `ReglagesSysteme` et `ReglagesPartages`, sans changer un seul chiffre.
- [ ] Couper la liste du journal en `LISTE-A.md` et `LISTE-B.md`. Ranger les tests de A dans `Tests/Creature/`.
- [ ] `Package.swift` : déclarer les dossiers `Creature/Visites/Logique` et `Reseau/Logique`. Un nouveau fichier est alors testé sans toucher à `Package.swift`.
- [ ] Projet Xcode : accès réseau sortant, lecture du dossier Téléchargements, lien `pepin://`, paquet `supabase-swift`.
- [ ] Projet Xcode : retirer `Serveur/` de l'app. Aujourd'hui, tout fichier SQL posé là serait copié dans l'app distribuée.
- [ ] `App/` : brancher les deux sens, `creature.recevoir(EvenementSocial)` et `social.recevoir(DemandeSociale)`, avec deux coquilles vides : `Creature/Visites/Facteur.swift` (A) et `Reseau/ServiceSocial.swift` (B).
- [ ] `App/` : envoyer `profilChange` à la créature. Aujourd'hui, elle ne connaît son profil qu'au lancement.

Fini quand : les tests passent, les builds Debug et Release passent, et l'app se comporte exactement comme avant.

**Pendant ce temps, B** crée le projet Supabase et écrit les tables dans `Serveur/`, son dossier à lui.

## 4. Les tâches

Une tâche = une branche = une pull request. Dans une vague, les tâches de A et de B avancent en même temps, sans s'attendre.

### Vague 1 : le premier message

| A | B |
|---|---|
| **A1 `a/v2-facteur`** : elle prend son sac, sort par le bord de l'écran et revient. La créature d'un ami entre, marche vers la souris et tend la carte | **B1 `b/v2-serveur`** : tables profils, amitiés et messages, règles d'accès par ligne, effacement après 30 jours |
| **A2 `a/v2-cartes`** : écrire un mot (ami, texte, 5 papiers, emoji) et lire la carte en grand, avec Répondre, Réagir, Garder, Signaler | **B2 `b/v2-compte`** : compte, code ami, lien d'invitation, suppression du compte |
| **A3 `a/v2-boite-aux-lettres`** : « Tu as 3 messages », la pile d'enveloppes, l'enveloppe posée sur le Dock | **B3 `b/v2-amis`** : liste d'amis dans la fiche, demandes, blocage, présence, mode fantôme |
| | **B4 `b/v2-messages`** : envoi, réception en direct ou au retour, livré et lu, 30 messages par heure et par ami, raccourci ⌥⌘M |

**Rendez-vous 1** : un message part du Mac de Hariz et arrive sur celui de Sanjai, une fois en direct, une fois l'app fermée.

### Vague 2 : les petits gestes

| A | B |
|---|---|
| **A4 `a/v2-toc-toc`** : la petite main au bord de l'écran, « Sanjai est là », le panneau de statut, l'humeur excitée | **B5 `b/v2-statut`** : envoi du toc-toc (1 toutes les 5 minutes par ami), écriture du statut, boîte à souvenirs dans la fiche |
| **A5 `a/v2-voyages`** : le départ, la carte postale sur le Dock, le retour avec un souvenir, les 8 dessins | **B6 `b/v2-voyages-recap`** : départ après 8 h de veille, tirage du voyage et de l'ami croisé, étagère dans la fiche, récap du dimanche et son image |

**Rendez-vous 2** : un toc-toc entre les deux Mac, et un voyage déclenché depuis le panneau de test.

### Vague 3 : elle grandit et prend soin de toi (sans réseau)

| A | B |
|---|---|
| **A6 `a/v2-objets-adulte`** : dessiner les objets portés (jamais fait en V1), le stade Adulte et sa cérémonie de 4 secondes | **B7 `b/v2-progression`** : Adulte à 30 jours actifs, conditions des nouveaux objets, badge d'ami et ballon |
| **A7 `a/v2-sante-meteo`** : s'étirer, boire, regarder au loin, parapluie, écharpe et flocons, fichiers qu'on glisse sur elle | **B8 `b/v2-permissions`** : rappels de santé et ville dans les réglages, météo, notifications, téléchargements, rythme de frappe |

**Rendez-vous 3** : B construit le `.dmg` 0.2.0, et on le teste ensemble sur les deux Mac.

## 5. Ne jamais attendre l'autre

- **A** ajoute au panneau de test un faux réseau : « Sanjai se connecte », « message en direct », « 3 messages en attente », « toc-toc », « retour de voyage ».
- **B** teste avec deux comptes et affiche les événements dans la console, sans la créature.
- Un événement manque au contrat ? On n'invente pas un passage secret : on ouvre une pull request commune.

## 6. Règles de fusion

1. Partir de `main` à jour, et récupérer `main` avant d'ouvrir la pull request.
2. Une branche ne touche que les dossiers de son propriétaire. Pour vérifier : `git diff --stat main...HEAD`.
3. Les tests passent, et l'app se construit en Debug et en Release.
4. La fiche de journal existe, et elle est ajoutée à sa propre liste.
5. Les branches de A ou de B seul sont fusionnées par leur auteur. Celles qui touchent au commun attendent l'accord de l'autre.
6. Le dépôt est public : seule la clé publique de Supabase peut y être. La clé `service_role` et les mots de passe n'y vont jamais.
7. Les apps utilisées, l'heure de coucher, le temps d'écran et le rythme de frappe ne quittent jamais le Mac. La ville ne part qu'au service météo, jamais aux amis ni à notre serveur.

## 7. Le contrat V2 proposé

Il compile avec le contrat actuel. On n'ajoute rien à `EvenementSysteme` : la V2 a ses propres listes.

```swift
import Foundation

// MARK: - Ce que les deux moitiés partagent

enum Presence: String, Codable, Sendable { case enLigne, absent, nePasDeranger, horsLigne }

/// De quoi dessiner la créature d'un ami.
struct CreatureAmie: Equatable, Sendable {
    var nom: String
    var espece: Espece
    var couleur: Couleur
    var stade: Stade
    var objetsPortes: [Objet]
}

struct Ami: Identifiable, Equatable, Sendable {
    let id: UUID
    var pseudo: String              // « Sanjai »
    var creature: CreatureAmie
    var presence: Presence
    var statut: String?             // le petit panneau, 40 caractères au plus
    var vuLe: Date?
}

enum Papier: String, Codable, CaseIterable, Sendable { case lettre, postIt, cartePostale, avion, bouteille }
enum ReactionRapide: String, Codable, CaseIterable, Sendable { case coeur, rire, wow, triste, pouce }

struct Message: Identifiable, Equatable, Sendable {
    let id: UUID
    var expediteur: Ami
    var texte: String               // 280 caractères au plus
    var papier: Papier
    var emoji: String?
    var envoyeLe: Date
}

struct Brouillon: Equatable, Sendable {
    let id: UUID                    // créé par A, gardé par le serveur : jamais de doublon
    var destinataire: UUID
    var texte: String
    var papier: Papier
    var emoji: String?
}

/// `destination` = nom de l'image (`Voyage-plage.png`), dans la liste de `ReglagesPartages`.
struct Voyage: Equatable, Sendable {
    var destination: String
    var souvenir: String
    var amiCroise: CreatureAmie?
}

enum Meteo: String, Sendable { case pluie, neige, autre }
enum RappelSante: String, CaseIterable, Sendable { case pause, eau, yeux }

// MARK: - B → A : ce qui arrive (A l'anime)

enum EvenementSocial: Equatable, Sendable {
    case amis([Ami])                                        // la liste à jour, à chaque changement
    case amiConnecte(Ami)                                   // une fois par session de l'ami
    case demandeAmi(id: UUID, pseudo: String)
    case message(Message)                                   // en direct
    case boiteAuxLettres([Message])                         // au retour
    case envoi(id: UUID, SuiviEnvoi)
    case reaction(ReactionRapide, de: Ami, message: UUID)
    case tocToc(de: Ami)
    case departVoyage
    case retourVoyage(Voyage)
    case recapPret
    case meteo(Meteo)
    case rappel(RappelSante)
    case profilChange(ProfilCreature)                       // objet mis, stade passé, app ouverte
    case ouvrirCarte(Message)                               // relire un souvenir depuis la fiche
    case ecrire(a: UUID?)                                   // menu ou fiche : « Écrire un mot »
}

enum SuiviEnvoi: Equatable, Sendable { case livre, deposeDansSaBoite, lu, echec(String) }

// MARK: - A → B : ce que l'utilisateur vient de faire (B l'enregistre ou l'envoie)

enum DemandeSociale: Equatable, Sendable {
    case envoyer(Brouillon)
    case lu(message: UUID)
    case reagir(ReactionRapide, message: UUID)
    case garder(message: UUID)
    case signaler(message: UUID)
    case bloquer(ami: UUID)
    case repondreDemandeAmi(id: UUID, accepter: Bool)
    case ouvrirRecap
}
```
