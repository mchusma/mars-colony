import Foundation

/// One special load that rides along with a fleet. Three are offered at every window and one flies.
enum Special: String, Codable, CaseIterable, Identifiable {
    case scholars, orchestra, machines, village, seeds, families, flywheels, telescope

    var id: String { rawValue }

    var name: String {
        switch self {
        case .scholars: "A university class"
        case .orchestra: "An orchestra"
        case .machines: "Heavy machinery"
        case .village: "A flat-pack village"
        case .seeds: "The seed vault"
        case .families: "A longer passenger list"
        case .flywheels: "Flywheels"
        case .telescope: "A great telescope"
        }
    }
    var symbol: String {
        switch self {
        case .scholars: "graduationcap.fill"
        case .orchestra: "music.quarternote.3"
        case .machines: "gearshape.2.fill"
        case .village: "house.lodge.fill"
        case .seeds: "leaf.fill"
        case .families: "figure.2.and.child.holdinghands"
        case .flywheels: "bolt.shield.fill"
        case .telescope: "sparkles"
        }
    }
    var effect: String {
        switch self {
        case .scholars: "A year of research, all at once"
        case .orchestra: "+25 morale"
        case .machines: "Adds half a hold of materials"
        case .village: "The next 4 new buildings are free"
        case .seeds: "Adds a full hold of supplies"
        case .families: "Half again as many settlers, if there are beds"
        case .flywheels: "Storms do nothing to solar power for 26 months"
        case .telescope: "Labs work half again as fast for 26 months"
        }
    }
}

/// A fleet between the planets.
struct Fleet: Codable, Equatable {
    var number: Int
    var version: Starship
    var ships: Double
    var tonnes: Double
    var manifest: Manifest
    var special: Special?
}

/// Where Mars sends its own ships once it no longer needs any.
enum Beyond: String, Codable, CaseIterable, Identifiable {
    case phobos, earth, ceres, europa, titan, stars

    var id: String { rawValue }
    var name: String {
        switch self {
        case .phobos: "Phobos"
        case .earth: "Earth"
        case .ceres: "Ceres"
        case .europa: "Europa"
        case .titan: "Titan"
        case .stars: "The nearest star"
        }
    }
    var cost: Double { [200_000, 400_000, 900_000, 1_800_000, 3_600_000, 9_000_000][Self.allCases.firstIndex(of: self)!] }
    var pitch: String {
        switch self {
        case .phobos: "A shipyard on the inner moon, where leaving costs almost nothing. Escape speed there is about 11 meters a second."
        case .earth: "A Starship full of gifts, and an invitation. It is the first thing Mars has ever sent home."
        case .ceres: "Water ice and quiet. A stop on the way to everywhere else."
        case .europa: "There is an ocean under the ice, with more water than Earth has. Somebody should look."
        case .titan: "Air thicker than Earth's, and gravity so low that people could fly by flapping their arms."
        case .stars: "A ship for people who will not arrive, and for the ones who will."
        }
    }
}

/// Short goals that point the way and pay in knowledge.
struct Goal: Identifiable {
    var id: String
    var text: String
    var reward: Int
    var progress: (City, Report) -> Double

    private static func have(_ k: Kind, _ n: Int = 1) -> (City, Report) -> Double {
        { c, _ in Double(c.tiles.filter { $0?.kind == k && $0!.online }.count) / Double(n) }
    }
    private static func people(_ n: Double) -> (City, Report) -> Double { { c, _ in Double(c.population) / n } }
    private static func made(_ g: Good) -> (City, Report) -> Double { { c, r in c.population == 0 ? 0 : r.coverage[g] ?? 0 } }
    private static func learned(_ t: Tech) -> (City, Report) -> Double { { c, _ in c.known.contains(t) ? 1 : 0 } }
    private static func grown(_ tier: Int, _ n: Int) -> (City, Report) -> Double { { c, _ in Double(c.tiles.filter { ($0?.tier ?? 0) >= tier }.count) / Double(n) } }

