// swift-tools-version: 6.0
// Sert seulement à lancer les tests de la logique de la créature (Swift pur, sans écran) :
//     swift test
// L'app elle-même se compile avec le projet Xcode PokeMac/PokeMac.xcodeproj.
import PackageDescription

let package = Package(
    name: "PokeMacTests",
    platforms: [.macOS(.v14)],
    targets: [
        .testTarget(
            name: "LogiqueCreatureTests",
            path: ".",
            sources: [
                "Tests",
                "Commun",
                "Creature/Monde/CarteMonde.swift",
                "Creature/Corps/MoteurPhysique.swift",
                "Creature/Corps/Comportement.swift",
                "Creature/Corps/Hasard.swift",
                "Creature/Corps/CoinsSecrets.swift",
                "Creature/Scene/DetecteurGestes.swift",
                "Creature/Cerveau",
                "Creature/Accueil/ProfilCreature.swift",
                "Creature/Accueil/StockageProvisoire.swift",
            ]
        ),
    ]
)
