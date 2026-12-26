import XCTest
@testable import ColonyEngine

final class EngineTests: XCTestCase {
    private let c = City.size / 2
    private var pad: Int { c * City.size + c }

    func testPlainPlayWinsOnEveryMap() {
        for seed in 1...10 as ClosedRange<UInt64> {
            let site = Site.all[Int(seed) % Site.all.count]
            var bot = Bot(seed: seed, site: site)
            bot.play(until: 2160)
            XCTAssertNotNil(bot.city.wonYear, "\(site.id) \(seed) stalled at \(bot.city.population): \(bot.city.advice)")
            XCTAssertGreaterThanOrEqual(bot.city.population, City.goal)
            XCTAssertTrue(bot.city.report.selfSufficient)
        }
    }

    func testNobodyLandsBeforeTheFirstCrewYear() {
        var bot = Bot(seed: 1)
        bot.play(until: City.firstCrewYear)
        XCTAssertEqual(bot.city.arrivals, 0)
        bot.play(until: City.firstCrewYear + 2)
        XCTAssertGreaterThan(bot.city.arrivals, 0)
    }

    func testBuildingsNeedACorridorToThePad() throws {
        var city = City(seed: 1)
        // Past the ring around the pad, which is always clear ground.
        try city.build(.solar, at: pad + City.size + 1)
        XCTAssertFalse(city.tiles[pad + City.size + 1]!.online)
        try city.build(.corridor, at: pad + 1)
        XCTAssertTrue(city.tiles[pad + City.size + 1]!.online)
    }

    func testWellsNeedIce() {
        let city = City(seed: 1)
        XCTAssertEqual(city.check(.well, at: pad + 1), .needs(.ice))
        XCTAssertTrue(city.terrain.contains(.ice) && city.terrain.contains(.ore))
    }

    func testThePortStaysOpenUntilMarsIsReady() {
        var city = City(seed: 1)
        city.closePort()
        XCTAssertNil(city.quiet)
    }

    func testTheLastPadCannotBeDemolished() {
        var city = City(seed: 1)
        XCTAssertThrowsError(try city.demolish(at: pad))
    }

    func testTechNeedsWhatComesBeforeIt() throws {
        var city = City(seed: 1)
        XCTAssertEqual(city.checkLearn(.chips), .locked(.glass))
        XCTAssertEqual(city.check(.greenhouse, at: pad + 1), .locked(.soil))
        try city.learn(.soil)
        XCTAssertNil(city.check(.greenhouse, at: pad + 1))
    }

    func testTheWholeTreeCanBeLearned() {
        var reached: Set<Tech> = []
        for _ in Tech.allCases { for t in Tech.allCases where t.info.needs.allSatisfy(reached.contains) { reached.insert(t) } }
        XCTAssertEqual(reached.count, Tech.allCases.count)
    }

    func testShipsLandSixMonthsAfterTheLaunchIsPlanned() {
        var city = City(seed: 1)
        for _ in 0..<20 { XCTAssertFalse(city.launchOpen); city.tick() }
        XCTAssertTrue(city.launchOpen)
        XCTAssertEqual(city.offers.count, 3)
        city.manifest = Manifest(settlers: 0, materials: 1)
        city.launch(special: .machines)
        let before = city.materials
        for _ in 0..<5 { city.tick() }
        XCTAssertEqual(city.materials, before)
        city.tick()
        XCTAssertEqual(city.materials, before + 40 * 7.5)
        XCTAssertNil(city.fleet)
    }

    func testGoodNeighborsHelp() throws {
        var city = City(seed: 1)
        try city.learn(.soil)
        XCTAssertEqual(city.neighborly(.lab, at: pad + 1), 1)
        try city.build(.lab, at: pad + 2)
        XCTAssertEqual(city.neighborly(.lab, at: pad + 1), 1.15)
        XCTAssertEqual(city.neighborly(.solar, at: pad + 1), 1)
    }

    func testMarsCanGoBeyond() {
        var bot = Bot(seed: 2)
        bot.play(until: 2160)
        for _ in 0..<(26 * 30) where bot.city.beyond.count < Beyond.allCases.count {
            bot.city.tick()
            if bot.city.launchOpen { bot.city.reachBeyond(true) }
        }
        XCTAssertEqual(bot.city.beyond.count, Beyond.allCases.count)
    }

