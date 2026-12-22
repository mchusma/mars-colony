import Foundation

/// How each Starship from Earth is loaded. Shares add up to 1.
struct Manifest: Codable, Equatable {
    var settlers = 0.3
    var materials = 0.4
    var supplies: Double { max(0, 1 - settlers - materials) }
}

struct Report: Equatable {
    var powerMade = 0.0
    var powerUsed = 0.0
    var housing = 0
    var morale = 0.0            // share of residents served by commons
    var landings = 0.0          // Starships per window
    var tonnes = 0.0            // per window
    var cargo: Double { tonnes / City.tonnesPerSeat }
    var materials = 0.0         // per month
    var research = 0.0          // per month
    var coverage: [Good: Double] = [:]

    var powerRatio: Double { powerUsed == 0 ? 1 : min(1, powerMade / powerUsed) }
    /// The headline number: how much of daily life is made on Mars.
    var independence: Double {
        coverage.isEmpty ? 0 : coverage.values.map { min(1, $0) }.reduce(0, +) / Double(Good.allCases.count)
    }
    var selfSufficient: Bool {
        powerRatio >= 1 && !coverage.isEmpty && coverage.values.allSatisfy { $0 >= 1 }
    }
}

enum BuildError: Error, Equatable {
    case locked(Tech), known, knowledge(Int), blocked, needs(Terrain), materials(Int), maxed, population(Int), lastPad

    var message: String {
        switch self {
        case .locked(let t): "First learn: \(t.info.name)."
        case .known: "Mars already knows this."
        case .knowledge(let n): "Needs \(n.formatted()) more knowledge."
        case .blocked: "Something is already there."
        case .needs(let t): t == .ice ? "This needs water-bearing ground, the pale patches." : "This needs iron-rich ground, the dark patches."
        case .materials(let n): "Needs \(n.formatted()) more materials."
        case .maxed: "Already as large as it gets."
        case .population(let n): "Unlocks at \(n.formatted()) residents."
        case .lastPad: "Keep at least one landing pad."
        }
    }
}

struct City: Codable {
    static let size = 30
    static let window = 26              // months between launch windows
    static let transit = 6              // months between leaving Earth and landing
    static let firstCrewYear = 2038
    static let goal = 1_000_000
    static let tonnesPerSeat = 2.5      // a settler and everything they bring

    let siteID: String
    var site: Site { .named(siteID) }
    private(set) var known: Set<Tech> = []
    private(set) var knowledge = 12.0
    private(set) var terrain: [Terrain]
    private(set) var tiles: [Building?]
    private(set) var month = 0          // 0 is November 2031
    private(set) var population = 0
    private(set) var arrivals = 0
    private(set) var materials = 220.0
    private(set) var supplies = 1_000.0 // one good for one person for one month
    private(set) var morale = 70.0
    private(set) var storm = 0          // months left
    private(set) var quiet: Int?        // months without Earth, once the port is closed
    private(set) var wonYear: Int?
    private(set) var births = 0
    var manifest = Manifest()
    private(set) var launchOpen = false     // the planets have lined up and the fleet is waiting for orders
    private(set) var offers: [Special] = []
    private(set) var fleet: Fleet?          // on its way
    private(set) var landed: Fleet?         // the last one down
    private(set) var flights = 1
    private(set) var freeBuilds = 0
    private(set) var flywheels = 0          // months left
    private(set) var telescope = 0          // months left
    private(set) var goals: Set<String> = []
    private(set) var beyond: [Beyond] = []
    var inbox: [Story] = []
    private(set) var seen: Set<String> = []
    private var growth = 0.0            // fraction of a birth carried between months
    private var dice: Dice

    // MARK: Time

    var year: Int { 2031 + (month + 10) / 12 }
    var starship: Starship { .flying(in: year) }
    var monthOfYear: Int { (month + 10) % 12 }
    var monthsToShip: Int { Self.window - month % Self.window }
    /// The next chance to launch from Earth.
    var monthsToLaunch: Int { let m = (Self.window - Self.transit - month % Self.window + Self.window) % Self.window; return m == 0 ? Self.window : m }

    /// Whether a fleet leaving now would land after people are cleared to fly.
    var crewCanFly: Bool { 2031 + (month + Self.transit + 10) / 12 >= Self.firstCrewYear }

