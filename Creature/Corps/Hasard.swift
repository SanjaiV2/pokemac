/// Générateur de hasard qu'on peut « graine-r » : en test, on rejoue toujours la même suite.
struct Hasard: RandomNumberGenerator, Sendable {
    private var etat: UInt64

    init(graine: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        etat = graine
    }

    // SplitMix64 : simple, rapide, suffisant pour des animations.
    mutating func next() -> UInt64 {
        etat &+= 0x9E37_79B9_7F4A_7C15
        var z = etat
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Vrai avec une probabilité donnée (0 à 1).
    mutating func chance(_ probabilite: Double) -> Bool {
        Double.random(in: 0..<1, using: &self) < probabilite
    }

    mutating func entre(_ min: Double, _ max: Double) -> Double {
        Double.random(in: min...max, using: &self)
    }
}
