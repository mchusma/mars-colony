import SceneKit

/// Draws the colony. Holds no rules: `sync` compares the city with what is on screen and changes the difference.
final class CityScene {
    let scene = SCNScene()
    let camera = SCNNode()
    private let rig = SCNNode()
    private let arm = SCNNode()
    private let town = SCNNode()
    private let cursor = SCNNode()
    private let sun = SCNNode()
    private let rigLight = SCNNode()
    private let ground: SCNNode
    private static let daylight: CGFloat = 1500
    private var parked: [Int: SCNNode] = [:]
    private let fill = SCNNode()
    private var dusty = false
    private var shown: [Int: (key: String, mesh: Mesh, warning: SCNNode?)] = [:]
    private var meshes: [String: Mesh] = [:]
    /// The city is drawn in blocks of 6 by 6 tiles. A block is rebuilt when something in it changes.
    private var blocks: [Int: SCNNode] = [:]
    private var stale: Set<Int> = []
    private var rising: [Int: SCNNode] = [:]    // drawn alone while they pop up
    private var isLive = false
    private var prototypes: [String: SCNNode] = [:]
    private let half = Float(City.size / 2)

    init(city: City) {
        scene.background.contents = hex(0x8a4a30)
        scene.lightingEnvironment.contents = Surfaces.sky()
        scene.lightingEnvironment.intensity = 1.0
        let lens = SCNCamera()
        lens.usesOrthographicProjection = true
        lens.orthographicScale = 6
        lens.zFar = 220
        lens.wantsHDR = true
        lens.wantsExposureAdaptation = false
        lens.bloomIntensity = 0.55
        lens.bloomThreshold = 1.0
        lens.bloomBlurRadius = 8
        lens.saturation = 1.08
        lens.contrast = 0.08
        lens.vignettingIntensity = 0.35
        lens.vignettingPower = 0.8
        camera.camera = lens
        camera.simdPosition = [0, 0, 60]
        arm.simdEulerAngles.x = -0.62
        rig.simdEulerAngles.y = .pi / 4
        arm.addChildNode(camera)
        rig.addChildNode(arm)
        scene.rootNode.addChildNode(rig)

        let light = SCNLight()
        light.type = .directional
        light.color = hex(0xffe0b8)
        light.intensity = Self.daylight
        light.castsShadow = true
        light.shadowMode = .deferred
        light.shadowColor = hex(0x2a1028, 0.62)
        light.shadowMapSize = CGSize(width: 2048, height: 2048)
        light.shadowSampleCount = 8
        light.shadowRadius = 3
        light.shadowBias = 2
        light.orthographicScale = 14
        light.zNear = 1
        light.zFar = 120
        sun.light = light
        // Low and to the left of the camera, so walls that face the player are lit and shadows fall to the right.
        rigLight.addChildNode(sun)
        scene.rootNode.addChildNode(rigLight)

        fill.light = SCNLight()
        fill.light!.type = .ambient
        scene.rootNode.addChildNode(fill)

        ground = Ground.node(city)
        scene.rootNode.addChildNode(ground)
        scene.rootNode.addChildNode(town)

        // A bright frame around the chosen tile.
        let frame = Mesh()
        frame.grounded = false
        for (k, turn) in [Float(0), .pi / 2, .pi, -.pi / 2].enumerated() {
            frame.at(.zero, turn: turn) { frame.box(1.02, 0.02, 0.025, at: [0, 0.01, 0.5 + Float(k) * 0], bevel: 0, 0xffd890, .glow, gain: 1.6) }
        }
        cursor.addChildNode(frame.node())
        cursor.isHidden = true
        cursor.castsShadow = false
        scene.rootNode.addChildNode(cursor)
        fly()
        sync(city)
        isLive = true
        for i in Self.pads(city) { park(city.starship, at: i) }
    }

    func showGrid(_ on: Bool) { Ground.showGrid(on, in: ground) }

    // MARK: Camera

    var zoom: Double {
        get { camera.camera!.orthographicScale }
        set {
            camera.camera!.orthographicScale = min(20, max(2, newValue))
            // Shadows stay crisp up close and still cover the view from afar.
            sun.light!.orthographicScale = min(30, max(5, zoom * 2.1))
        }
    }
    var yaw: Float {
        get { rig.simdEulerAngles.y }
        set { rig.simdEulerAngles.y = newValue }
    }
    /// Slides the view so the ground follows the finger. `perPoint` is world units per screen point.
    func pan(dx: Float, dy: Float, perPoint: Float) {
        let right = SIMD3<Float>(cos(yaw), 0, -sin(yaw)), back = SIMD3<Float>(sin(yaw), 0, cos(yaw))
        var p = rig.simdPosition - right * dx * perPoint - back * dy * perPoint / sin(0.62)
        p = simd_clamp(p, [-half, 0, -half], [half, 0, half])
        rig.simdPosition = p
        rigLight.simdPosition = p
    }

