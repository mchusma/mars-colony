import Observation
import SwiftUI

enum Tool: Equatable {
    case look, build(Kind), upgrade, demolish, project(Landmark)
}

enum Speed: Int, CaseIterable {
    case paused, normal, fast, fastest
    var secondsPerMonth: Double { [0, 1.4, 0.45, 0.12][rawValue] }
    var symbol: String { ["pause.fill", "play.fill", "forward.fill", "forward.end.fill"][rawValue] }
    var label: String { ["Pause", "Normal speed", "Fast", "Fastest"][rawValue] }
}

/// Connects the rules, the clock, the picture and the player's finger.
@MainActor @Observable
final class Game {
    private(set) var city: City
    private(set) var report: Report
    private(set) var advice: String
    private(set) var selected: Int?
    private(set) var toast: String?
    private(set) var builds = 0
    private(set) var sites: [Landmark: Int] = [:]
    var readyLandmark: Landmark? {
        Landmark.allCases.first { place in
            sites[place] != nil && city.population >= place.plan.residents && city.materials >= Double(place.plan.cost)
        }
    }
    var tool = Tool.look {
        didSet {
            select(nil)
            updateGuide()
            toastTimer?.cancel()
            toast = nil
        }
    }
    private func updateGuide() {
        switch tool {
        case .build(let kind): view.guide(city, kind: kind)
        case .project(let place): view.guide(city, project: place)
        default: view.guide(city)
        }
    }

    var sightseeing = false
    var speed = Speed.normal
    var sheetOpen = false { didSet { rest() } }
    var isAwake = true { didSet { Sound.isAwake = isAwake; rest() } }
    var muted = UserDefaults.standard.bool(forKey: "muted") {
        didSet { UserDefaults.standard.set(muted, forKey: "muted"); Sound.muted = muted }
    }
    private(set) var onTitle = true { didSet { rest() } }
    private(set) var canResume: Bool
    private(set) var arrival: Fleet?            // shown for a few seconds after touchdown
    private(set) var arrivalNote = ""

    @ObservationIgnored private(set) lazy var view = CityScene(city: city, firstLanding: city.inbox.first?.id == "landfall")
    @ObservationIgnored private var clock: Task<Void, Never>?
    @ObservationIgnored private var toastTimer: Task<Void, Never>?
    @ObservationIgnored private var arrivalTimer: Task<Void, Never>?

    private static let file: URL = {
        #if DEBUG
        if let id = ProcessInfo.processInfo.environment["COLONY_TEST_ID"], let run = UUID(uuidString: id) {
            return URL.temporaryDirectory.appending(path: "colony-\(run.uuidString).json")
        }
        #endif
        return URL.applicationSupportDirectory.appending(path: "colony.json")
    }()

    init() {
        let saved = (try? Data(contentsOf: Self.file)).flatMap { try? JSONDecoder().decode(City.self, from: $0) }
        let city = saved ?? City()
        self.city = city
        sites = city.availableSites
        canResume = saved != nil
        report = city.report
        advice = city.advice
        Sound.muted = muted
        run()
    }

    #if os(macOS)
    /// A frozen game for the interface previews in Tools.
    init(showing city: City, title: Bool = false) {
        self.city = city
        sites = city.availableSites
        canResume = false
        report = city.report
        advice = city.advice
        onTitle = title
        Sound.muted = true
    }
    func dismissAll() { city.inbox = []; refresh() }
    func pickFirst(_ k: Kind) { select(city.tiles.firstIndex { $0?.kind == k }) }
    #endif

