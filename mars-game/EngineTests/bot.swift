#if canImport(ColonyEngine)
@testable import ColonyEngine
#endif

/// A plain, sensible player. If this can finish, a person can.
struct Bot {
    var city: City
    var log: [(year: Int, population: Int)] = []

    init(seed: UInt64, site: Site = Site.all[0]) {
        city = City(site: site, seed: seed)
    }

    // Corridors on every third row, joined by one spine through the pad.
    private func isStreet(_ i: Int) -> Bool {
        let c = City.size / 2, x = i % City.size, y = i / City.size
        return x == c || (y - c) % 3 == 0
    }

    private func distance(_ i: Int) -> Int {
        let c = City.size / 2
        return abs(i % City.size - c) + abs(i / City.size - c)
    }

    /// Every empty street tile the network can grow into, with the tile it grows from.
    private func reach() -> [Int: Int] {
        var from: [Int: Int] = [:]
        var queue = city.tiles.indices.filter {
            guard let b = city.tiles[$0], b.online else { return false }
            return b.kind == .pad || b.kind == .corridor
        }
        for i in queue { from[i] = i }
        var head = 0
        while head < queue.count {
            let i = queue[head]
            head += 1
            for j in City.neighbors(i) where from[j] == nil && city.tiles[j] == nil && isStreet(j) {
                from[j] = i
                queue.append(j)
            }
        }
        return from
    }

    @discardableResult
    mutating func add(_ kind: Kind) -> Bool {
        if let t = kind.tech, !city.known.contains(t) { return false }
        // Prefer growing what exists over spreading out.
        let mine = city.tiles.indices.filter { city.tiles[$0]?.kind == kind }.sorted { city.tiles[$0]!.tier < city.tiles[$1]!.tier }
        if let i = mine.first, let b = city.tiles[i], b.upgradeCost != nil, city.population >= Tier.population[b.tier + 1],
           Tier.tech[b.tier + 1].map(city.known.contains) ?? true {
            return (try? city.upgrade(at: i)) != nil
        }
        let spots = city.tiles.indices.filter {
            city.tiles[$0] == nil && !isStreet($0) && city.terrain[$0] == (kind.requiredTerrain ?? .plain)
        }.sorted { distance($0) < distance($1) }
        let from = reach()
        for i in spots {
            guard var at = City.neighbors(i).first(where: { from[$0] != nil }) else { continue }
            var path: [Int] = []
            while city.tiles[at] == nil { path.append(at); at = from[at]! }
            guard city.materials >= Double(path.reduce(kind.cost) { $0 + city.price(.corridor, at: $1) }) else { return false }
            for p in path.reversed() { try? city.build(.corridor, at: p) }
            return (try? city.build(kind, at: i)) != nil
        }
        return false
    }

    mutating func act() {
        while let t = Tech.allCases.filter({ city.checkLearn($0) == nil }).min(by: { $0.info.cost < $1.info.cost }) { try? city.learn(t) }
        for _ in 0..<12 {
            let r = city.report
            let people = Double(max(city.population, 10))
            func made(_ k: Kind) -> Double { city.tiles.compactMap { $0 }.filter { $0.kind == k }.map(city.output).reduce(0, +) }
            var wants: [Kind] = []
            if r.powerMade < r.powerUsed * 1.25 + 4 * Tier.scale[tier] { wants.append(city.known.contains(.fission) && city.population > 100 ? .reactor : .solar) }
            if made(.refinery) < people * 0.035 { wants.append(.refinery) }
            if made(.well) < people * 1.3 { wants.append(.well) }
            if made(.airplant) < people * 1.3 { wants.append(.airplant) }
            if city.tiles.filter({ $0?.kind == .lab }).count < min(6, 1 + city.population / 15) { wants.append(.lab) }
            if made(.greenhouse) < people * 1.3 { wants.append(.greenhouse) }
            if made(.commons) < people { wants.append(.commons) }
            if made(.clinic) < people * 1.2 { wants.append(.clinic) }
            if made(.workshop) < people * 1.2 { wants.append(.workshop) }
            if made(.fab) < people * 1.2 { wants.append(.fab) }
            if r.cargo < people * 0.5 { wants.append(.pad) }
            if Double(r.housing) < people * 1.6, r.housing < 1_150_000 { wants.append(.habitat) }
            if !wants.contains(where: { add($0) }) { return }
        }
    }

    private var tier: Int { Tier.population.lastIndex { city.population >= $0 } ?? 0 }

    mutating func play(until year: Int) {
        while city.year < year, city.wonYear == nil {
            act()
            let r = city.report
            let lack = city.monthlyImports(r) * 26 / 100 / max(1, r.cargo)
            city.manifest.materials = max(0.1, min(0.45, 0.6 - lack))
            city.manifest.settlers = max(0, min(0.6, 0.9 - lack - city.manifest.materials))
            if city.canClosePort { city.closePort() }
            if city.launchOpen { city.launch(special: city.offers.first) }
            city.tick()
            city.inbox.removeAll()
            if city.month % 60 == 0 { log.append((city.year, city.population)) }
        }
    }
}