    // MARK: Setup

    init(site: Site = Site.all[0], seed: UInt64 = .random(in: .min ... .max)) {
        siteID = site.id
        dice = Dice(state: seed)
        let n = Self.size
        terrain = Array(repeating: .plain, count: n * n)
        tiles = Array(repeating: nil, count: n * n)
        let c = n / 2

        func blob(_ t: Terrain, _ x: Int, _ y: Int, _ count: Int, _ dice: inout Dice, _ map: inout [Terrain]) {
            var (px, py) = (x, y)
            for _ in 0..<count {
                if (0..<n).contains(px), (0..<n).contains(py), max(abs(px - c), abs(py - c)) > 1 {
                    map[py * n + px] = t
                }
                if Bool.random(using: &dice) { px += Bool.random(using: &dice) ? 1 : -1 }
                else { py += Bool.random(using: &dice) ? 1 : -1 }
                px = min(max(px, x - 3), x + 3)
                py = min(max(py, y - 3), y + 3)
            }
        }
        for _ in 0..<site.rockPatches {
            blob(.rock, .random(in: 0..<n, using: &dice), .random(in: 0..<n, using: &dice), 7, &dice, &terrain)
        }
        // Drawn after the rock so there is always ice and ore within reach of the first Starship.
        blob(.ice, c - 5, c + 2, site.iceTiles, &dice, &terrain)
        blob(.ore, c + 5, c - 2, site.oreTiles, &dice, &terrain)
        blob(.ice, 5, 5, site.iceTiles, &dice, &terrain)
        blob(.ore, n - 6, n - 6, site.oreTiles, &dice, &terrain)

        tiles[c * n + c] = Building(kind: .pad)
        reconnect()
        tellStories()
    }

    static func neighbors(_ i: Int) -> [Int] {
        let (x, y) = (i % size, i / size)
        var out: [Int] = []
        if x > 0 { out.append(i - 1) }
        if x < size - 1 { out.append(i + 1) }
        if y > 0 { out.append(i - size) }
        if y < size - 1 { out.append(i + size) }
        return out
    }

    // MARK: Building

    func check(_ kind: Kind, at i: Int) -> BuildError? {
        if let t = kind.tech, !known.contains(t) { return .locked(t) }
        if tiles[i] != nil || (terrain[i] == .rock && kind != .corridor) { return .blocked }
        if let t = kind.requiredTerrain, terrain[i] != t { return .needs(t) }
        return shortfall(price(kind, at: i))
    }

    /// Corridors can tunnel through rock, at a price.
    func price(_ kind: Kind, at i: Int) -> Int { terrain[i] == .rock ? 10 : freeBuilds > 0 && kind != .corridor ? 0 : discounted(kind.cost) }

    func upgradePrice(_ b: Building) -> Int? { b.upgradeCost.map(discounted) }

    private func discounted(_ cost: Int) -> Int {
        known.contains(.robots) ? max(1, Int(Double(cost) * 0.85)) : cost
    }

    mutating func build(_ kind: Kind, at i: Int) throws {
        if let e = check(kind, at: i) { throw e }
        materials -= Double(price(kind, at: i))
        if kind != .corridor, freeBuilds > 0 { freeBuilds -= 1 }
        tiles[i] = Building(kind: kind)
        reconnect()
    }

    func checkUpgrade(at i: Int) -> BuildError? {
        guard let b = tiles[i], let cost = upgradePrice(b) else { return .maxed }
        if let t = Tier.tech[b.tier + 1], !known.contains(t) { return .locked(t) }
        let need = Tier.population[b.tier + 1]
        return population < need ? .population(need) : shortfall(cost)
    }

    mutating func upgrade(at i: Int) throws {
        if let e = checkUpgrade(at: i) { throw e }
        materials -= Double(upgradePrice(tiles[i]!)!)
        tiles[i]!.tier += 1
    }

    mutating func demolish(at i: Int) throws {
        guard let b = tiles[i] else { return }
        if b.kind == .pad, tiles.filter({ $0?.kind == .pad }).count == 1 { throw BuildError.lastPad }
        materials += Double(b.kind.cost) * Tier.cost[b.tier] / 2
        tiles[i] = nil
        reconnect()
    }