    func tile(from near: SCNVector3, to far: SCNVector3) -> Int? {
        let a = SIMD3<Float>(near), b = SIMD3<Float>(far)
        guard abs(b.y - a.y) > 0.0001 else { return nil }
        let p = a + (b - a) * (-a.y / (b.y - a.y))
        let x = Int((p.x + half + 0.5).rounded(.down)), y = Int((p.z + half + 0.5).rounded(.down))
        guard (0..<City.size).contains(x), (0..<City.size).contains(y) else { return nil }
        return y * City.size + x
    }

    private func place(_ i: Int) -> SIMD3<Float> { [Float(i % City.size) - half, 0, Float(i / City.size) - half] }

    func select(_ i: Int?) {
        cursor.isHidden = i == nil
        if let i { cursor.simdPosition = place(i) + [0, 0.03, 0] }
    }

    // MARK: Blocks

    private func block(_ i: Int) -> Int { i / City.size / 6 * 100 + i % City.size / 6 }

    private func building(_ key: String, _ make: () -> Mesh) -> Mesh {
        if let m = meshes[key] { return m }
        let m = make()
        meshes[key] = m
        return m
    }

    private func rebuild(_ k: Int) {
        let all = Mesh()
        for (i, b) in shown where block(i) == k && rising[i] == nil { all.add(b.mesh, at: place(i)) }
        blocks[k]?.removeFromParentNode()
        blocks[k] = nil
        guard all.triangles > 0 else { return }
        let n = all.node()
        town.addChildNode(n)
        blocks[k] = n
    }

    /// Pops a building up with a little bounce, then folds it into its block.
    private func rise(_ i: Int, _ mesh: Mesh, from: Float) {
        rising[i]?.removeFromParentNode()
        let node = mesh.node()
        node.simdPosition = place(i)
        node.simdScale = [1, from, 1]
        town.addChildNode(node)
        rising[i] = node
        node.runAction(.customAction(duration: 0.45) { n, t in
            let u = Float(t / 0.45) - 1, k = 1 + 2.4 * u * u * u + 1.4 * u * u     // ease out, past the mark and back
            n.simdScale = [0.9 + 0.1 * min(1, k), from + (1 - from) * k, 0.9 + 0.1 * min(1, k)]
        }) {
            DispatchQueue.main.async { [weak self] in
                guard let self, rising[i] === node else { return }
                rising[i] = nil
                rebuild(block(i))
                node.removeFromParentNode()
            }
        }
    }

    // MARK: Sync

    func sync(_ city: City) {
        for i in city.tiles.indices {
            guard let b = city.tiles[i] else {
                if let old = shown.removeValue(forKey: i) { old.warning?.removeFromParentNode(); stale.insert(block(i)) }
                continue
            }
            var key = "\(b.kind.rawValue)-\(b.tier)"
            if b.kind == .corridor {
                let n = City.size
                let open = [i % n < n - 1 ? i + 1 : nil, i % n > 0 ? i - 1 : nil, i / n < n - 1 ? i + n : nil, i / n > 0 ? i - n : nil]
                key += "-" + open.map { $0.flatMap { city.tiles[$0] } == nil ? "0" : "1" }.joined()
            }
            let full = key + (b.online ? "" : "-off")
            if shown[i]?.key == full { continue }
            let isNew = shown[i] == nil
            shown[i]?.warning?.removeFromParentNode()
            let variant = b.kind == .habitat ? (i * 7 + i / City.size * 3) % 6 : 0
            let mesh = building("\(key)/\(variant)") { Models.mesh(b.kind, b.tier, sides: key.suffix(4).map { $0 == "1" }, variant: variant) }
            var light: SCNNode?
            if !b.online {
                light = warning()
                light!.simdPosition += place(i)
                town.addChildNode(light!)
            }
            shown[i] = (full, mesh, light)
            stale.insert(block(i))
            if isLive, b.kind != .corridor { rise(i, mesh, from: isNew ? 0.05 : 0.7) }
        }
        for k in stale { rebuild(k) }
        stale = []
        for (i, ship) in parked where city.tiles[i]?.kind != .pad || !city.tiles[i]!.online {
            ship.removeFromParentNode()
            parked[i] = nil
        }
        // Dust thickens the air and dims the sun.
        scene.fogColor = hex(0xc27a4a)
        scene.fogStartDistance = city.storm > 0 ? 20 : 0
        scene.fogEndDistance = city.storm > 0 ? 110 : 0
        dusty = city.storm > 0
        light()
    }

