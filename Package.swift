// swift-tools-version: 6.2
// Sert seulement à lancer les tests de la logique de la créature (Swift pur, sans écran) :
//     swift test
// L'app elle-même se compile avec le projet Xcode PokeMac/PokeMac.xcodeproj.
import PackageDescription

let package = Package(
    name: "PokeMacTests",
    platforms: [.macOS(.v14)],
    targets: [
        // Outil du dessinateur : nettoie les planches Gemini (swift run nettoyer-images).
        .target(name: "NettoyageImages", path: "Outils/NettoyageImages/Logique"),
        .executableTarget(
            name: "nettoyer-images",
            dependencies: ["NettoyageImages"],
            path: "Outils/NettoyageImages/Commande"
        ),
        // Génère les planches avec l'API Gemini (swift run generer-images), clé dans .env.
        .target(name: "GenerationImages", path: "Outils/GenerationImages/Logique"),
        .executableTarget(
            name: "generer-images",
            dependencies: ["GenerationImages"],
            path: "Outils/GenerationImages/Commande"
        ),
        .testTarget(
            name: "LogiqueCreatureTests",
            dependencies: ["NettoyageImages", "GenerationImages"],
            path: ".",
            // Données lues par l'app depuis son bundle ; les tests les lisent directement.
            exclude: ["Systeme/Capteurs/TableApps.json", "Reseau/Serveur.json"],
            sources: [
                "Tests",
                "Commun",
                "Creature/Monde/CarteMonde.swift",
                "Creature/Corps/MoteurPhysique.swift",
                "Creature/Corps/Comportement.swift",
                "Creature/Corps/Hasard.swift",
                "Creature/Corps/CoinsSecrets.swift",
                "Creature/Corps/Pose.swift",
                "Creature/Corps/ChuteEvitee.swift",
                "Creature/Corps/AnimationAttente.swift",
                "Creature/Corps/ActiviteDessinee.swift",
                "Creature/Corps/Planche.swift",
                "Creature/Corps/Dessin.swift",
                "Creature/Corps/TenueDessinee.swift",
                "Creature/Scene/Cadence.swift",
                "Creature/Scene/DetecteurGestes.swift",
                "Creature/Cerveau",
                "Creature/Accueil/ProfilCreature.swift",
                "Creature/Accueil/StockageProvisoire.swift",
                "Systeme",
                "Reseau",
                "Creature/Visites/Logique",
            ],
            // Comme le projet Xcode : tout est isolé sur le fil principal par défaut.
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
    ]
)