    private func shortfall(_ cost: Int) -> BuildError? {
        materials >= Double(cost) ? nil : .materials(Int((Double(cost) - materials).rounded(.up)))
    }

    /// Flood fill along corridors from every pad. Buildings switch on when they touch the network.
    private mutating func reconnect() {
        var reached = Set<Int>()
        var queue = tiles.indices.filter { tiles[$0]?.kind == .pad }
        reached.formUnion(queue)
        while let i = queue.popLast() {
            for j in Self.neighbors(i) where !reached.contains(j) && tiles[j] != nil {
                // A pad's direct neighbors are plugged straight in; past that, only corridors carry on.
                reached.insert(j)
                if tiles[j]!.kind == .corridor { queue.append(j) }
            }
        }
        for i in tiles.indices where tiles[i] != nil { tiles[i]!.online = reached.contains(i) }
    }

    // MARK: Reading the colony

    var report: Report {
        var r = Report()
        let live = tiles.indices.compactMap { i in tiles[i].flatMap { $0.online ? (i, $0) : nil } }
        for (_, b) in live {
            if b.power > 0 { r.powerMade += powerMade(b) }
            else { r.powerUsed -= b.power }
        }
        let ratio = r.powerRatio
        var made: [Good: Double] = [:]
        var commons = 0.0
        for (i, b) in live {
            let output = output(b) * neighborly(b.kind, at: i)
            switch b.kind {
            case .habitat: r.housing += Int(output)
            case .pad: r.landings += output
            case .refinery: r.materials += output * max(ratio, 0.5) // kept running first, so a blackout can be repaired
            case .commons: commons += output * ratio
            default: if let g = b.kind.good { made[g, default: 0] += output * ratio }
            }
        }
        r.tonnes = r.landings * starship.tonnes * site.payload
        let labs = live.filter { $0.1.kind == .lab }.map { Tier.research[$0.1.tier] * neighborly(.lab, at: $0.0) }.sorted(by: >).prefix(6)
        r.research = 1 + 1.2 * log10(1 + Double(population)) + labs.reduce(0, +) * ratio * (telescope > 0 ? 1.5 : 1)
        if population > 0 {
            for g in Good.allCases { r.coverage[g] = made[g, default: 0] / Double(population) }
            r.morale = min(1, commons / Double(population))
        }
        return r
    }

    /// Output after the site and everything Mars has learned.
    func output(_ b: Building) -> Double {
        var x = b.output
        func bonus(_ t: Tech) { if known.contains(t) { x *= 1.5 } }
        switch b.kind {
        case .well: x *= site.water; bonus(.recycling)
        case .airplant: bonus(.recycling)
        case .greenhouse: bonus(.nitrogen)
        case .workshop: bonus(.machines)
        case .refinery: x *= site.iron
        case .pad: bonus(.propellant)
        default: break
        }
        return x
    }

    /// Good neighbors: 15% for each friendly building next door, counting corners.
    func neighborly(_ kind: Kind, at i: Int) -> Double {
        guard let friend = kind.friend else { return 1 }
        let (x, y) = (i % Self.size, i / Self.size)
        var n = 0
        for dy in -1...1 { for dx in -1...1 where (dx, dy) != (0, 0) {
            let (a, b) = (x + dx, y + dy)
            if (0..<Self.size).contains(a), (0..<Self.size).contains(b), tiles[b * Self.size + a]?.kind == friend { n += 1 }
        } }
        return 1 + 0.15 * Double(min(3, n))
    }

    func powerMade(_ b: Building) -> Double {
        guard b.kind == .solar else { return max(0, b.power) }
        let dust = storm == 0 || flywheels > 0 ? 1 : known.contains(.storage) ? 0.675 : 0.35
        return b.power * site.sunlight * dust * (known.contains(.glass) ? 1.5 : 1)
    }

    /// Every global dust storm on record came in the half of the Martian year around its closest pass to the Sun.
    /// November 2031 falls about 16 months into a 22.6 month Martian year.
    var isDustSeason: Bool { (Double(month) + 16).truncatingRemainder(dividingBy: 22.57) > 12.2 }

    // MARK: Learning

