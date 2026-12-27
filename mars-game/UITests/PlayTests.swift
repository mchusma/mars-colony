import XCTest
import UIKit

/// Plays the opening the way a person would: with a finger, reading only what is on the screen.
final class PlayTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        app.launchEnvironment["COLONY_TEST_ID"] = UUID().uuidString
    }

    override func tearDown() { if (testRun?.failureCount ?? 0) > 0 { picture("failed-\(name)") } }

    private func button(_ text: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch }
    private func command(_ text: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label ==[c] %@", text)).firstMatch }

    // A selected build tool exposes aria-pressed. WebKit may report a toggle
    // or switch instead of a button, while keeping the same accessible name.
    private func cityControl(_ text: String) -> XCUIElement {
        app.webViews.firstMatch.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    private func tap(_ b: XCUIElement, _ what: String) {
        XCTAssertTrue(b.waitForExistence(timeout: 30), "cannot find \(what)")
        b.tap()
    }

    // Use the visible center of a WebKit control, including on small screens
    // where an accessibility activation point may sit against its edge.
    private func pressCityControl(_ control: XCUIElement) {
        guard control.waitForExistence(timeout: 30) else {
            print("PLAY missing control \(control)\n\(app.webViews.firstMatch.debugDescription.prefix(7000))")
            XCTFail("Missing City control \(control)")
            return
        }
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in control.isHittable }, object: control)
        wait(for: [ready], timeout: 15)
        print("PLAY City \(control.label) at \(control.frame)")
        control.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func picture(_ name: String, shot saved: XCUIScreenshot? = nil) {
        let shot = saved ?? XCUIScreen.main.screenshot()
        if let folder = ProcessInfo.processInfo.environment["SHOTS"] { try? shot.pngRepresentation.write(to: URL(fileURLWithPath: "\(folder)/\(name).png")) }
        let a = XCTAttachment(screenshot: shot)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    // WebKit may expose the landing controls to XCTest before it presents
    // the canvas. Check a tiny sample of the actual frame we are saving.
    private func captureLanding() {
        guard let sample = CGContext(data: nil, width: 16, height: 32, bitsPerComponent: 8,
                                     bytesPerRow: 64, space: CGColorSpaceCreateDeviceRGB(),
                                     bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.noneSkipLast.rawValue),
              let pixels = sample.data?.assumingMemoryBound(to: UInt8.self) else {
            XCTFail("Could not inspect landing screenshot")
            return
        }
        sample.interpolationQuality = .high
        let deadline = Date().addingTimeInterval(30)
        var attempts = 0
        repeat {
            attempts += 1
            let shot = XCUIScreen.main.screenshot()
            if let image = shot.image.cgImage {
                sample.draw(image, in: CGRect(x: 0, y: 0, width: 16, height: 32))
                // The rust-colored page background alone used to qualify.
                // Look for the dark side of the ship against sunlit ground
                // on both sides, away from the HUD.
                var shipRows = 0
                for y in 9..<23 {
                    let row = pixels.advanced(by: y * 64)
                    let desert = min(Int(row[4 * 4]), Int(row[11 * 4]))
                    let hull = min(Int(row[7 * 4]), Int(row[8 * 4]))
                    if desert > 190 && desert - hull > 30 { shipRows += 1 }
                }
                if shipRows >= 3 {
                    picture("city-landing", shot: shot)
                    return
                }
            }
            Thread.sleep(forTimeInterval: 0.25)
        } while attempts < 2 || Date() < deadline
        picture("missing-starship")
        XCTFail("Starship and surrounding terrain did not become visible")
    }

    private var materials: Int { Int(button("Materials").label.filter(\.isNumber)) ?? -1 }

    /// A point on the map, counted in tiles from the landing pad in the middle of the screen.
    private func ground(_ right: Double, _ down: Double) -> XCUICoordinate {
        let h = app.windows.firstMatch.frame.height, tile = h / 12 * 0.7071
        return app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .withOffset(CGVector(dx: (right - down) * tile, dy: (right + down) * tile * 0.581))
    }

    func testBuriedStarship() {
        app.launch()
        tap(command("Build a city"), "city mode")
        let bury = command("Bury Starship")
        XCTAssertTrue(bury.waitForExistence(timeout: 30))
        XCTAssertTrue(command("Cancel landing").waitForNonExistence(timeout: 15))
        captureLanding()
        pressCityControl(bury)
        XCTAssertTrue(bury.waitForNonExistence(timeout: 10))
        XCTAssertTrue(command("Plan resupply").waitForExistence(timeout: 15))
        XCTAssertTrue(cityControl("Solar").waitForExistence(timeout: 10))
        picture("city")
        pressCityControl(command("City menu"))
        pressCityControl(command("Landing sites"))
        tap(command("Build a city"), "resume city")
        XCTAssertTrue(command("Plan resupply").waitForExistence(timeout: 15))
        XCTAssertFalse(command("Bury Starship").exists)
    }

    func testCityRoadmap() {
        app.launch()
        tap(command("Build a city"), "city mode")
        pressCityControl(command("Bury Starship"))
        XCTAssertTrue(cityControl("Tap Solar for power").waitForExistence(timeout: 10))
        pressCityControl(command("Roadmap"))
        pressCityControl(cityControl("Homes · Locked"))
        picture("city-roadmap")
        pressCityControl(command("Build Solar"))
        XCTAssertTrue(cityControl("Glass 22").waitForExistence(timeout: 10))
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.74, dy: 0.46)).tap()
        XCTAssertTrue(cityControl("Build homes for arrivals").waitForExistence(timeout: 10))
        picture("city-lesson")
        pressCityControl(cityControl("Free workers 10"))
        XCTAssertTrue(cityControl("Request workers").waitForExistence(timeout: 10))
        picture("city-workforce")
    }

    func testFreePlacementAndRequest() {
        app.launch()
        tap(command("Build a city"), "city mode")
        let bury = command("Bury Starship")
        pressCityControl(bury)
        XCTAssertTrue(bury.waitForNonExistence(timeout: 10))
        pressCityControl(cityControl("Solar"))
        XCTAssertTrue(cityControl("Glass 22").waitForExistence(timeout: 10))
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.74, dy: 0.46)).tap()
        XCTAssertTrue(cityControl("Power +18").waitForExistence(timeout: 10))
        picture("solar-array")

        pressCityControl(cityControl("5×"))
        pressCityControl(cityControl("Choose Glass"))
        pressCityControl(cityControl("More Glass"))
        XCTAssertTrue(cityControl("Request · 90").waitForExistence(timeout: 10))
        pressCityControl(cityControl("Choose Polymers"))
        pressCityControl(cityControl("More Polymers"))
        let launch = cityControl("Request · 100")
        XCTAssertTrue(launch.waitForExistence(timeout: 10))
        picture("resupply")
        pressCityControl(launch)
        XCTAssertTrue(launch.waitForNonExistence(timeout: 10))
        XCTAssertTrue(command("Plan resupply").waitForExistence(timeout: 10))
    }

    func testStationAndMaterials() {
        app.launch()
        tap(command("Build a city"), "city mode")
        pressCityControl(command("Bury Starship"))
        pressCityControl(cityControl("Station"))
        XCTAssertTrue(cityControl("Alloy 80").waitForExistence(timeout: 10))
        XCTAssertTrue(cityControl("Blocks ").exists)

        // A single tap adds a station and its automatic tunnel to the pad.
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.68, dy: 0.355)).tap()
        let alloy = cityControl("Alloy 72")
        XCTAssertTrue(alloy.waitForExistence(timeout: 10))
        picture("city-station")
        pressCityControl(alloy)
        XCTAssertTrue(command("Deep mining").waitForExistence(timeout: 10))
        XCTAssertFalse(command("Unlock Chip fab").exists)
        picture("city-materials")
    }

    func testFinishedGoods() {
        app.launch()
        tap(command("Build a city"), "city mode")
        pressCityControl(command("Bury Starship"))
        pressCityControl(command("Materials"))
        // The web document title also contains "Made on Mars".
        pressCityControl(button("Made on Mars"))
        XCTAssertTrue(command("Search goods").waitForExistence(timeout: 10))
        picture("city-products")
        pressCityControl(cityControl("Chips · 0 of 25"))
        XCTAssertTrue(command("Unlock Chip fab").waitForExistence(timeout: 10))
        XCTAssertTrue(cityControl("Silicon wafers").exists)
        XCTAssertTrue(cityControl("Circuit boards").exists)
        picture("city-chips")
    }

    func testTheOpening() {
        app.launch()
        XCTAssertTrue(command("Land here").waitForExistence(timeout: 60))
        picture("1-title")
        command("Land here").tap()
        XCTAssertTrue(command("Continue").waitForExistence(timeout: 30))
        XCTAssertTrue(command("Land here").waitForNonExistence(timeout: 15))
        // The accessibility tree can switch before the last title frame fades.
        sleep(2)
        let illustration = app.images["illustration-landfall"]
        XCTAssertTrue(illustration.waitForExistence(timeout: 15))
        XCTAssertGreaterThan(illustration.frame.width, 2 * illustration.frame.height)
        picture("landfall")
        tap(command("Continue"), "the first story")
        tap(command("Pause"), "pause while building")
        sleep(3)
        picture("2-landed")

        let start = materials
        XCTAssertEqual(start, 220)
        tap(app.buttons["tool-Solar field"], "the solar tool")
        ground(1, 0).tap()
        XCTAssertLessThan(materials, start, "a tap beside the pad should build")

        let afterSolar = materials
        tap(app.buttons["tool-Corridor"], "the corridor tool")
        ground(0, 1).press(forDuration: 0.05, thenDragTo: ground(0, 3), withVelocity: .slow, thenHoldForDuration: 0.1)
        let paved = NSPredicate { _, _ in
            let remaining = self.materials
            return remaining >= 0 && remaining <= afterSolar - 3
        }
        let stroke = XCTNSPredicateExpectation(predicate: paved, object: app)
        XCTAssertEqual(XCTWaiter.wait(for: [stroke], timeout: 10), .completed, "a drag should lay all three corridors")
        picture("3-built")

        tap(app.buttons["research"], "the knowledge button")
        let learn = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Learn ·")).firstMatch
        XCTAssertTrue(learn.waitForExistence(timeout: 15))
        picture("4-tech")
        learn.tap()
        XCTAssertTrue(button("Known").waitForExistence(timeout: 10), "learning should mark something known")
        tap(command("Close"), "the close button")

        tap(command("Normal speed"), "resume after building")
        XCTAssertTrue(command("Pick a special load").waitForExistence(timeout: 90), "the launch window should open")
        sleep(2)
        picture("5-launch")
        let loads = ["A university class", "An orchestra", "Heavy machinery", "A flat-pack village", "The seed vault", "A longer passenger list", "Flywheels", "A great telescope"]
        let offered = loads.filter { button($0).exists }
        XCTAssertEqual(offered.count, 3)
        app.sliders["Materials"].adjust(toNormalizedSliderPosition: 0.8)
        for name in offered {       // the last card starts under the button, so it has to scroll clear
            for _ in 0..<4 where !button(name).isHittable { app.swipeUp() }
            button(name).tap()
        }
        picture("6-chosen")
        tap(command("Launch"), "the launch button")
        let down = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "is down")).firstMatch
        XCTAssertTrue(down.waitForExistence(timeout: 40), "the fleet should land")
        picture("7-arrival")
        tap(command("Continue"), "the story that waited for the landing")
        XCTAssertTrue(command("Continue").waitForNonExistence(timeout: 10))
        tap(command("Pause"), "pause")
        XCTAssertTrue(command("Pause").isSelected, "the clock should be paused")
        tap(app.buttons["tool-Look"], "the look tool")
        XCTAssertGreaterThan(materials, 220, "the cargo should be unloaded")

        app.windows.firstMatch.pinch(withScale: 0.5, velocity: -1)
        picture("8-zoomed-out")
        ground(0, 0).press(forDuration: 0.05, thenDragTo: ground(3, 3), withVelocity: .slow, thenHoldForDuration: 0.1)
        picture("9-moved")
        tap(command("Fastest"), "the fastest speed")
        XCTAssertTrue(command("Pick a special load").waitForExistence(timeout: 60), "the next window should open by itself")
        sleep(2)
        picture("10-next-window")

        app.terminate()
        app.launch()
        let back = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Back to")).firstMatch
        tap(back, "the saved colony")
        XCTAssertTrue(command("Pause").waitForExistence(timeout: 20), "the saved colony should open")
        print("PLAY finished")
    }

    func testArrivalDeckAndSunset() {
        app.launchArguments = ["-compact"]
        app.launch()
        tap(command("Land here"), "landing")
        tap(command("Continue"), "first story")
        tap(command("Pause"), "pause")
        tap(app.buttons["tool-Solar field"], "solar tool")
        ground(1, 0).tap()
        tap(app.buttons["tool-Corridor"], "corridor tool")
        ground(0, 1).tap()
        tap(button("Town book"), "book")
        tap(button("Choose a site"), "arrival deck")
        XCTAssertTrue(command("Cancel").waitForExistence(timeout: 10))
        // Focus uses zoom 4. Tap near the far edge of the raised marker,
        // where a hit test against ground level would select the next tile.
        let h = app.windows.firstMatch.frame.height, unit = h / 8
        let offset = CGVector(dx: -0.155 * unit, dy: -(0.3 * 0.814 + 0.155 * 0.581) * unit)
        ground(0, 0).withOffset(offset).tap()
        tap(command("Continue"), "opening day")
        tap(button("Town book"), "open landmarks")
        XCTAssertTrue(command("Visit").waitForExistence(timeout: 10))
        picture("landmark")
        tap(command("Visit"), "visit the deck")
        tap(command("Scenic view"), "camera")
        tap(command("Dusk"), "sunset")
        tap(command("Hide controls"), "hide controls")
        XCTAssertTrue(command("Show controls").waitForExistence(timeout: 10))
        picture("sunset")
        tap(command("Show controls"), "show controls")
        tap(command("Done"), "return")
        XCTAssertTrue(command("Pause").isSelected)
    }

    /// Counts taps that do nothing: on the live map, on a panel over a city that keeps drawing, and on a panel over a city at rest.
    func testTheTapsAllCount() {
        var missed: [String: Int] = [:]
        for busy in [true, false] {
            app.launchArguments = busy ? ["-busy", "-holdDate"] : ["-holdDate"]
            app.launch()
            let back = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Back to")).firstMatch
            if back.waitForExistence(timeout: 20) { back.tap() } else { tap(command("Land here"), "the landing button") }
            if command("Continue").waitForExistence(timeout: 5) { command("Continue").tap() }
            tap(command("Pause"), "pause")

            let pause = command("Pause").frame
            let play = command("Normal speed").frame
            XCTAssertGreaterThanOrEqual(pause.width, 44)
            XCTAssertGreaterThanOrEqual(pause.height, 44)
            XCTAssertLessThanOrEqual(pause.maxX, play.minX)
            var n = 0
            for k in 0..<12 {
                let b = command(k % 2 == 0 ? "Fast" : "Pause")
                b.tap()
                // An XCTest wait polls after a delay. Read the first
                // accessibility snapshot before polling for any pending update.
                if !b.isSelected && !b.wait(for: \.isSelected, toEqual: true, timeout: 3) {
                    n += 1
                    picture("missed-speed-\(busy)-\(k)")
                    b.tap()
                }
            }
            missed["map, busy \(busy)"] = n
            command("Pause").tap()

            tap(app.buttons["research"], "the knowledge button")
            XCTAssertTrue(command("Close").waitForExistence(timeout: 15))
            n = 0
            for k in 0..<12 {
                let (node, effect) = k % 2 == 0 ? ("Oxygen from air", "Build air plants.") : ("Iron from sand", "Build refineries.")
                let title = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", effect)).firstMatch
                button(node).tap()
                if !title.exists && !title.waitForExistence(timeout: 3) {
                    n += 1
                    picture("missed-tech-\(busy)-\(k)")
                    button(node).tap()
                }
            }
            missed["panel, busy \(busy)"] = n
            app.terminate()
        }
        for (k, v) in missed.sorted(by: { $0.key < $1.key }) { print("PLAY missed \(v) of 12: \(k)") }
        XCTAssertEqual(missed["map, busy false"], 0)
        XCTAssertEqual(missed["panel, busy false"], 0)
    }
}
