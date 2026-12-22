import Observation
import SwiftUI

enum Tool: Equatable {
    case look, build(Kind), upgrade, demolish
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
    var tool = Tool.look {
        didSet {
            select(nil)
            if case .build = tool { view.showGrid(true) } else { view.showGrid(false) }
        }
    }
    var speed = Speed.normal
    var sheetOpen = false { didSet { rest() } }
    var isAwake = true { didSet { Sound.isAwake = isAwake } }
    var muted = UserDefaults.standard.bool(forKey: "muted") {
        didSet { UserDefaults.standard.set(muted, forKey: "muted"); Sound.muted = muted }
    }
    private(set) var onTitle = true { didSet { rest() } }
    private(set) var canResume: Bool
    private(set) var arrival: Fleet?            // shown for a few seconds after touchdown
    private(set) var arrivalNote = ""

    @ObservationIgnored private(set) var view: CityScene
    @ObservationIgnored private var clock: Task<Void, Never>?
    @ObservationIgnored private var toastTimer: Task<Void, Never>?
    @ObservationIgnored private var arrivalTimer: Task<Void, Never>?

    private static let file = URL.applicationSupportDirectory.appending(path: "colony.json")

    init() {
        let saved = (try? Data(contentsOf: Self.file)).flatMap { try? JSONDecoder().decode(City.self, from: $0) }
        let city = saved ?? City()
        self.city = city
        canResume = saved != nil
        report = city.report
        advice = city.advice
        view = CityScene(city: city)
        Sound.muted = muted
        run()
    }

    #if os(macOS)
    /// A frozen game for the interface previews in Tools.
    init(showing city: City, title: Bool = false) {
        self.city = city
        canResume = false
        report = city.report
        advice = city.advice
        view = CityScene(city: city)
        onTitle = title
        Sound.muted = true
    }
    func dismissAll() { city.inbox = []; refresh() }
    func pickFirst(_ k: Kind) { select(city.tiles.firstIndex { $0?.kind == k }) }
    #endif

    private func run() {
        clock = Task { [weak self] in
            var elapsed = 0.0, last = ContinuousClock.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(40))
                guard let self else { return }
                let now = ContinuousClock.now, dt = min(0.2, (now - last) / .seconds(1))
                last = now
                guard isAwake, !onTitle else { elapsed = 0; continue }
                if !isCovered { view.hour += dt / Self.day }
                guard speed != .paused, isFree else { elapsed = 0; continue }
                elapsed += dt
                if elapsed >= speed.secondsPerMonth { elapsed = 0; step() }
            }
        }
    }

    /// Seconds of play from noon to noon. The light is for atmosphere and keeps its own time.
    private static let day = 150.0

    /// Time waits for a story, an open panel, and the one big decision: the launch.
    private var isFree: Bool { city.inbox.isEmpty && !sheetOpen && !city.launchOpen }

    /// Something else fills the screen.
    private var isCovered: Bool { onTitle || sheetOpen || city.launchOpen }

    /// The city stops drawing while it is covered, which saves the battery and keeps the panels quick to answer.
    private func rest() {
        #if DEBUG
        if CommandLine.arguments.contains("-busy") { return }       // for comparing the two in UITests
        #endif
        view.scene.isPaused = isCovered
    }

    private func step() {
        let before = city
        city.tick()
        if city.storm > 0, before.storm == 0 {
            say(city.flywheels > 0 ? "Dust storm. The flywheels are carrying the load." : "Dust storm. Solar output is down.")
        }
        if let f = city.landed, f.number != before.landed?.number { touchdown(f, before) }
        if let g = Goal.all.first(where: { city.justReached.contains($0.id) }) {
            say(g.reward > 0 ? "\(g.text): done. +\(g.reward) knowledge" : "\(g.text): done.")
            Sound.play(.goal)
        }
        if city.inbox.count > before.inbox.count { Sound.play(.story) }
        if city.launchOpen || city.month % 6 == 0 { save() }
        refresh()
    }

    private func touchdown(_ f: Fleet, _ before: City) {
        view.landShips(city)
        Sound.play(.land)
        let people = city.arrivals - before.arrivals
        let crates = Int(f.tonnes / City.tonnesPerSeat * f.manifest.materials * 5)
        arrival = f
        arrivalNote = [people > 0 ? "\(people.formatted()) settlers" : nil, crates > 0 ? "\(crates.short) materials" : nil, f.special?.name].compactMap { $0 }.joined(separator: " · ")
        arrivalTimer?.cancel()
        arrivalTimer = Task {
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled { arrival = nil }
        }
    }

    private func refresh() {
        report = city.report
        advice = city.advice
        view.sync(city)
        rest()
    }

    // MARK: The player

    /// `dragging` keeps quiet about tiles that cannot be used, so a stroke can pass over them.
    func touch(_ i: Int, dragging: Bool = false) {
        do {
            switch tool {
            case .look: select(selected == i ? nil : i); return
            case .build(let kind): try city.build(kind, at: i)
            case .upgrade: try city.upgrade(at: i)
            case .demolish:
                guard city.tiles[i] != nil else { return }
                try city.demolish(at: i)
            }
            builds += 1
            Sound.play(tool == .demolish ? .clear : .build)
            refresh()
        } catch {
            if !dragging { say((error as? BuildError)?.message ?? "That did not work.") }
        }
    }

    func upgradeSelected() {
        guard let i = selected else { return }
        do { try city.upgrade(at: i); builds += 1; Sound.play(.build); refresh() }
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
        save()
    }

    func reachBeyond(_ go: Bool) {
        city.reachBeyond(go)
        refresh()
        save()
    }

    func learn(_ t: Tech) {
        do { try city.learn(t); Sound.play(.goal); refresh() }
        catch { say((error as? BuildError)?.message ?? "That did not work.") }
    }

    func closePort() { city.closePort(); Sound.play(.story); refresh() }

    func dismissStory(_ choice: Story.Choice?) {
        guard !city.inbox.isEmpty else { return }
        if let choice { city.choose(choice) }
        city.inbox.removeFirst()
        refresh()
    }

    /// Lands the first ship at a new site. This replaces the saved colony.
    func begin(_ site: Site) {
        city = City(site: site)
        view = CityScene(city: city)
        tool = .look
        speed = .normal
        arrival = nil
        canResume = true
        onTitle = false
        refresh()
        save()
        view.landShips(city)
        Sound.play(.land)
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

    func save() {
        do {
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            try JSONEncoder().encode(city).write(to: Self.file, options: .atomic)
        } catch {
            say("Could not save: \(error.localizedDescription)")
        }
    }
}
