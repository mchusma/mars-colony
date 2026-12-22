// Interface previews. Args: output folder, then screen names (all of them if none are given).
extension Game {
    /// A game partway through, for pictures only.
    static func staged(_ site: String, _ year: Int, seed: UInt64 = 3, until: ((City) -> Bool)? = nil) -> Game {
        var bot = Bot(seed: seed, site: .named(site))
        bot.play(until: year)
        if let until { while !until(bot.city) { bot.city.inbox = []; bot.city.tick() } }
        return Game(showing: bot.city)
    }
}
struct Still: View { let image: NSImage; var body: some View { Image(nsImage: image).resizable().aspectRatio(contentMode: .fill) } }
@MainActor func still(_ s: SCNScene, _ c: SCNNode, _ w: CGFloat, _ h: CGFloat) -> NSImage {
    let r = SCNRenderer(device: MTLCreateSystemDefaultDevice()!, options: nil)
    r.scene = s; r.pointOfView = c
    return r.snapshot(atTime: 1, with: CGSize(width: w * 2.5, height: h * 2.5), antialiasingMode: .multisampling4X)
}
let W: CGFloat = 393, H: CGFloat = 852
struct CityMap: View { let game: Game; let world: CityScene; var body: some View { Color.clear.overlay { Still(image: still(world.scene, world.camera, W, H)) }.clipped() } }
struct SceneBox: View { let scene: SCNScene; let camera: SCNNode; var body: some View { GeometryReader { g in Still(image: still(scene, camera, max(1, g.size.width), max(1, g.size.height))) } } }

@MainActor func draw(_ v: some View, _ name: String) {
    let host = NSHostingView(rootView: v.frame(width: W, height: H).background(.black).environment(\.colorScheme, .dark))
    host.frame = CGRect(x: 0, y: 0, width: W, height: H)
    let win = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
    win.appearance = NSAppearance(named: .darkAqua)
    win.contentView = host
    host.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W * 2.5), pixelsHigh: Int(H * 2.5), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = CGSize(width: W, height: H)
    host.cacheDisplay(in: host.bounds, to: rep)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(CommandLine.arguments[1])/\(name).png"))
    print("drew 1", name)
}
MainActor.assumeIsolated {
    _ = NSApplication.shared
    Planet.map = NSImage(contentsOfFile: ProcessInfo.processInfo.environment["MARS_MAP"]!)
    let want = Set(CommandLine.arguments.dropFirst(2))
    func on(_ n: String, _ f: () -> Void) { if want.isEmpty || want.contains(n) { f() } }
    on("title") { draw(TitleView(game: Game(showing: City(site: .named("AP-1"), seed: 3), title: true)), "title") }
    on("early") {
        let g = Game.staged("AP-1", 2036); g.dismissAll(); g.view.zoom = 5.2; g.tool = .build(.greenhouse)
        draw(GameView(game: g), "early")
    }
    on("launch") { let g = Game.staged("EM-16", 2046, until: { $0.launchOpen }); g.dismissAll(); draw(GameView(game: g), "launch") }
    on("dusk") { let g = Game.staged("EM-16", 2062); g.dismissAll(); g.view.zoom = 7; g.view.hour = 0.28; g.pickFirst(.habitat); draw(GameView(game: g), "dusk") }
    on("tech") { let g = Game.staged("PM-1", 2052); g.dismissAll(); draw(TechView(game: g), "tech") }
    on("night") { let g = Game.staged("AP-9", 2085); g.dismissAll(); g.view.zoom = 9; g.view.hour = 0.5; draw(GameView(game: g), "night") }
    on("story") { let g = Game.staged("AP-1", 2031); draw(GameView(game: g), "story") }
    on("beyond") { let g = Game.staged("AP-9", 2097, until: { $0.launchOpen && $0.wonYear != nil }); g.dismissAll(); draw(BeyondView(game: g, goal: .phobos), "beyond"); draw(BeyondView(game: g, goal: .europa), "europa"); draw(BeyondView(game: g, goal: .earth), "earth") }
}