    static let all: [Goal] = [
        Goal(id: "power", text: "Lay out a solar field", reward: 3, progress: have(.solar)),
        Goal(id: "iron", text: "Smelt the first iron", reward: 4, progress: have(.refinery)),
        Goal(id: "water", text: "Strike water", reward: 4, progress: have(.well)),
        Goal(id: "air", text: "Make something to breathe", reward: 5, progress: have(.airplant)),
        Goal(id: "lab", text: "Open a lab", reward: 5, progress: have(.lab)),
        Goal(id: "beds", text: "Have 10 beds ready", reward: 6, progress: { _, r in Double(r.housing) / 10 }),
        Goal(id: "crew", text: "Welcome the first crew", reward: 10, progress: people(1)),
        Goal(id: "garden", text: "Grow all your own food", reward: 12, progress: made(.food)),
        Goal(id: "breath", text: "Make all your own water and air", reward: 14, progress: { c, r in min(made(.water)(c, r), made(.air)(c, r)) }),
        Goal(id: "party", text: "Open a commons", reward: 14, progress: have(.commons)),
        Goal(id: "sixty", text: "Reach 60 residents", reward: 20, progress: people(60)),
        Goal(id: "town", text: "Grow 5 buildings to town size", reward: 25, progress: grown(1, 5)),
        Goal(id: "atom", text: "Light a reactor", reward: 30, progress: have(.reactor)),
        Goal(id: "tools", text: "Make all your own parts", reward: 45, progress: made(.parts)),
        Goal(id: "clinic", text: "Make all your own medicine", reward: 60, progress: made(.medicine)),
        Goal(id: "born", text: "Celebrate the first birth", reward: 70, progress: { c, _ in Double(c.births) }),
        Goal(id: "thousand", text: "Reach 1,200 residents", reward: 90, progress: people(1_200)),
        Goal(id: "district", text: "Grow 8 buildings to district size", reward: 120, progress: grown(2, 8)),
        Goal(id: "machines", text: "Learn to build machine tools", reward: 150, progress: learned(.machines)),
        Goal(id: "chips", text: "Make all your own electronics", reward: 200, progress: made(.electronics)),
        Goal(id: "twenty", text: "Reach 20,000 residents", reward: 200, progress: people(20_000)),
        Goal(id: "city", text: "Grow 12 buildings to city size", reward: 200, progress: grown(3, 12)),
        Goal(id: "quarter", text: "Reach 250,000 residents", reward: 200, progress: people(250_000)),
        Goal(id: "million", text: "Reach one million residents", reward: 200, progress: people(1_000_000)),
        Goal(id: "alone", text: "Close the port and last 26 months", reward: 0, progress: { c, _ in c.wonYear != nil ? 1 : Double(c.quiet ?? 0) / 26 }),
    ]
}

extension Beyond {
    var sendoff: String {
        switch self {
        case .phobos: "The welders on Phobos switched on their work lights at dusk. From the arrival deck you can just make them out."
        case .earth: "In the crate marked FRAGILE, a set of coffee cups made of red clay. One for every classroom that sent us a letter."
        case .ceres: "The new station wants a name for its first street. The crew sent back a picture of the sign. It reads Mars Avenue."
        case .europa: "The probe carries a microphone. The people who built it have booked the theater for the first sounds from under the ice."
        case .titan: "Folded into the cargo bay are sixteen pairs of wings, in four sizes. The smallest pair is yellow."
        case .stars: "For a few mornings there was a new light in the east. On the last one, half the city took breakfast up to the windows. Downstairs, someone put another loaf in the oven."
        }
    }
}

/// The launch screen and the dock use the same arithmetic. Empty seats carry supplies.
struct Delivery {
    let seats: Int
    let people: Int
    let materials: Double
    let supplies: Double

    init(cargo: Double, manifest m: Manifest, special: Special?, beds: Int, crew: Bool) {
        // Slider steps are decimal fractions. Preserve whole loads at a boundary
        // (e.g. 1,999.9999999999995 supplies should last all 250 months).
        func exact(_ n: Double) -> Double { abs(n - n.rounded()) < 1e-7 ? n.rounded() : n }
        seats = Int(exact(cargo * m.settlers * (special == .families ? 1.5 : 1)))
        people = crew ? max(0, min(seats, beds)) : 0
        materials = exact(cargo * (m.materials * 5 + (special == .machines ? 2.5 : 0)))
        let space = max(0, cargo - cargo * m.materials - Double(people))
        supplies = exact((space + (special == .seeds ? cargo : 0)) * 100)
    }

    /// Assume today's production and population remain steady during the crossing.
    func runway(in city: City, using r: Report) -> Int? {
        let demand = Double(city.population + people)
        let need = Good.allCases.reduce(0.0) { $0 + max(0, demand - r.production[$1, default: 0]) }
        guard need > 0.000001 else { return nil }
        let onHand = max(0, city.supplies - city.monthlyImports(r) * Double(City.transit))
        return Int(min(Double(Int.max / 2), (onHand + supplies) / need))
    }
}