    func testLaterStarshipsCarryMore() {
        XCTAssertEqual(City(seed: 1).report.tonnes, 100)
        XCTAssertEqual(Starship.flying(in: 2034), .v4)
        XCTAssertEqual(Starship.flying(in: 2106), .wide)
    }

    func testSavingKeepsTheFuture() throws {
        var bot = Bot(seed: 4)
        bot.play(until: 2045)
        var a = bot.city
        var b = try JSONDecoder().decode(City.self, from: JSONEncoder().encode(a))
        for _ in 0..<120 { a.tick(); b.tick() }
        XCTAssertEqual(a.population, b.population)
        XCTAssertEqual(a.materials, b.materials, accuracy: 0.001)
        XCTAssertEqual(a.storm, b.storm)
    }

    func testTheFirstCrewCanBoardTheFlightThatLandsInTheirYear() {
        var bot = Bot(seed: 3)
        bot.play(until: 2037)
        while !bot.city.launchOpen { bot.city.inbox = []; bot.city.tick() }
        XCTAssertEqual(bot.city.year, 2037)
        XCTAssertTrue(bot.city.crewCanFly)
        XCTAssertFalse(City(seed: 3).crewCanFly)
        bot.city.manifest = Manifest()
        bot.city.launch(special: nil)
        for _ in 0..<City.transit { bot.city.tick() }
        XCTAssertGreaterThan(bot.city.population, 0)
    }

    func testResolutionRespondsOnlyToSustainedFrameLoss() {
        for target in [30, 60] {
            var clock = FramePacing(target: target)
            let initial = clock.pixelBudget
            var now = 0.0
            func frames(_ count: Int, taking ticks: Double) -> [Int] {
                var changes: [Int] = []
                for _ in 0..<count {
                    now += ticks / Double(target)
                    if let pixels = clock.record(at: now) { changes.append(pixels) }
                }
                return changes
            }
            XCTAssertEqual(frames(target * 2, taking: 1), [])
            XCTAssertEqual(frames(1, taking: 4), [])
            XCTAssertEqual(frames(target / 2, taking: 2), [])
            now += 5 // app backgrounded
            XCTAssertEqual(frames(target / 2 + 1, taking: 2), [])
            XCTAssertEqual(frames(target * 3, taking: 2), [initial * 3 / 4, initial / 2])
            XCTAssertEqual(frames(target * 10, taking: 1), [])
            XCTAssertEqual(frames(target * 36, taking: 1), [initial * 3 / 4, initial])
        }
    }

    func testLandmarksKeepTheCorridorAndRememberOpeningDay() throws {
        var city = City(seed: 1)
        let road = pad + City.size
        try city.build(.corridor, at: road)
        XCTAssertThrowsError(try city.open(.lookout, at: road))
        try city.build(.solar, at: pad + 1)
        let before = city.materials
        XCTAssertEqual(city.availableSites[.lookout], road)
        try city.open(.lookout, at: road)
        XCTAssertNil(city.availableSites[.lookout])
        XCTAssertEqual(city.materials, before - 8)
        XCTAssertEqual(city.report.landmarks, 1)
        XCTAssertThrowsError(try city.open(.lookout, at: road))
        XCTAssertThrowsError(try city.open(.kitchen, at: road))
        city = try JSONDecoder().decode(City.self, from: JSONEncoder().encode(city))
        XCTAssertEqual(city.location(of: .lookout), road)
        try city.demolish(at: road)
        XCTAssertEqual(city.tiles[road]?.kind, .corridor)
        XCTAssertEqual(city.report.landmarks, 0)
        XCTAssertEqual(city.materials, before - 4)
        try city.open(.lookout, at: road)
        XCTAssertEqual(city.inbox.filter { $0.id == "place-lookout" }.count, 1)
    }

