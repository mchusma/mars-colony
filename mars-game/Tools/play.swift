// Runs the real game controller with its real clock: launches, landings, learning, saving. Silent and offscreen.
struct CityMap: View { let game: Game; let world: CityScene; var body: some View { Color.clear } }
struct SceneBox: View { let scene: SCNScene; let camera: SCNNode; var body: some View { Color.clear } }
@MainActor func expect(_ ok: Bool, _ what: String) { print(ok ? "ok 1" : "FAIL", what) }
@MainActor func wait(_ s: Double, until f: () -> Bool = { false }) { let end = Date().addingTimeInterval(s); while Date() < end, !f() { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) } }
MainActor.assumeIsolated {
    let g = Game()
    g.muted = true
    expect(g.onTitle && !g.canResume, "a first run opens on the title")
    g.begin(.named("EM-16"))
    expect(!g.onTitle && g.city.site.id == "EM-16", "landing starts the game")
    wait(1.7); expect(g.city.month == 0, "time waits for the first story")
    while !g.city.inbox.isEmpty { g.dismissStory(nil) }
    let pad = City.size / 2 * City.size + City.size / 2
    g.tool = .build(.solar); g.touch(pad + 1); expect(g.city.tiles[pad + 1]?.kind == .solar, "a touch builds")
    g.touch(pad + 1); expect(g.toast != nil, "a blocked touch explains itself")
    let hour = g.view.hour
    g.speed = .fastest
    if let t = Tech.allCases.first(where: { g.city.checkLearn($0) == nil }) { g.learn(t); expect(g.city.known.contains(t), "learning works") } else { expect(false, "something to learn") }
    wait(12) { if !g.city.inbox.isEmpty { g.dismissStory(nil) }; return g.city.launchOpen }
    expect(g.city.launchOpen && g.city.month == 20 && g.city.offers.count == 3, "the window opens at month 20 with 3 offers")
    let m = g.city.month; wait(0.6); expect(g.city.month == m, "time waits for the launch")
    expect(g.view.hour > hour, "the sun moves")
    let pick = g.city.offers[0]
    g.launch(pick); expect(g.city.fleet?.special == pick && !g.city.launchOpen, "the fleet leaves with the chosen load")
    wait(5) { if !g.city.inbox.isEmpty { g.dismissStory(nil) }; return g.arrival != nil }
    expect(g.arrival?.special == pick && g.city.month == 26, "it lands at month 26: \(g.arrivalNote)")
    g.speed = .paused; g.toTitle(); wait(0.2)
    let again = Game()
    expect(again.canResume && again.city.month == g.city.month && again.city.known == g.city.known && again.city.siteID == "EM-16", "a saved game comes back")
    wait(3); print("done 1")
}