    func checkLearn(_ t: Tech) -> BuildError? {
        if known.contains(t) { return .known }
        if let missing = t.info.needs.first(where: { !known.contains($0) }) { return .locked(missing) }
        let gap = Double(t.info.cost) - knowledge
        return gap > 0 ? .knowledge(Int(gap.rounded(.up))) : nil
    }

    mutating func learn(_ t: Tech) throws {
        if let e = checkLearn(t) { throw e }
        knowledge -= Double(t.info.cost)
        known.insert(t)
    }

    /// Supplies used each month to cover what Mars does not make.
    func monthlyImports(_ r: Report) -> Double {
        r.coverage.values.reduce(0) { $0 + max(0, 1 - $1) } * Double(population)
    }

    var canClosePort: Bool { quiet == nil && wonYear == nil && population >= Self.goal && report.selfSufficient }

    // MARK: The clock

    mutating func tick() {
        month += 1
        flywheels = max(0, flywheels - 1)
        telescope = max(0, telescope - 1)
        if storm > 0 { storm -= 1 }
        else if year >= 2036, isDustSeason, quiet == nil, Int.random(in: 0..<30, using: &dice) == 0 {
            storm = .random(in: 3...5, using: &dice)
        }

        let r = report
        materials += r.materials
        knowledge += r.research
        let need = monthlyImports(r)
        let short = need > supplies
        supplies = max(0, supplies - need)

        var target = 55 + 30 * r.morale
        if short { target -= 50 }
        if r.powerRatio < 1 { target -= 20 }
        if population <= r.housing { target += 10 }
        morale += (min(100, max(0, target)) - morale) * 0.1

        // Nobody is trapped. Unhappy or unsupplied people go home on the returning Starships.
        if population > r.housing { leave(population - r.housing) }
        if population > 0, short || morale < 30 { leave(max(1, population / 50)) }

        if known.contains(.childhood), population >= 100, population < r.housing, morale >= 45 {
            growth += Double(population) * 0.0015 * morale / 80
            let n = min(Int(growth), r.housing - population)
            growth -= Double(Int(growth))
            population += n
            births += n
        }

        if wonYear != nil {
            // Mars has proved it. The clock keeps running for anyone who wants to keep building.
        } else if let q = quiet {
            if population < Self.goal || !report.selfSufficient {
                quiet = nil
                inbox.append(.portReopened)
            } else {
                quiet = q + 1
                if q + 1 >= Self.window { wonYear = year }
            }
        } else if month % Self.window == 0 {
            if launchOpen || fleet == nil { launch(special: nil) }      // nobody gave orders, so it flew as planned
            land()
        } else if month % Self.window == Self.window - Self.transit {
            openWindow()
        }
        if wonYear != nil, month % Self.window == Self.window - Self.transit, beyond.count < Beyond.allCases.count { launchOpen = true }
        reachGoals()
        tellStories()
    }

    private mutating func leave(_ n: Int) { population = max(0, population - n) }

    // MARK: Launch windows

    private mutating func openWindow() {
        launchOpen = true
        var deck = Special.allCases.filter { ($0 != .village || population < 400) && ($0 != .families || year >= Self.firstCrewYear) && ($0 != .orchestra || population > 0) }
        deck.shuffle(using: &dice)
        offers = Array(deck.prefix(3))
    }

    /// Sends the fleet from Earth. It lands `transit` months after the window opens.
    mutating func launch(special: Special?) {
        let r = report
        flights += 1
        fleet = Fleet(number: flights, version: starship, ships: r.landings, tonnes: r.tonnes, manifest: manifest, special: special)
        launchOpen = false
        offers = []
    }

    private mutating func land() {
        guard let f = fleet else { return }
        let cargo = f.tonnes / Self.tonnesPerSeat, m = f.manifest
        var seats = 0
        if year >= Self.firstCrewYear, morale >= 40 {
            seats = max(0, min(Int(cargo * m.settlers * (f.special == .families ? 1.5 : 1)), report.housing - population))
        }
        // Empty seats fly as supplies.
        let supplyUnits = cargo * (m.settlers + m.supplies) - Double(seats)
        materials += cargo * m.materials * 5
        supplies += max(0, supplyUnits) * 100
        population += seats
        arrivals += seats
        switch f.special {
        case .scholars: knowledge += report.research * 12
        case .orchestra: morale = min(100, morale + 25)
        case .machines: materials += cargo * 2.5
        case .village: freeBuilds += 4
        case .seeds: supplies += cargo * 100
        case .flywheels: flywheels = Self.window
        case .telescope: telescope = Self.window
        case .families, nil: break
        }
        landed = f
        fleet = nil
    }

