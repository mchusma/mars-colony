import Foundation

/// A public room built over a junction. The corridor underneath keeps working.
/// Neighbors supply the construction crews. Once open, only the connection matters.
enum Landmark: String, Codable, CaseIterable, Identifiable {
    case lookout, kitchen, grove, observatory, carousel, beacon
    var id: String { rawValue }

    struct Plan {
        let name: String
        let symbol: String
        let neighbors: [Kind]
        let residents: Int
        let cost: Int
        let memory: String

        var recipe: String { neighbors.map(\.name).joined(separator: " + ") }
    }

    var plan: Plan {
        switch self {
        case .lookout:
            Plan(name: "Arrival deck", symbol: "binoculars.fill", neighbors: [.pad, .solar], residents: 0, cost: 8,
                 memory: "The rover sent a panorama. A row of empty seats faces the pad.")
        case .kitchen:
            Plan(name: "Night market", symbol: "storefront.fill", neighbors: [.habitat, .greenhouse], residents: 1, cost: 30,
                 memory: "Radishes three ways. The first seed packet hangs beside the till.")
        case .grove:
            Plan(name: "Rain garden", symbol: "cloud.rain.fill", neighbors: [.greenhouse, .airplant], residents: 60, cost: 180,
                 memory: "Sprinklers at four. A crowd at five to four, just for the smell.")
        case .observatory:
            Plan(name: "Public telescope", symbol: "moon.stars.fill", neighbors: [.lab, .workshop], residents: 1_200, cost: 1_800,
                 memory: "Kids point it at Earth to see who left the lights on.")
        case .carousel:
            Plan(name: "Orbit fair", symbol: "ferriswheel", neighbors: [.commons, .habitat], residents: 20_000, cost: 14_000,
                 memory: "Every cabin has a moon’s name. The queue for Deimos circles the block.")
        case .beacon:
            Plan(name: "The blue thread", symbol: "sparkles", neighbors: [.fab, .pad], residents: 1_000_000, cost: 120_000,
                 memory: "The port lights trace the scarf from the first ship.")
        }
    }
}

extension City {
    func location(of place: Landmark) -> Int? { tiles.firstIndex { $0?.landmark == place } }

    /// Buildings only change when the player edits the map. Cache the sites
    /// independently of the population and materials that unlock each plan.
    var availableSites: [Landmark: Int] {
        var sites: [Landmark: Int] = [:]
        let built = Set(tiles.compactMap { $0?.landmark })
        let plans = Landmark.allCases.filter { !built.contains($0) }.map { ($0, $0.plan.neighbors) }
        for i in tiles.indices where tiles[i]?.kind == .corridor {
            for (place, needs) in plans where sites[place] == nil && supports(needs, at: i) {
                sites[place] = i
            }
            if sites.count == plans.count { break }
        }
        return sites
    }

    func supports(_ place: Landmark, at i: Int) -> Bool {
        supports(place.plan.neighbors, at: i)
    }

    private func supports(_ needs: [Kind], at i: Int) -> Bool {
        guard let b = tiles[i], b.kind == .corridor, b.online, b.landmark == nil, terrain[i] != .rock else { return false }
        return needs.allSatisfy { countNearby($0, at: i, onlineOnly: true) > 0 }
    }

    /// Include corners, but never wrap around a map edge.
    func countNearby(_ kind: Kind, at i: Int, onlineOnly: Bool) -> Int {
        let n = Self.size, x = i % n, y = i / n
        var count = 0
        for row in max(0, y - 1)...min(n - 1, y + 1) {
            for col in max(0, x - 1)...min(n - 1, x + 1) {
                let j = row * n + col
                if j != i, let b = tiles[j], b.kind == kind, !onlineOnly || b.online { count += 1 }
            }
        }
        return count
    }

    func connected(at i: Int) -> Bool {
        Self.neighbors(i).contains { j in
            guard let b = tiles[j] else { return false }
            return b.online && (b.kind == .pad || b.kind == .corridor)
        }
    }

    /// An orthogonal stroke stays connected even when a swipe skips several tiles.
    static func path(from start: Int, to end: Int) -> [Int] {
        var i = start, path: [Int] = []
        let dx = end % size - start % size, dy = end / size - start / size
        var x = 0, y = 0
        while i != end {
            if (2 * x + 1) * abs(dy) < (2 * y + 1) * abs(dx) {
                i += dx.signum()
                x += 1
            } else {
                i += dy.signum() * size
                y += 1
            }
            path.append(i)
        }
        return path
    }
}
