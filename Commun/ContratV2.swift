// Contrat de la V2 entre A (la créature) et B (le réseau, la santé, la météo).
// Même règle que `Contrat.swift` : il ne change que d'accord ensemble, par une pull request à part.

import Foundation

// MARK: - Ce que les deux moitiés partagent

enum Presence: String, Sendable { case enLigne, absent, nePasDeranger, horsLigne }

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

    /// On peut lui faire toc-toc, et sa créature est dehors.
    var estLa: Bool { presence == .enLigne || presence == .absent }
}

enum Papier: String, CaseIterable, Sendable { case lettre, postIt, cartePostale, avion, bouteille }
enum ReactionRapide: String, CaseIterable, Sendable { case coeur, rire, wow, triste, pouce }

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

enum Destination: String, CaseIterable, Sendable {
    case foret, plage, montagne, ville, desert, ocean, aurore, lune
}

struct Voyage: Equatable, Sendable {
    var destination: Destination
    var retourLe: Date
    var amiCroise: CreatureAmie?
}

enum Meteo: String, Sendable { case pluie, neige, autre }
enum RappelSante: String, CaseIterable, Sendable { case pause, eau, yeux }

// MARK: - B → A : ce qui arrive (A l'anime)

enum EvenementSocial: Equatable, Sendable {
    case amis([Ami])                                        // la liste à jour, à chaque changement
    case amiConnecte(Ami)                                   // une fois par session de l'ami
    case nouvelAmi(Ami)
    case amiGrandit(Ami)                                    // il vient de passer un stade
    case demandeAmi(id: UUID, pseudo: String)
    case demandeAmiFinie(id: UUID)                          // acceptée, refusée ou retirée : ne plus en parler
    case message(Message)                                   // en direct
    case boiteAuxLettres([Message])                         // au retour
    case envoi(id: UUID, SuiviEnvoi, de: Ami? = nil)        // « livré » et « lu » disent chez qui
    case reaction(ReactionRapide, de: Ami)
    case tocToc(de: Ami)
    case departVoyage
    case retourVoyage(Voyage)
    case recapPret
    case meteo(Meteo)
    case rappel(RappelSante)
    case statut(String?)                                    // le panneau qu'elle tient pour toi
    case profilChange(ProfilCreature)                       // objet mis, stade passé, app ouverte
    case ouvrirCarte(Message)                               // relire un mot gardé, depuis la fiche
    case ouvrirVoyage(Voyage)                               // revoir une carte postale, depuis la fiche
    case ecrire(a: UUID?)                                   // menu, fiche ou raccourci : « Écrire un mot »
    case lireCourrier                                       // menu ou notification : ouvrir le premier mot qui attend
    case tocTocParti(chez: Ami)                             // elle va faire coucou chez lui
    case souci(String)                                      // ce qu'on vient de demander n'a pas marché : la phrase à dire
}

enum SuiviEnvoi: Equatable, Sendable {
    case enRoute                                            // l'ami est là : « livré » va suivre
    case deposeDansSaBoite
    case attendLeReseau                                     // gardé ici : il partira tout seul quand Internet revient
    case livre, lu
    case echec(String)                                      // la phrase à montrer
}

// MARK: - A → B : ce que l'utilisateur vient de faire (B l'enregistre ou l'envoie)

enum DemandeSociale: Equatable, Sendable {
    case envoyer(Brouillon)
    case lu(message: UUID)
    case reagir(ReactionRapide, a: UUID, message: UUID)
    case garder(Message)
    case signaler(message: UUID)
    case bloquer(ami: UUID)
    case repondreDemandeAmi(id: UUID, accepter: Bool)
    case ouvrirRecap
    case ajouterAmi                                         // « Écrire un mot » sans aucun ami
}