    // MARK: Beyond

    var nextBeyond: Beyond? { Beyond.allCases.first { !beyond.contains($0) } }

    /// After independence the ships leave from Mars.
    mutating func reachBeyond(_ go: Bool) {
        launchOpen = false
        guard go, wonYear != nil, let b = nextBeyond, materials >= b.cost else { return }
        materials -= b.cost
        beyond.append(b)
        inbox.append(Story(id: "beyond-\(b.rawValue)", title: "Bound for \(b.name)", body: b.pitch))
    }

    // MARK: Goals

    var openGoals: [Goal] { Array(Goal.all.lazy.filter { !goals.contains($0.id) }.prefix(3)) }

    private(set) var justReached: [String] = []

    private mutating func reachGoals() {
        justReached = []
        let r = report
        for g in openGoals where g.progress(self, r) >= 1 {
            goals.insert(g.id)
            knowledge += Double(g.reward)
            justReached.append(g.id)
        }
    }

    mutating func closePort() { if canClosePort { quiet = 0 } }

    // MARK: Stories

    private mutating func tellStories() {
        for s in Story.timeline where !seen.contains(s.id) && s.isDue(self) {
            seen.insert(s.id)
            inbox.append(s.story)
        }
    }

    mutating func choose(_ c: Story.Choice) {
        morale = min(100, max(0, morale + c.morale))
        materials = max(0, materials + c.materials * Double(max(population, 20)))
    }

    /// One sentence from whoever is most worried.
    var advice: String {
        let r = report
        func has(_ k: Kind) -> Bool { tiles.contains { $0?.kind == k } }
        if wonYear != nil { return "Mars stands on its own. Stay as long as you like." }
        if let q = quiet { return "The port is closed. \(Self.window - q) months to prove Mars can stand alone." }
        if canClosePort { return "Everything here is made here. Close the port when you are ready." }
        if tiles.contains(where: { $0 != nil && !$0!.online }) { return "Some buildings are cut off. Run a corridor to them from a landing pad." }
        if !has(.solar) { return "Start with a solar field beside the landing pad." }
        if r.powerRatio < 1 { return storm > 0 ? "Dust storm. Solar is down to a third and everything is running slow." : "Not enough power. Everything is running slow." }
        if let t = Tech.allCases.first(where: { checkLearn($0) == nil }) { return "You can learn something new: \(t.info.name)." }
        if !has(.refinery) { return "Run a corridor to the dark ground and build a refinery on the \(site.oreGround)." }
        if !has(.well) { return "Run a corridor to the pale ground and sink a well into the \(site.waterGround)." }
        if !has(.airplant), known.contains(.oxygen) { return "Build an air plant. The sky is full of oxygen, once you split it." }
        if !has(.lab) { return "A lab will teach Mars faster than waiting on Earth." }
        if !has(.greenhouse) { return "The first crew will want something green." }
        if !has(.habitat) { return "The first crew lands in 2038. They need somewhere to sleep." }
        if population == 0 { return year < Self.firstCrewYear ? "Robots only until 2038. Get the shelters ready." : "Beds are ready. Settlers come with the next Starship." }
        let need = monthlyImports(r)
        if need > 0, supplies / need < Double(min(monthsToShip, 12)) { return "Earth supplies run out in \(Int(supplies / need)) months. Send more, or make more here." }
        if morale < 45 { return "People are thinking about going home. Build a commons." }
        if population >= r.housing * 9 / 10 { return "The beds are full. Build or upgrade habitats." }
        if let g = Good.allCases.first(where: { g in
            r.coverage[g]! < 1 && Kind.allCases.contains { $0.good == g && ($0.tech.map(known.contains) ?? true) }
        }) {
            return "\(g.name): \(Int(r.coverage[g]! * 100))% made on Mars. The rest is flown in."
        }
        if r.morale < 1 { return "Another commons would give people a reason to stay." }
        return "The colony is steady. Room to grow."
    }
}
