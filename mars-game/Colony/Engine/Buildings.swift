import Foundation

enum Terrain: String, Codable { case plain, rock, ice, ore }

/// Everything a resident needs. Whatever Mars cannot make comes out of Earth supplies.
enum Good: String, Codable, CaseIterable {
    case water, air, food, parts, medicine, electronics
    var name: String { rawValue.capitalized }
}

enum Kind: String, Codable, CaseIterable {
    case corridor, solar, well, lab, habitat, refinery, airplant, greenhouse, pad
    case commons, reactor, workshop, clinic, fab

    var name: String {
        switch self {
        case .corridor: "Corridor"
        case .habitat: "Habitat"
        case .solar: "Solar field"
        case .well: "Ice well"
        case .greenhouse: "Greenhouse"
        case .refinery: "Refinery"
        case .pad: "Landing pad"
        case .commons: "Commons"
        case .clinic: "Clinic"
        case .reactor: "Reactor"
        case .workshop: "Workshop"
        case .fab: "Chip fab"
        case .airplant: "Air plant"
        case .lab: "Lab"
        }
    }

    var blurb: String {
        switch self {
        case .corridor: "Buildings work only when they touch a corridor that leads to a landing pad."
        case .habitat: "Homes under a blanket of soil."
        case .solar: "Cheap power. Dust storms cut it to a third."
        case .well: "Brings up water. Must sit on water-bearing ground, the pale patches."
        case .greenhouse: "Food, and the only room that smells like rain."
        case .refinery: "Smelts iron into building materials. Must sit on iron-rich ground, the dark patches."
        case .pad: "Each pad lands Starships every window. Bigger pads land more of them."
        case .commons: "Theater, badminton, a public bath. Keeps people from going home."
        case .clinic: "Makes medicine on Mars."
        case .reactor: "Steady power that ignores the weather."
        case .workshop: "Seals, pipes and tools without opening a crate from Earth."
        case .airplant: "Pulls oxygen and nitrogen out of the thin air."
        case .lab: "Adds to what Mars knows. The six largest count."
        case .fab: "Electronics. The last thing Mars still orders from home."
        }
    }

    var symbol: String {
        switch self {
        case .corridor: "point.topleft.down.to.point.bottomright.curvepath"
        case .habitat: "house.fill"
        case .solar: "sun.max.fill"
        case .well: "drop.fill"
        case .greenhouse: "leaf.fill"
        case .refinery: "hammer.fill"
        case .pad: "airplane.arrival"
        case .commons: "theatermasks.fill"
        case .clinic: "cross.case.fill"
        case .reactor: "atom"
        case .workshop: "wrench.and.screwdriver.fill"
        case .fab: "cpu.fill"
        case .airplant: "wind"
        case .lab: "flask.fill"
        }
    }

    /// Standing beside one of these adds 15%, up to three times.
    var friend: Kind? {
        switch self {
        case .habitat: .commons
        case .greenhouse: .well
        case .airplant: .well
        case .well: .airplant
        case .lab: .lab
        case .workshop: .refinery
        case .refinery: .workshop
        case .clinic: .habitat
        case .commons: .greenhouse
        case .fab: .lab
        case .corridor, .solar, .reactor, .pad: nil
        }
    }

    /// What Mars has to learn first.
    var tech: Tech? {
        switch self {
        case .refinery: .iron
        case .airplant: .oxygen
        case .greenhouse: .soil
        case .commons: .commons
        case .reactor: .fission
        case .workshop: .plastics
        case .clinic: .medicine
        case .fab: .chips
        case .corridor, .habitat, .solar, .well, .lab, .pad: nil
        }
    }

    var cost: Int {
        switch self {
        case .corridor: 1
        case .solar: 12
        case .well, .airplant, .lab: 15
        case .habitat, .greenhouse, .commons: 20
        case .refinery: 30
        case .clinic: 35
        case .workshop: 40
        case .pad: 60
        case .fab: 90
        case .reactor: 120
        }
    }

    /// Power made (positive) or used (negative) at tier 1.
    var power: Double {
        switch self {
        case .corridor: 0
        case .solar: 8
        case .reactor: 40
        case .habitat, .commons, .pad: -1
        case .well, .clinic, .airplant, .lab: -2
        case .greenhouse, .workshop: -3
        case .refinery: -4
        case .fab: -6
        }
    }

    /// Tier 1 output: people housed or supplied, monthly materials, or landings per window.
    var output: Double {
        switch self {
        case .corridor, .solar, .reactor, .lab: 0
        case .pad: 1
        case .refinery: 5
        case .habitat: 10
        case .greenhouse: 30
        case .well, .airplant, .workshop, .commons: 60
        case .clinic, .fab: 80
        }
    }

    var good: Good? {
        switch self {
        case .well: .water
        case .airplant: .air
        case .greenhouse: .food
        case .workshop: .parts
        case .clinic: .medicine
        case .fab: .electronics
        default: nil
        }
    }

    var requiredTerrain: Terrain? {
        switch self {
        case .well: .ice
        case .refinery: .ore
        default: nil
        }
    }
}

/// The fleet. V3 and V4 payloads are SpaceX's stated targets to orbit with a reusable booster. The game assumes
/// refueling carries the same load to Mars. The 18 meter Starship is an idea Musk floated in 2019; its payload
/// here is V4 scaled by the wider cross-section. The years are the game's own.
enum Starship: String, Codable, CaseIterable {
    case v3 = "Starship V3", v4 = "Starship V4", wide = "Starship 18m"

    var firstYear: Int { [.v3: 2031, .v4: 2034, .wide: 2060][self]! }
    var tonnes: Double { [.v3: 100, .v4: 200, .wide: 800][self]! }
    var note: String {
        switch self {
        case .v3: "9 m wide, 100 tonnes"
        case .v4: "Longer, with nine engines, 200 tonnes"
        case .wide: "Twice as wide, 800 tonnes"
        }
    }
    static func flying(in year: Int) -> Starship { allCases.last { $0.firstYear <= year } ?? .v3 }
}

/// Outpost, town, district, city. Each step up covers far more people on the same tile.
enum Tier {
    static let names = ["Outpost", "Town", "District", "City"]
    static let scale: [Double] = [1, 12, 150, 2000]
    static let cost: [Double] = [1, 8, 90, 1100]
    /// Starships a pad can turn around in one launch window.
    static let landings: [Double] = [1, 6, 40, 250]
    static let tech: [Tech?] = [nil, .concrete, .steel, .machines]
    static let research: [Double] = [1, 2, 4, 7]
    static let population = [0, 60, 1_200, 20_000]
}

struct Building: Codable, Equatable {
    var kind: Kind
    var tier = 0
    var online = false
    var landmark: Landmark?

    var scale: Double { Tier.scale[tier] }
    var output: Double { kind == .pad ? Tier.landings[tier] : kind.output * scale }
    var power: Double { kind.power * scale }
    var upgradeCost: Int? {
        guard kind != .corridor, tier + 1 < Tier.scale.count else { return nil }
        return Int(Double(kind.cost) * Tier.cost[tier + 1])
    }
}

/// SplitMix64, so a saved colony replays the same way.
struct Dice: Codable, RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
