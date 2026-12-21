// Transforme les réponses du serveur en événements pour la créature, une seule fois chacun.
// Le serveur renvoie tout tant que l'app n'a pas confirmé : c'est ici qu'on enlève les doublons.

import Foundation

struct TriDesArrivees {
    private var messagesVus: Set<UUID> = []
    private var signauxVus: Set<Int64> = []
    private var demandesVues: Set<UUID> = []
    private var amis: [Ami] = []
    private var derniereArrivee: [UUID: Date] = [:]
    /// Premier signal de vie depuis l'ouverture ou le retour : ce qui attendait va dans la boîte aux lettres.
    private var retour = true

    /// À confirmer au serveur au prochain signal de vie.
    private(set) var signauxAConfirmer: Set<Int64> = []
    private(set) var messagesAConfirmer: Set<UUID> = []

    /// L'utilisateur s'en va (veille, verrouillage) : les mots reçus d'ici son retour attendront dans la boîte.
    mutating func partir() { retour = true }

    /// Le serveur a bien reçu ces confirmations.
    mutating func confirmer(signaux: Set<Int64>, messages: Set<UUID>) {
        signauxAConfirmer.subtract(signaux)
        messagesAConfirmer.subtract(messages)
    }

    mutating func trier(_ b: Battement, maintenant: Date) -> [EvenementSocial] {
        var evenements: [EvenementSocial] = []
        let nouveaux = b.amis.map(\.ami)
        if nouveaux != amis { evenements.append(.amis(nouveaux)) }

        // Un ami arrive : jamais à notre propre retour (ils étaient déjà là).
        if !retour {
            for ami in nouveaux where ami.estLa {
                guard let avant = amis.first(where: { $0.id == ami.id }), avant.presence == .horsLigne,
                      maintenant.timeIntervalSince(derniereArrivee[ami.id] ?? .distantPast) >= ReglagesReseau.reposAmiConnecte
                else { continue }
                derniereArrivee[ami.id] = maintenant
                evenements.append(.amiConnecte(ami))
            }
        }
        amis = nouveaux

        for demande in b.demandes where demandesVues.insert(demande.id).inserted {
            evenements.append(.demandeAmi(id: demande.id, pseudo: demande.pseudo))
        }
        let finies = demandesVues.subtracting(b.demandes.map(\.id))
        evenements += finies.map { .demandeAmiFinie(id: $0) }
        demandesVues.subtract(finies)   // refusée puis redemandée : on la remontre

        for signal in b.signaux {
            signauxAConfirmer.insert(signal.id)
            if signauxVus.insert(signal.id).inserted, let evenement = Self.evenement(signal) { evenements.append(evenement) }
        }

        let arrives = b.messages.filter { messagesVus.insert($0.id).inserted }.map(\.message)
        messagesAConfirmer.formUnion(b.messages.map(\.id))
        if retour {
            if !arrives.isEmpty { evenements.append(.boiteAuxLettres(arrives)) }
        } else {
            evenements += arrives.map(EvenementSocial.message)
        }
        retour = false
        return evenements
    }

    private static func evenement(_ s: SignalEchange) -> EvenementSocial? {
        let ami = s.de.ami
        switch s.type {
        case "ami": return .nouvelAmi(ami)
        case "stade": return .amiGrandit(ami)
        case "toctoc": return .tocToc(de: ami)
        case "livre": return s.donnees.message.map { .envoi(id: $0, .livre, de: ami) }
        case "lu": return s.donnees.message.map { .envoi(id: $0, .lu, de: ami) }
        case "visite": return s.donnees.visite.map { .demandeVisite(id: $0, de: ami) }
        case "reaction": return s.donnees.reaction.flatMap(ReactionRapide.init(rawValue:)).map { .reaction($0, de: ami) }
        default: return nil
        }
    }
}
