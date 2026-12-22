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
}
