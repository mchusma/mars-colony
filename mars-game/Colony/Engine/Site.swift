import Foundation

/// A real place on Mars. Coordinates and elevations for the first four are the prime Starship candidates in
/// Golombek et al., "SpaceX Starship Landing Sites on Mars", LPSC 2021, abstract 2420.
/// The tile map around each one is generated. Only the site itself is surveyed.
struct Site: Identifiable, Equatable {
    var id: String
    var name: String
    var latitude: Double        // degrees north
    var longitude: Double       // degrees east, 0 to 360
    var elevation: Double       // km against the MOLA datum
    var summary: String
    var tradeoff: String
    var waterGround = "buried ice"
    var oreGround = "iron-rich sand"

    // What the ground does to the rules.
    var iceTiles: Int
    var oreTiles: Int
    var rockPatches: Int
    var water = 1.0             // yield of a well
    var iron = 1.0              // yield of a refinery
    var payload = 1.0           // share of a Starship's load that can be landed
    var hills = 1.0             // relief on the horizon

    /// Average sunlight against a site at 40 degrees, from the cosine of latitude.
    var sunlight: Double { cos(latitude * .pi / 180) / cos(40 * .pi / 180) }
    var coordinates: String {
        String(format: "%.2f°%@  %.2f°E", abs(latitude), latitude < 0 ? "S" : "N", longitude)
    }

    static let all: [Site] = [
        Site(id: "AP-1", name: "Arcadia Planitia", latitude: 39.8, longitude: 202.1, elevation: -3.9,
             summary: "Judged the safest of the candidate Starship sites on Arcadia's smooth ice plains.",
             tradeoff: "Easy building, moderate ice.", iceTiles: 34, oreTiles: 34, rockPatches: 8, hills: 0.35),
        Site(id: "AP-9", name: "Arcadia Glacier", latitude: 40.02, longitude: 203.35, elevation: -3.9,
             summary: "The thickest ice of the Arcadia sites by radar, on ground that may once have flowed like a glacier.",
             tradeoff: "Plenty of ice, rougher ground.", iceTiles: 60, oreTiles: 30, rockPatches: 20, water: 1.25, hills: 0.5),
        Site(id: "EM-16", name: "Erebus Montes", latitude: 39.89, longitude: 192.03, elevation: -3.9,
             summary: "Beside a debris-covered glacier, with the strongest radar return for shallow ice.",
             tradeoff: "The best wells, among hills.", iceTiles: 48, oreTiles: 32, rockPatches: 16, water: 1.4, hills: 1.3),
        Site(id: "PM-1", name: "Phlegra Montes", latitude: 35.23, longitude: 163.95, elevation: -3.2,
             summary: "The lowest latitude of the prime sites, below mountains with ice-rich aprons.",
             tradeoff: "More sunlight, less open ground.", iceTiles: 40, oreTiles: 34, rockPatches: 24, hills: 1.9),
        Site(id: "MER", name: "Meridiani Planum", latitude: -1.95, longitude: 354.47, elevation: -1.4,
             summary: "Where the Opportunity rover found hematite in 2004. Near the equator, with no shallow ice.",
             tradeoff: "Hard. Water is baked out of sulfate rock, and the ground sits above SpaceX's -2 km limit, so Starships land less.",
             waterGround: "hydrated sulfates", oreGround: "hematite",
             iceTiles: 60, oreTiles: 60, rockPatches: 5, water: 0.45, iron: 1.6, payload: 0.75, hills: 0.2),
    ]
    static func named(_ id: String) -> Site { all.first { $0.id == id } ?? all[0] }
}