    private func run() {
        clock = Task { [weak self] in
            #if DEBUG
            let holdDate = ProcessInfo.processInfo.environment["COLONY_TEST_ID"] != nil
                && CommandLine.arguments.contains("-holdDate")
            #endif
            var elapsed = 0.0, last = ContinuousClock.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(self?.isCovered == false ? 50 : 200))
                guard let self else { return }
                let now = ContinuousClock.now, dt = min(0.2, (now - last) / .seconds(1))
                last = now
                guard isAwake, !onTitle else { elapsed = 0; continue }
                if !isCovered && !sightseeing && speed != .paused { view.hour += dt / Self.day }
                #if DEBUG
                // The tap stress test changes speed repeatedly. Keep drawing the live scene
                // but keep a launch window from covering the controls during that test.
                if holdDate { continue }
                #endif
                guard speed != .paused, isFree else { elapsed = 0; continue }
                elapsed += dt
                if elapsed >= speed.secondsPerMonth { elapsed = min(elapsed - speed.secondsPerMonth, speed.secondsPerMonth); step() }
            }
        }
    }

    /// Seconds of play from noon to noon. The light is for atmosphere and keeps its own time.
    private static let day = 150.0

    /// Time waits for a story, an open panel, and the one big decision: the launch.
    private var isFree: Bool {
        if case .project = tool { return false }
        return city.inbox.isEmpty && !sheetOpen && !city.launchOpen && !sightseeing
    }

    /// Something else fills the screen.
    private var isCovered: Bool { !isAwake || onTitle || sheetOpen || city.launchOpen }

    /// The city stops drawing while it is covered, which saves the battery and keeps the panels quick to answer.
    private func rest() {
        #if DEBUG
        if CommandLine.arguments.contains("-busy") { return }       // for comparing the two in UITests
        #endif
        if !onTitle, view.scene.isPaused != isCovered { view.scene.isPaused = isCovered }
    }

    private func step() {
        let before = city
        let current = city.tick()
        if city.storm > 0, before.storm == 0 {
            say(city.flywheels > 0 ? "Dust storm. The flywheels are carrying the load." : "Dust storm. Solar output is down.")
        }
        if let f = city.landed, f.number != before.landed?.number { touchdown(f, before) }
        if city.population < before.population {
            let loss = before.population - city.population
            let reason = before.population > report.housing ? "Reconnect housing." : "Check supplies and morale."
            if loss >= 5 || city.population == 0 { say("\(loss.formatted()) left for Earth. \(reason)") }
        }
        if let g = Goal.all.first(where: { city.justReached.contains($0.id) }) {
            say(g.reward > 0 ? "\(g.text): done. +\(g.reward) knowledge" : "\(g.text): done.")
            Sound.play(.goal)
        }
        if city.inbox.count > before.inbox.count { Sound.play(.story) }
        if city.launchOpen || city.month % 6 == 0 || city.wonYear != before.wonYear { autosave() }
        refresh(using: current)
    }

    private func touchdown(_ f: Fleet, _ before: City) {
        view.landShips(city)
        Sound.play(.land)
        let people = city.arrivals - before.arrivals
        let crates = Int(Delivery(cargo: f.tonnes / City.tonnesPerSeat, manifest: f.manifest, special: f.special, beds: 0, crew: false).materials)
        arrival = f
        arrivalNote = [people > 0 ? "\(people.formatted()) settlers" : nil, crates > 0 ? "\(crates.short) materials" : nil, f.special?.name].compactMap { $0 }.joined(separator: " · ")
        arrivalTimer?.cancel()
        arrivalTimer = Task {
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled { arrival = nil }
        }
    }

    private func refresh(mapChanged: Bool = false, using current: Report? = nil) {
        report = current ?? city.report
        advice = city.advice(using: report)
        if mapChanged {
            syncMap()
        } else { view.weather(city) }
        rest()
    }

    private func syncMap(animateEdits: Bool = true) {
        sites = city.availableSites
        view.sync(city, animateEdits: animateEdits)
        updateGuide()
    }

    // Coalesce repeated drag events into one map and marker rebuild per frame.
    @ObservationIgnored private var drawing: Task<Void, Never>?
    private func edited(dragging: Bool) {
        guard dragging else {
            drawing?.cancel()
            drawing = nil
            refresh(mapChanged: true)
            return
        }
        guard drawing == nil else { return }
        drawing = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(Mesh.compact ? 33 : 16))
            guard !Task.isCancelled, let self else { return }
            drawing = nil
            refresh()
            syncMap(animateEdits: false)
        }
    }

    // MARK: The player

    func pave(from start: Int, to end: Int) {
        guard city.pave(City.path(from: start, to: end)) else { return }
        builds += 1
        Sound.play(.build)
        edited(dragging: true)
    }

    /// Prefer an immediately usable deposit, then the nearest one to the network.
    func findDeposit(_ terrain: Terrain) {
        var queue = city.tiles.indices.filter { i in
            guard let b = city.tiles[i] else { return false }
            return b.online && (b.kind == .pad || b.kind == .corridor)
        }
        var seen = Set(queue), head = 0
        while head < queue.count {
            for j in City.neighbors(queue[head]) where city.tiles[j] == nil && seen.insert(j).inserted {
                if city.terrain[j] == terrain {
                    view.focus(j)
                    view.zoom = 7
                    say(city.connected(at: j) ? "Connected. Tap the center diamond." : "Run a corridor to the edge of this deposit.")
                    return
                }
                queue.append(j)
            }
            head += 1
        }
        say("No free deposit along this network.")
    }

    func visit(_ place: Landmark) {
        if let i = city.location(of: place) {
            tool = .look
            view.focus(i)
            select(i)
        } else {
            tool = .project(place)
            if let i = sites[place] { view.focus(i) }
        }
    }

    /// `dragging` keeps quiet about tiles that cannot be used, so a stroke can pass over them.
    func touch(_ i: Int, dragging: Bool = false) {
        guard !sightseeing, city.inbox.isEmpty || arrival != nil else { return }
        do {
            switch tool {
            case .project(let place):
                guard !dragging else { return }
                try city.open(place, at: i)
                tool = .look
                select(i)
                autosave()
            case .look: select(selected == i ? nil : i); return
            case .build(let kind): try city.build(kind, at: i)
            case .upgrade: try city.upgrade(at: i)
            case .demolish:
                guard city.tiles[i] != nil else { return }
                try city.demolish(at: i)
            }
            builds += 1
            Sound.play(tool == .demolish ? .clear : .build)
            edited(dragging: dragging)
        } catch {
            if !dragging { say((error as? BuildError)?.message ?? "That did not work.") }
        }
    }

    func upgradeSelected() {
        guard let i = selected else { return }
        do { try city.upgrade(at: i); builds += 1; Sound.play(.build); refresh(mapChanged: true) }
        catch { say((error as? BuildError)?.message ?? "That did not work.") }
    }

    func select(_ i: Int?) {
        selected = i
        view.select(i)
    }

    func setManifest(_ m: Manifest) { city.manifest = m }

    func launch(_ special: Special?) {
        city.launch(special: special)
        refresh()
        autosave()
    }

    func reachBeyond(_ go: Bool) {
        city.reachBeyond(go)
        refresh()
        autosave()
    }

    func learn(_ t: Tech) {
        do { try city.learn(t); Sound.play(.goal); refresh() }
        catch { say((error as? BuildError)?.message ?? "That did not work.") }
    }

    func closePort() { city.closePort(); Sound.play(.story); refresh(); autosave() }

    func dismissStory(_ choice: Story.Choice?) {
        guard !city.inbox.isEmpty else { return }
        if let choice { city.choose(choice) }
        let story = city.inbox.removeFirst()
        if story.id == "landfall" {
            view.landShips(city)
            Sound.play(.land)
        }
        refresh()
        autosave()
    }

    /// Lands the first ship at a new site. This replaces the saved colony.
    func begin(_ site: Site) {
        drawing?.cancel()
        drawing = nil
        city = City(site: site)
        sites = [:]
        view = CityScene(city: city, firstLanding: true)
        sightseeing = false
        tool = .look
        speed = .normal
        arrival = nil
        canResume = true
        onTitle = false
        refresh()
        autosave()
    }

    func resume() { onTitle = false; Sound.play(.tap) }

    func toTitle() { save(); sheetOpen = false; tool = .look; onTitle = true }

    func say(_ text: String) {
        toast = text
        toastTimer?.cancel()
        toastTimer = Task {
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { toast = nil }
        }
    }

    // A serial writer keeps older snapshots from overwriting a newer colony.
    // Only the explicit save at a lifecycle boundary waits for outstanding writes.
    private static let writer = DispatchQueue(label: "colony.save", qos: .utility)

    private nonisolated static func write(_ snapshot: City, to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(snapshot).write(to: file, options: .atomic)
    }

    private func autosave() {
        let snapshot = city, file = Self.file
        Self.writer.async { [weak self] in
            do { try Self.write(snapshot, to: file) }
            catch {
                let message = "Could not save: \(error.localizedDescription)"
                DispatchQueue.main.async { [weak self] in self?.say(message) }
            }
        }
    }

    func save() {
        let snapshot = city, file = Self.file
        do { try Self.writer.sync { try Self.write(snapshot, to: file) } }
        catch { say("Could not save: \(error.localizedDescription)") }
    }
}
