//
//  PokeMacApp.swift
//  PokeMac
//
//  Created by Sanjai on 11/12/2026.
//

import SwiftUI

@main
struct PokeMacApp: App {
    // Capteurs de B. En attendant le cerveau de A, les événements vont dans la console.
    private let capteurs = CentraleCapteurs(emettre: JournalConsole.afficher)

    init() {
        capteurs.demarrer()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