    // MARK: Day and night

    /// 0 is noon, 0.5 is midnight.
    var hour = 0.0 { didSet { light() } }

    private struct Sky { var at: Double; var sun: V3; var power: Float; var fill: V3; var glow: Float; var sky: Float; var height: Float }
    /// On Mars the day is butterscotch and the sunset is blue: fine dust scatters blue light forward, around the low sun.
    private static let skies: [Sky] = [
        Sky(at: 0.00, sun: [1.00, 0.93, 0.82], power: 1450, fill: [0.72, 0.74, 0.95], glow: 260, sky: 0.95, height: 34),
        Sky(at: 0.17, sun: [1.00, 0.80, 0.55], power: 1350, fill: [0.80, 0.66, 0.92], glow: 260, sky: 0.80, height: 22),
        Sky(at: 0.27, sun: [0.55, 0.76, 1.00], power: 1250, fill: [0.62, 0.56, 0.95], glow: 430, sky: 0.45, height: 13),
        Sky(at: 0.36, sun: [0.50, 0.62, 1.00], power: 520, fill: [0.36, 0.42, 0.95], glow: 560, sky: 0.26, height: 26),
        Sky(at: 0.62, sun: [0.50, 0.62, 1.00], power: 520, fill: [0.36, 0.42, 0.95], glow: 560, sky: 0.26, height: 26),
        Sky(at: 0.72, sun: [0.60, 0.80, 1.00], power: 800, fill: [0.60, 0.52, 1.00], glow: 330, sky: 0.45, height: 13),
        Sky(at: 0.83, sun: [1.00, 0.84, 0.70], power: 1300, fill: [0.80, 0.70, 0.95], glow: 260, sky: 0.80, height: 24),
        Sky(at: 1.00, sun: [1.00, 0.93, 0.82], power: 1450, fill: [0.72, 0.74, 0.95], glow: 260, sky: 0.95, height: 34),
    ]

    private func light() {
        let h = hour - hour.rounded(.down)
        let k = max(1, Self.skies.firstIndex { $0.at >= h } ?? Self.skies.count - 1)
        let a = Self.skies[k - 1], b = Self.skies[k], t = ease(Float(a.at), Float(b.at), Float(h)), dim: Float = dusty ? 0.45 : 1
        func color(_ v: V3) -> PColor { PColor(red: CGFloat(v.x), green: CGFloat(v.y), blue: CGFloat(v.z), alpha: 1) }
        func mix(_ x: Float, _ y: Float) -> Float { x + (y - x) * t }
        sun.light!.color = color(simd_mix(a.sun, b.sun, V3(repeating: t)))
        sun.light!.intensity = CGFloat(mix(a.power, b.power) * dim)
        fill.light!.color = color(simd_mix(a.fill, b.fill, V3(repeating: t)))
        fill.light!.intensity = CGFloat(mix(a.glow, b.glow))
        scene.lightingEnvironment.intensity = CGFloat(mix(a.sky, b.sky))
        sun.simdPosition = [-30, mix(a.height, b.height), 26]
        sun.simdLook(at: rigLight.simdPosition, up: [0, 1, 0], localFront: [0, 0, -1])
    }

    // MARK: Ships

    private static func pads(_ city: City) -> [Int] {
        Array(city.tiles.indices.filter { city.tiles[$0]?.kind == .pad && city.tiles[$0]!.online }.prefix(12))
    }

    @discardableResult private func park(_ version: Starship, at i: Int) -> SCNNode {
        let ship = prototype(version.rawValue) { Models.starship(version) }.clone()
        ship.simdPosition = place(i) + [0, 0.035, 0]
        town.addChildNode(ship)
        parked[i] = ship
        return ship
    }

