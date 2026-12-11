//
//  PokeMacApp.swift
//  PokeMac
//
//  Created by Sanjai on 11/12/2026.
//

import SwiftUI

@main
struct PokeMacApp: App {
    // Systèmes de B. En attendant le cerveau de A, les événements vont dans la console
    // et dans la mémoire locale.
    private let capteurs: CentraleCapteurs
    private let memoire: Memoire?

    init() {
        let memoire: Memoire?
        do { memoire = try Memoire() } catch {
            print("[Mémoire] ouverture impossible : \(error)")
            memoire = nil
        }
        self.memoire = memoire
        capteurs = CentraleCapteurs { evenement in
            JournalConsole.afficher(evenement)
            memoire?.recevoir(evenement)
        }
        capteurs.demarrer()
        memoire?.demarrer()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