    func testSwipeHasNoDiagonalGaps() {
        var city = City(seed: 1)
        let end = pad - 3 * City.size + 4
        let path = City.path(from: pad, to: end)
        XCTAssertEqual(path.count, 7)
        XCTAssertEqual(path.last, end)
        XCTAssertTrue(city.pave(path))
        XCTAssertTrue(path.allSatisfy { city.tiles[$0]?.online == true })
        XCTAssertFalse(city.pave(path))
        XCTAssertEqual(City.path(from: end, to: end), [])
    }

    func testForecastIncludesTheNewCrewAndExtraCargo() {
        let city = City(seed: 1)
        let m = Manifest(settlers: 0.5, materials: 0.25)
        let load = Delivery(cargo: 40, manifest: m, special: .families, beds: 25, crew: true)
        XCTAssertEqual(load.people, 25)
        XCTAssertEqual(load.supplies, 500)
        XCTAssertEqual(load.runway(in: city, using: city.report), 10)
        let seeds = Delivery(cargo: 40, manifest: m, special: .seeds, beds: 10, crew: true)
        XCTAssertEqual(seeds.supplies, 6000)
        XCTAssertEqual(seeds.runway(in: city, using: city.report), 116)
        let small = Delivery(cargo: 40, manifest: Manifest(settlers: 0.05, materials: 0.45), special: nil, beds: 10, crew: true)
        XCTAssertEqual(small.supplies, 2000)
        XCTAssertEqual(small.runway(in: city, using: city.report), 250)
    }

    /// A legacy save from just before independence. No tile has a landmark field.
    func testLastWindowAndFinalDeparture() throws {
        let data = try JSONEncoder().encode(City(seed: 8))
        var save = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        save["population"] = City.goal
        save["materials"] = 20_000_000
        save["month"] = 780
        save["inbox"] = []
        var tiles: [Any] = []
        for (kind, count) in [(Kind.pad, 1), (.habitat, 50), (.reactor, 9), (.well, 9), (.airplant, 9),
                              (.greenhouse, 17), (.workshop, 9), (.clinic, 7), (.fab, 7)] {
            for _ in 0..<count { tiles.append(["kind": kind.rawValue, "tier": 3, "online": true]) }
        }
        while tiles.count < City.size * City.size { tiles.append(NSNull()) }
        save["tiles"] = tiles
        var city = try JSONDecoder().decode(City.self, from: JSONSerialization.data(withJSONObject: save))
        XCTAssertTrue(city.canClosePort)
        XCTAssertNil(city.trialWarning(using: city.report))
        // Keep births real: an extra neighborhood with just enough food today
        // should be warned, and should actually run short during the trial.
        save["known"] = [Tech.childhood.rawValue]
        for i in 60..<69 {
            tiles.swapAt(i, i + 300) // wells away from farms, no adjacency bonuses
        }
        for i in 400..<403 { tiles[i] = ["kind": "habitat", "tier": 3, "online": true] }
        save["tiles"] = tiles
        var growing = try JSONDecoder().decode(City.self, from: JSONSerialization.data(withJSONObject: save))
        XCTAssertTrue(growing.canClosePort)
        XCTAssertTrue(growing.trialWarning(using: growing.report)?.contains("Food") == true)
        growing.closePort()
        for _ in 0..<City.window where growing.quiet != nil { growing.tick() }
        XCTAssertGreaterThan(growing.births, 0)
        XCTAssertNil(growing.quiet)
        XCTAssertNil(growing.wonYear)
        city.launch(special: nil)
        city.closePort()
        XCTAssertNil(city.fleet)
        for _ in 1..<City.window {
            let updated = city.tick()
            XCTAssertEqual(updated, city.report)
            XCTAssertNil(city.wonYear)
        }
        city.tick()
        XCTAssertNotNil(city.wonYear)
        for destination in Beyond.allCases {
            city.inbox = []
            for _ in 0..<City.window where !city.launchOpen { city.tick() }
            XCTAssertTrue(city.launchOpen)
            XCTAssertEqual(city.nextBeyond, destination)
            city.reachBeyond(true)
            XCTAssertEqual(city.inbox.last?.body, destination.sendoff)
        }
        XCTAssertNil(city.nextBeyond)
        for _ in 0..<City.window { city.tick() }
        XCTAssertFalse(city.launchOpen)
    }
}