    /// Ships wait on their pads for the planets to line up. When they do, the old ones leave and new ones arrive.
    func landShips(_ city: City) {
        for (n, i) in Self.pads(city).enumerated() {
            let ground = place(i) + [0, 0.035, 0], high = ground + [0, 17, 0], delay = Double(n) * 0.22
            var wait = delay
            if let old = parked[i] {
                if old.hasActions { continue }      // time is racing by; let this one finish
                wait += 1.7
                old.addChildNode(burn(for: 3))
                let up = SCNAction.move(to: SCNVector3(high), duration: 2.4)
                up.timingMode = .easeIn
                old.runAction(.sequence([.wait(duration: delay), up, .removeFromParentNode()]))
            }
            let ship = park(city.starship, at: i)
            ship.simdPosition = high
            ship.isHidden = true
            let down = SCNAction.move(to: SCNVector3(ground), duration: 2.8)
            down.timingMode = .easeOut
            let version = city.starship
            ship.runAction(.sequence([.wait(duration: wait), .run { [weak self] s in s.isHidden = false; if let self { s.addChildNode(self.burn(version, for: 2.9)) } }, .unhide(), down]))
            let cloud = SCNNode()
            cloud.simdPosition = ground
            town.addChildNode(cloud)
            cloud.runAction(.sequence([.wait(duration: wait + 1.6), .run { $0.addParticleSystem(Self.dust(rate: 160, spread: 1.6)) }, .wait(duration: 1.3),
                                       .run { $0.particleSystems?.first?.birthRate = 0 }, .wait(duration: 2), .removeFromParentNode()]))
        }
    }

    private func burn(_ version: Starship = .v3, for seconds: Double) -> SCNNode {
        let n = prototype("plume-\(version.rawValue)") { Models.plume(version) }.clone()
        n.runAction(.sequence([.group([.wait(duration: seconds), .repeat(.sequence([.scale(to: 1.1, duration: 0.05), .scale(to: 0.88, duration: 0.05)]), count: Int(seconds * 10))]), .removeFromParentNode()]))
        return n
    }

    // MARK: Life

    private static func dust(rate: CGFloat, spread: CGFloat) -> SCNParticleSystem {
        let d = SCNParticleSystem()
        d.birthRate = rate
        d.particleLifeSpan = 1.3
        d.particleSize = 0.16
        d.particleSizeVariation = 0.1
        d.particleVelocity = spread
        d.particleVelocityVariation = spread * 0.5
        d.emittingDirection = SCNVector3(0, 0.12, 0)
        d.spreadingAngle = 88
        d.particleColor = hex(0xd9905c, 0.5)
        d.particleImage = puff
        d.blendMode = .alpha
        d.dampingFactor = 1.6
        d.isLightingEnabled = false
        return d
    }

    private static let puff: CGImage = {
        let c = CGContext(data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let g = CGGradient(colorsSpace: nil, colors: [hex(0xffffff, 0.8).cgColor, hex(0xffffff, 0).cgColor] as CFArray, locations: [0, 1])!
        c.drawRadialGradient(g, startCenter: CGPoint(x: 32, y: 32), startRadius: 0, endCenter: CGPoint(x: 32, y: 32), endRadius: 32, options: [])
        return c.makeImage()!
    }()

    /// Three survey drones on slow rounds.
    private func fly() {
        for k in 0..<3 {
            let hub = SCNNode(), drone = Models.drone()
            hub.simdPosition = [Float(k) * 4 - 4, 1.5 + Float(k) * 0.25, 3 - Float(k) * 3]
            hub.simdEulerAngles.y = Float(k) * 2
            drone.simdPosition = [2.6 + Float(k), 0, 0]
            hub.addChildNode(drone)
            hub.runAction(.repeatForever(.rotateBy(x: 0, y: k % 2 == 0 ? 2 * .pi : -2 * .pi, z: 0, duration: 38 + Double(k) * 9)))
            scene.rootNode.addChildNode(hub)
        }
    }

    private func warning() -> SCNNode {
        let m = Mesh()
        m.grounded = false
        m.ball(0.075, at: .zero, sides: 12, 0xff4a3a, .glow, gain: 2)
        let n = m.node()
        n.simdPosition = [0, 1.15, 0]
        n.runAction(.repeatForever(.sequence([.fadeOpacity(to: 0.2, duration: 0.6), .fadeOpacity(to: 1, duration: 0.6)])))
        return n
    }

    private func prototype(_ key: String, _ make: () -> SCNNode) -> SCNNode {
        if let p = prototypes[key] { return p }
        let n = make()
        prototypes[key] = n
        return n
    }
}
