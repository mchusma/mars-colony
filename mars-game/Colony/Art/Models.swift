import SceneKit

/// Every building and ship, made in code. One tile is one unit wide, and models face +X and +Z, toward the camera.
enum Models {
    // The palette.
    private static let bone = 0xf2e6d2, sand = 0xe8cfa8, clay = 0xe07a5f, stone = 0xc3bfc0, graphite = 0x3d4358
    private static let steel = 0xd5d8dc, copper = 0xe0813f, teal = 0x17a398, amber = 0xffc070, grow = 0xff7cc4, ice = 0x9fe8ff
    private static let navy = 0x3f6fe0, orange = 0xff9a2e, white = 0xfafafa, soil = 0xbd9068

    /// Paint that differs from one plot to the next, so a neighborhood is never one color.
    static let paints = [0xf2705a, 0x2fb5ad, 0xf6bf45, 0x9a86e8, 0x6fcf97, 0x5aa9ee]
    private static var paint = 0xf2705a, paint2 = 0x2fb5ad, paint3 = 0xf6bf45

    static func building(_ kind: Kind, _ tier: Int, sides: [Bool] = [], variant: Int = 0) -> SCNNode { mesh(kind, tier, sides: sides, variant: variant).node() }

    static func mesh(_ kind: Kind, _ tier: Int, sides: [Bool] = [], variant: Int = 0) -> Mesh {
        let m = Mesh()
        (paint, paint2, paint3) = (paints[variant % 6], paints[(variant + 1) % 6], paints[(variant + 2) % 6])
        if kind != .corridor, kind != .pad { slab(m, tier) }
        switch kind {
        case .corridor: corridor(m, sides)
        case .habitat: habitat(m, tier, variant: variant)
        case .solar: solar(m, tier)
        case .well: well(m, tier)
        case .airplant: airplant(m, tier)
        case .lab: lab(m, tier)
        case .greenhouse: greenhouse(m, tier)
        case .refinery: refinery(m, tier)
        case .pad: pad(m, tier)
        case .commons: commons(m, tier)
        case .reactor: reactor(m, tier)
        case .workshop: workshop(m, tier)
        case .clinic: clinic(m, tier)
        case .fab: fab(m, tier)
        }
        return m
    }

    // MARK: Shared parts

    private static func slab(_ m: Mesh, _ t: Int) {
        m.box(0.93, 0.035, 0.93, bevel: 0.015, [0xc9b7a2, 0xc6bdb4, 0xbfc0c6, 0xb4bcca][t], .printed)
        if t > 0 {      // a paved edge and curb lights
            for s in [Float(-1), 1] {
                m.box(0.93, 0.012, 0.03, at: [0, 0.035, s * 0.45], bevel: 0.004, stone)
                m.box(0.03, 0.012, 0.87, at: [s * 0.45, 0.035, 0], bevel: 0.004, stone)
            }
            m.ring(4, phase: .pi / 4) { _ in m.ball(0.013, at: [0, 0.055, 0.625], sides: 6, amber, .glow, gain: 1.6) }
        }
    }

    /// Soil heaped against a wall, the cheapest radiation shield there is.
    private static func berm(_ m: Mesh, _ r: Float, _ h: Float, at p: V3 = .zero) {
        m.lathe([[r * 1.24, 0], [r * 1.15, h * 0.55], [r * 1.05, h * 0.92], [r * 0.95, h]], sides: 26, at: p, soil, .matte)
    }

    private static func airlock(_ m: Mesh, at p: V3, turn: Float, scale: Float = 1) {
        m.at(p, turn: turn, scale: scale) {
            m.vault(0.075, 0.16, sides: 10, 0xe9dcc8, .printed)
            m.vault(0.084, 0.02, at: [0, 0, 0.07], sides: 10, graphite, .matte)
            m.box(0.07, 0.085, 0.01, at: [0, 0, 0.081], bevel: 0.003, orange)
            m.window(0.034, 0.02, at: [0, 0.052, 0.088], lit: 1)
            m.box(0.12, 0.012, 0.07, at: [0, 0, 0.12], bevel: 0.004, stone)
        }
    }

    private static func tank(_ m: Mesh, _ r: Float, at p: V3, _ color: Int = white, band: Int = teal) {
        m.ball(r, at: p + [0, r * 1.28, 0], sides: 18, color, .matte)
        m.torus(r * 1.0, r * 0.05, at: p + [0, r * 1.28, 0], sides: 20, band, .matte)
        m.ring(5) { _ in m.rod(p + [r * 0.92, 0, 0], p + [r * 0.88, r * 1.25, 0], r * 0.055, sides: 5, steel, .metal) }
    }

    private static func silo(_ m: Mesh, _ r: Float, _ h: Float, at p: V3, _ color: Int, _ s: Mesh.Surface = .matte, band: Int? = nil) {
        m.lathe([[r, 0], [r, h], [r * 0.92, h + r * 0.22], [r * 0.6, h + r * 0.42], [0, h + r * 0.5]], sides: 18, at: p, color, s)
        if let band { m.cylinder(r * 1.02, h * 0.14, at: p + [0, h * 0.62, 0], bevel: 0.002, band) }
        m.cylinder(r * 0.16, r * 0.3, at: p + [0, h + r * 0.42, 0], sides: 8, graphite)
    }

    /// Tall fins that shed heat. There is no water to waste on cooling towers.
    private static func radiator(_ m: Mesh, _ w: Float, _ h: Float, at p: V3, turn: Float = 0, hot: Bool = true) {
        m.at(p, turn: turn) {
            m.box(w, h, 0.016, at: [0, 0.03, 0], bevel: 0.004, white)
            for k in 0..<4 {
                let x = (Float(k) / 3 - 0.5) * w * 0.82
                for z in [Float(-0.011), 0.011] { m.box(0.008, h * 0.88, 0.004, at: [x, 0.03 + h * 0.06, z], bevel: 0, hot ? 0xff6a3c : graphite, hot ? .glow : .matte, gain: hot ? 0.8 : 1) }
            }
            m.box(w * 1.05, 0.03, 0.04, bevel: 0.006, graphite)
        }
    }

    private static func dish(_ m: Mesh, _ r: Float, at p: V3, turn: Float) {
        m.cylinder(r * 0.16, r * 0.7, at: p, sides: 10, graphite)
        m.at(p + [0, r * 0.8, 0], turn: turn, tilt: 0.85) {
            m.lathe((0...6).map { k in let x = Float(k) / 6; return [r * x, r * 0.42 * x * x] }.reversed(), sides: 22, white, .matte)
            m.lathe((0...6).map { k in let x = Float(k) / 6; return [r * x, r * 0.42 * x * x - r * 0.04] }, sides: 22, stone, .matte)
            m.ring(3) { _ in m.rod([r * 0.85, r * 0.32, 0], [0, r * 0.85, 0], r * 0.03, sides: 4, graphite, .matte) }
            m.ball(r * 0.09, at: [0, r * 0.85, 0], sides: 8, orange)
        }
    }

    private static func crates(_ m: Mesh, at p: V3, _ n: Int) {
        let spots: [(V3, Int)] = [([0, 0, 0], orange), ([0.075, 0, 0.01], teal), ([0.01, 0.05, 0], bone), ([0.03, 0, 0.075], clay), ([0.1, 0, 0.08], bone)]
        for k in 0..<min(n, spots.count) { m.box(0.062, 0.05, 0.062, at: p + spots[k].0, bevel: 0.006, spots[k].1) }
    }

    private static func rover(_ m: Mesh, at p: V3, turn: Float) {
        m.at(p, turn: turn) {
            m.box(0.075, 0.045, 0.12, at: [0, 0.025, 0], bevel: 0.014, white)
            m.box(0.066, 0.026, 0.035, at: [0, 0.045, 0.044], bevel: 0.01, 0x20303c, .panel)
            m.box(0.05, 0.008, 0.05, at: [0, 0.07, -0.025], bevel: 0.002, orange)
            for x in [Float(-0.042), 0.042] { for z in [Float(-0.042), 0, 0.042] {
                m.at([x, 0.02, z], simd_quatf(angle: .pi / 2, axis: [0, 0, 1])) { m.cylinder(0.02, 0.014, at: [0, -0.007, 0], sides: 10, bevel: 0.003, graphite) }
            } }
        }
    }

    /// A printed dome with a window band, ribs and a glass cupola.
    private static func printedDome(_ m: Mesh, _ r: Float, at p: V3, _ color: Int = bone, cupola: Bool = true) {
        berm(m, r, r * 0.3, at: p)
        m.dome(r, at: p, squash: 0.92, sides: 28, steps: 10, color, .printed)
        m.at(p) {
            m.ring(8, phase: 0.2) { _ in      // ribs
                for k in 1..<6 {
                    let a = Float(k) * 0.2 + 0.1, b = a + 0.2
                    m.rod([cos(a) * r * 1.005, sin(a) * r * 0.925, 0], [cos(b) * r * 1.005, sin(b) * r * 0.925, 0], r * 0.026, sides: 4, white, .matte)
                }
            }
            m.windows(round: r * cos(0.5), y: r * 0.92 * sin(0.44), count: 8, r * 0.26, r * 0.15, lean: 0.5, lit: 0.9)
            if cupola {
                m.cylinder(r * 0.3, r * 0.1, at: [0, r * 0.87, 0], sides: 16, graphite)
                m.dome(r * 0.24, at: [0, r * 0.95, 0], squash: 0.75, sides: 14, steps: 5, amber, .glow, gain: 0.95)
                m.ring(6) { _ in m.rod([r * 0.25, r * 0.95, 0], [r * 0.12, r * 1.12, 0], r * 0.02, sides: 4, graphite, .matte) }
            }
        }
    }

    /// A tapering tower, lit floor by floor, with a garden under glass at the top.
    private static func tower(_ m: Mesh, _ r: Float, _ h: Float, at p: V3, _ color: Int, sides: Int = 20) {
        func radius(_ y: Float) -> Float { let t = y / h; return r * (1 - 0.32 * t * t) }
        m.lathe((0...8).map { k in let y = h * Float(k) / 8; return [radius(y), y] }, sides: sides, at: p, color, .matte)
        m.cylinder(r * 1.18, 0.05, at: p, sides: sides, stone, .printed)
        m.at(p) {
            var y: Float = 0.085, floor = 0
            while y < h - 0.05 {
                m.windows(round: radius(y + 0.02), y: y, count: max(8, Int(r * 75)), 0.026, 0.032, lit: 0.72, floor % 5 == 3 ? 0xffe6c0 : amber)
                m.band(radius(y - 0.012), 0.008, at: [0, y - 0.016, 0], sides: sides, stone)
                y += 0.058; floor += 1
            }
            let top = radius(h)
            m.cylinder(top * 1.12, 0.02, at: [0, h, 0], sides: sides, stone)
            for k in 0..<4 { let a = Float(k) * 1.6; m.bush(top * 0.36, at: [cos(a) * top * 0.5, h + 0.02, sin(a) * top * 0.5]) }
            m.dome(top * 1.0, at: [0, h + 0.02, 0], sides: 16, steps: 5, 0xcfeee8, .glass)
            m.lattice(top * 1.0, at: [0, h + 0.02, 0], thick: 0.0035, white)
        }
    }

    // MARK: Corridor

    private static func corridor(_ m: Mesh, _ sides: [Bool]) {
        // sides: +X, -X, +Z, -Z
        let r: Float = 0.105, tube = 0xf3ead9
        func stretch(_ turn: Float, _ from: Float, _ to: Float) {
            m.at(.zero, turn: turn) {
                let l = to - from, mid = (from + to) / 2
                m.vault(r * 1.5, l, at: [0, -0.02, mid], rise: 0.42, sides: 8, soil, .matte, ends: false)
                m.vault(r, l, at: [0, 0, mid], sides: 14, tube, .printed, ends: false)
                let ribs = Int((l / 0.125).rounded())
                for k in 0..<ribs { m.vault(r * 1.09, 0.022, at: [0, 0, from + (Float(k) + 0.5) * l / Float(ribs)], sides: 12, stone, .matte) }
                m.box(0.026, 0.006, l * 0.98, at: [0, r - 0.001, mid], bevel: 0, amber, .glow, gain: 1.15)
            }
        }
        let open = sides.count == 4 ? sides : [false, false, false, false]
        switch open {
        case [true, true, false, false]: stretch(.pi / 2, -0.5, 0.5)
        case [false, false, true, true]: stretch(0, -0.5, 0.5)
        default:
            for (k, turn) in [Float.pi / 2, -.pi / 2, 0, .pi].enumerated() where open[k] { stretch(turn, 0.1, 0.5) }
            berm(m, 0.17, 0.05)
            m.lathe([[0.17, 0], [0.17, 0.075], [0.155, 0.105], [0.09, 0.15], [0.07, 0.155]], sides: 24, tube, .printed)
            m.torus(0.168, 0.009, at: [0, 0.08, 0], sides: 24, stone, .matte)
            m.windows(round: 0.166, y: 0.034, count: 12, 0.03, 0.026, lit: 0.8)
            m.cylinder(0.075, 0.018, at: [0, 0.148, 0], sides: 16, graphite)
            m.dome(0.056, at: [0, 0.162, 0], squash: 0.6, sides: 14, steps: 4, amber, .glow, gain: 1.05)
        }
    }

    // MARK: Homes

    private static func habitat(_ m: Mesh, _ t: Int, variant: Int) {
        switch t {
        case 0:
            printedDome(m, 0.27, at: [-0.08, 0.03, -0.08], paint)
            airlock(m, at: [0.13, 0.03, 0.13], turn: .pi / 4)
            printedDome(m, 0.115, at: [0.3, 0.03, -0.24], paint2, cupola: false)
            m.rod([0.08, 0.09, -0.15], [0.26, 0.08, -0.24], 0.045, sides: 10, 0xe6d5bd, .printed)
            tank(m, 0.06, at: [-0.33, 0.03, 0.29])
            tank(m, 0.045, at: [-0.2, 0.03, 0.35], sand, band: orange)
            m.rod([0.36, 0.03, 0.05], [0.36, 0.42, 0.05], 0.007, graphite, .matte)
            m.ball(0.014, at: [0.36, 0.43, 0.05], sides: 6, 0xff5a40, .glow, gain: 1.6)
            rover(m, at: [0.34, 0.035, 0.32], turn: 0.5)
        case 1:
            printedDome(m, 0.215, at: [-0.19, 0.03, -0.2], paint)
            printedDome(m, 0.17, at: [0.24, 0.03, -0.22], paint2)
            printedDome(m, 0.165, at: [-0.24, 0.03, 0.23], paint3)
            m.rod([0.02, 0.08, -0.2], [0.1, 0.08, -0.21], 0.05, sides: 10, 0xe6d5bd, .printed)
            m.rod([-0.21, 0.08, 0.0], [-0.22, 0.08, 0.09], 0.05, sides: 10, 0xe6d5bd, .printed)
            // A shared garden under glass.
            m.cylinder(0.19, 0.045, at: [0.2, 0.03, 0.2], sides: 24, stone, .printed)
            m.cylinder(0.165, 0.052, at: [0.2, 0.03, 0.2], sides: 24, 0x5c8a45)
            m.tree(0.15, at: [0.16, 0.08, 0.16]); m.tree(0.12, at: [0.27, 0.08, 0.2]); m.tree(0.13, at: [0.2, 0.08, 0.28])
            m.dome(0.175, at: [0.2, 0.07, 0.2], sides: 24, 0xc8f0ea, .glass)
            m.lattice(0.177, at: [0.2, 0.07, 0.2], thick: 0.004, white)
        case 2:
            // Stepped rings of homes, each roof a terrace.
            var y: Float = 0.03
            for (k, r) in [Float(0.42), 0.335, 0.25, 0.165].enumerated() {
                let h: Float = k == 0 ? 0.14 : 0.125
                m.lathe([[r, 0], [r, h - 0.01], [r - 0.012, h], [0, h]], sides: 32, at: [0, y, 0], [white, paint, white, paint2][k], .printed)
                m.at([0, y, 0]) {
                    m.windows(round: r, y: 0.05, count: Int(r * 62), 0.036, 0.042, lit: 0.78)
                    m.torus(r - 0.008, 0.009, at: [0, h, 0], sides: 32, stone)
                    let n = Int(r * 34)
                    m.ring(n, phase: Float(k)) { j in if j % 3 != 0 { m.bush(0.021, at: [r - 0.035, h, 0]) } }
                }
                y += h
            }
            m.bush(0.05, at: [0.03, y, 0.02]); m.tree(0.1, at: [-0.05, y, -0.03]); m.tree(0.08, at: [0.0, y, 0.07])
            m.dome(0.135, at: [0, y, 0], sides: 20, steps: 6, 0xc8f0ea, .glass)
            m.lattice(0.137, at: [0, y, 0], thick: 0.0035, white)
            airlock(m, at: [0.31, 0.03, 0.31], turn: .pi / 4, scale: 1.1)
        default:
            // Move floors between towers to vary the roofline at the same geometry budget.
            let heights: [V3] = [[1.50, 0.76, 0.66], [0.95, 1.29, 0.68], [1.02, 0.78, 1.12],
                                 [1.26, 0.98, 0.68], [1.12, 1.16, 0.64], [1.35, 0.71, 0.86]]
            let h = heights[variant % heights.count]
            tower(m, 0.17, h.x, at: [-0.2, 0.03, -0.2], paint)
            tower(m, 0.145, h.y, at: [0.23, 0.03, -0.19], white)
            tower(m, 0.135, h.z, at: [-0.2, 0.03, 0.23], paint2)
            for (a, b) in [(V3(-0.1, 0.62, -0.2), V3(0.14, 0.62, -0.19)), (V3(-0.2, 0.46, -0.08), V3(-0.2, 0.46, 0.13))] {
                m.rod(a, b, 0.028, sides: 10, white, .matte)
                m.rod(a + [0, 0.004, 0], b + [0, 0.004, 0], 0.0285, sides: 6, amber, .glow, gain: 0.8)
            }
            m.cylinder(0.17, 0.05, at: [0.22, 0.03, 0.22], sides: 24, stone, .printed)
            m.cylinder(0.15, 0.056, at: [0.22, 0.03, 0.22], sides: 24, 0x5c8a45)
            for k in 0..<5 { let a = Float(k) * 1.256; m.tree(0.13, at: [0.22 + cos(a) * 0.085, 0.085, 0.22 + sin(a) * 0.085]) }
            m.dome(0.16, at: [0.22, 0.075, 0.22], sides: 24, 0xc8f0ea, .glass)
            m.lattice(0.162, at: [0.22, 0.075, 0.22], thick: 0.004, white)
        }
    }

    // MARK: Power

    private static func solar(_ m: Mesh, _ t: Int) {
        func table(_ p: V3, _ w: Float, _ d: Float, _ h: Float) {
            for x in [-w * 0.3, w * 0.3] {
                m.rod(p + [x, 0, 0], p + [x, h, 0], 0.008, sides: 6, steel, .metal)
                m.rod(p + [x, h * 0.3, 0], p + [x, h - 0.03, 0.06], 0.005, sides: 4, steel, .metal)
            }
            m.at(p + [0, h, 0], tilt: 0.5) {
                m.box(w, 0.012, d, bevel: 0.003, steel, .metal)
                m.box(w * 0.97, 0.008, d * 0.95, at: [0, 0.008, 0], bevel: 0, navy, .panel)
            }
        }
        switch t {
        case 0:
            for x in [Float(-0.22), 0.22] { for z in [Float(-0.27), 0.1] { table([x, 0.03, z], 0.4, 0.27, 0.15) } }
            m.box(0.12, 0.09, 0.07, at: [-0.33, 0.03, 0.38], white)
            m.window(0.05, 0.012, at: [-0.33, 0.08, 0.417], lit: 1, 0x8dffb0)
            m.pipe([[-0.26, 0.05, 0.38], [0.3, 0.05, 0.38], [0.3, 0.05, 0.2]], 0.007, graphite, .matte)
        case 1:
            for x in [Float(-0.225), 0.225] { for z in [Float(-0.33), -0.05, 0.23] { table([x, 0.03, z], 0.43, 0.23, 0.17) } }
            for x in [Float(-0.3), -0.18] { m.box(0.1, 0.1, 0.07, at: [x, 0.03, 0.4], white); m.window(0.04, 0.012, at: [x, 0.09, 0.437], lit: 1, 0x8dffb0) }
        case 2:
            // Two decks of panels over a battery hall.
            m.box(0.8, 0.13, 0.7, at: [0, 0.03, 0], bone)
            m.at([0, 0, 0]) { m.windows(box: 0.8, 0.7, y: 0.08, each: 0.09, 0.05, 0.022, lit: 0.9, 0x8dffb0) }
            for z in [Float(-0.28), -0.0, 0.28] { for x in [Float(-0.215), 0.215] { table([x, 0.16, z], 0.41, 0.25, 0.14) } }
        default:
            // Mirrors that all look at one bright tower.
            m.lathe([[0.075, 0], [0.045, 0.3], [0.04, 0.8], [0.055, 0.86]], sides: 16, at: [0, 0.03, 0], bone, .printed)
            m.cylinder(0.062, 0.13, at: [0, 0.89, 0], sides: 16, 0xfff0c8, .glow, gain: 2.2)
            m.cylinder(0.07, 0.03, at: [0, 1.02, 0], sides: 16, graphite)
            for (count, r) in [(9, Float(0.2)), (15, 0.32), (20, 0.42)] {
                m.ring(count, phase: r * 7) { _ in
                    m.rod([0, 0.03, r], [0, 0.09, r], 0.006, sides: 4, graphite, .matte)
                    m.at([0, 0.1, r], tilt: -0.75) {
                        m.box(0.085, 0.008, 0.085, bevel: 0.002, steel, .metal)
                        m.box(0.08, 0.005, 0.08, at: [0, 0.006, 0], bevel: 0, 0x7fa6e8, .panel)
                    }
                }
            }
        }
    }

    private static func reactor(_ m: Mesh, _ t: Int) {
        func core(_ p: V3, _ s: Float) {
            m.at(p, scale: s) {
                berm(m, 0.17, 0.1)
                m.lathe([[0.165, 0], [0.165, 0.18], [0.15, 0.21], [0.07, 0.26], [0.07, 0.34], [0.05, 0.36], [0, 0.36]], sides: 24, white, .matte)
                m.torus(0.166, 0.01, at: [0, 0.17, 0], orange)
                m.cylinder(0.172, 0.022, at: [0, 0.11, 0], sides: 24, bevel: 0.002, ice, .glow, gain: 1.5)
                m.ring(8) { _ in m.box(0.012, 0.19, 0.03, at: [0.172, 0, 0], bevel: 0.003, stone) }
            }
        }
        switch t {
        case 0:
            // After KRUSTY: a buried core under an umbrella of radiators.
            core([0, 0.03, 0], 1)
            m.rod([0, 0.35, 0], [0, 0.5, 0], 0.02, graphite, .matte)
            m.ring(8) { _ in
                m.at([0, 0.47, 0.2], tilt: 0.28) {
                    m.box(0.115, 0.01, 0.25, bevel: 0.003, white)
                    m.box(0.012, 0.004, 0.22, at: [0, 0.01, 0], bevel: 0, 0xff6a3c, .glow, gain: 0.9)
                }
            }
            m.box(0.14, 0.1, 0.09, at: [0.32, 0.03, 0.34], bone); m.window(0.06, 0.02, at: [0.32, 0.08, 0.387], lit: 1, ice)
        case 1:
            core([-0.18, 0.03, -0.18], 1); core([0.2, 0.03, 0.02], 0.85)
            for k in 0..<4 { radiator(m, 0.2, 0.26, at: [-0.33 + Float(k) * 0.05, 0.03, 0.3], turn: .pi / 2) }
            radiator(m, 0.34, 0.24, at: [0.22, 0.03, -0.36]); m.box(0.2, 0.12, 0.13, at: [0.27, 0.03, 0.34], bone)
            m.at([0.27, 0, 0.34]) { m.windows(box: 0.2, 0.13, y: 0.09, each: 0.05, 0.03, 0.03, lit: 0.9) }
        case 2:
            berm(m, 0.27, 0.1, at: [-0.1, 0.03, -0.1])
            m.lathe([[0.26, 0], [0.26, 0.24]], sides: 32, at: [-0.1, 0.03, -0.1], white, .matte)
            m.dome(0.26, at: [-0.1, 0.27, -0.1], squash: 0.8, sides: 32, white, .matte)
            m.cylinder(0.266, 0.03, at: [-0.1, 0.2, -0.1], sides: 32, bevel: 0.002, ice, .glow, gain: 1.5)
            m.at([-0.1, 0.03, -0.1]) { m.ring(12) { _ in m.box(0.016, 0.25, 0.03, at: [0.268, 0, 0], bevel: 0.004, stone) } }
            for k in 0..<5 { radiator(m, 0.24, 0.34, at: [0.38, 0.03, -0.36 + Float(k) * 0.085], turn: 0) }
            for k in 0..<6 { radiator(m, 0.2, 0.3, at: [-0.36 + Float(k) * 0.08, 0.03, 0.34], turn: .pi / 2) }
            silo(m, 0.07, 0.22, at: [0.27, 0.03, 0.3], bone, band: orange)
        default:
            for (x, z, r) in [(-0.2, -0.2, 0.22), (0.24, -0.22, 0.18), (-0.22, 0.24, 0.18)] as [(Float, Float, Float)] {
                m.lathe([[r, 0], [r, 0.36]], sides: 30, at: [x, 0.03, z], white, .matte)
                m.dome(r, at: [x, 0.39, z], squash: 0.85, sides: 30, white, .matte)
                m.cylinder(r * 1.02, 0.035, at: [x, 0.3, z], sides: 30, bevel: 0.002, ice, .glow, gain: 1.6)
                m.cylinder(r * 1.015, 0.012, at: [x, 0.18, z], sides: 30, bevel: 0.002, orange)
                m.at([x, 0.03, z]) { m.ring(10) { _ in m.box(0.014, 0.37, 0.026, at: [r * 1.01, 0, 0], bevel: 0.003, stone) } }
            }
            for k in 0..<5 { radiator(m, 0.26, 0.58, at: [0.24, 0.03, 0.1 + Float(k) * 0.075]) }
        }
    }

    // MARK: Water and air

    private static func derrick(_ m: Mesh, _ w: Float, _ h: Float, at p: V3) {
        m.at(p) {
            let top = w * 0.22, legs: [(Float, Float)] = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
            func leg(_ k: Int, _ y: Float) -> V3 { let r = w + (top - w) * y / h; return [legs[k % 4].0 * r, y, legs[k % 4].1 * r] }
            for k in 0..<4 {
                m.rod(leg(k, 0), leg(k, h), 0.011, sides: 5, orange, .matte)
                let bays = 4
                for b in 0..<bays {
                    let y0 = h * Float(b) / Float(bays), y1 = h * Float(b + 1) / Float(bays)
                    m.rod(leg(k, y0), leg(k + 1, y1), 0.0055, sides: 4, 0xc87a28, .matte)
                    m.rod(leg(k, y1), leg(k + 1, y1), 0.0065, sides: 4, 0xc87a28, .matte)
                }
            }
            m.box(top * 2.8, 0.03, top * 2.8, at: [0, h, 0], graphite)
            m.rod([0, 0, 0], [0, h, 0], 0.013, sides: 8, steel, .metal)
            m.box(0.06, 0.07, 0.06, at: [0, h * 0.42, 0], bevel: 0.01, white)
            m.cylinder(w * 0.6, 0.02, sides: 16, 0xdff4ff)
            m.ball(0.014, at: [0, h + 0.045, 0], sides: 6, 0xff5a40, .glow, gain: 1.8)
        }
    }

    private static func well(_ m: Mesh, _ t: Int) {
        let blue = 0x4cc4e6
        switch t {
        case 0:
            derrick(m, 0.14, 0.62, at: [-0.17, 0.03, -0.17])
            tank(m, 0.13, at: [0.24, 0.03, 0.02], blue)
            m.pipe([[-0.1, 0.06, -0.05], [-0.1, 0.06, 0.14], [0.16, 0.06, 0.14]], 0.016, blue, .matte)
            m.box(0.24, 0.13, 0.15, at: [-0.2, 0.03, 0.3], bone)
            m.at([-0.2, 0, 0.3]) { m.windows(box: 0.24, 0.15, y: 0.085, each: 0.07, 0.04, 0.035, lit: 0.9) }
        case 1:
            derrick(m, 0.13, 0.72, at: [-0.22, 0.03, -0.2])
            silo(m, 0.13, 0.26, at: [0.24, 0.03, -0.2], blue, band: teal); silo(m, 0.13, 0.26, at: [0.24, 0.03, 0.1], blue, band: teal)
            tank(m, 0.1, at: [-0.05, 0.03, 0.28], white)
            m.pipe([[-0.2, 0.07, -0.05], [-0.2, 0.07, 0.1], [0.12, 0.07, 0.1]], 0.018, blue, .matte)
            m.pipe([[0.24, 0.07, 0.23], [0.24, 0.07, 0.34], [0.05, 0.07, 0.34]], 0.016, steel)
        case 2:
            derrick(m, 0.12, 0.8, at: [-0.26, 0.03, -0.26])
            for (x, z) in [(0.02, -0.28), (0.3, -0.28), (0.3, 0.0), (0.02, 0.0)] as [(Float, Float)] { silo(m, 0.125, 0.4, at: [x, 0.03, z], blue, band: teal) }
            m.box(0.74, 0.15, 0.2, at: [0, 0.03, 0.3], bone)
            m.at([0, 0, 0.3]) { m.windows(box: 0.74, 0.2, y: 0.095, each: 0.07, 0.042, 0.042) }
            m.pipe([[-0.26, 0.08, -0.12], [-0.26, 0.08, 0.1], [-0.1, 0.08, 0.1], [-0.1, 0.08, 0.2]], 0.02, steel)
        default:
            // A melt plant: reservoirs under glass and a ring of towers.
            m.cylinder(0.27, 0.12, at: [0.1, 0.03, 0.1], sides: 32, stone, .printed)
            m.cylinder(0.245, 0.004, at: [0.1, 0.147, 0.1], sides: 32, bevel: 0, 0x2f9fc0, .panel)
            m.dome(0.255, at: [0.1, 0.15, 0.1], squash: 0.6, sides: 28, 0xc8f0ff, .glass)
            m.at([0.1, 0.03, 0.1]) { m.windows(round: 0.27, y: 0.04, count: 20, 0.04, 0.04, lit: 0.85, ice) }
            derrick(m, 0.11, 0.95, at: [-0.3, 0.03, -0.3])
            for (x, z, h) in [(-0.04, -0.33, 0.62), (0.2, -0.33, 0.62), (-0.33, -0.04, 0.5), (-0.33, 0.2, 0.5)] as [(Float, Float, Float)] { silo(m, 0.1, h, at: [x, 0.03, z], blue, band: teal) }
        }
    }

    private static func fan(_ m: Mesh, _ r: Float, at p: V3) {
        m.at(p) {
            m.lathe([[r, 0], [r * 1.08, 0.06], [r, 0.075], [r * 0.92, 0.06], [r * 0.92, 0.02]], sides: 22, white, .matte)
            m.cylinder(r * 0.93, 0.012, sides: 22, graphite)
            m.ring(7) { _ in m.at([0, 0.04, 0], simd_quatf(angle: 0.35, axis: [0, 0, 1])) { m.box(r * 0.26, 0.006, r * 0.78, at: [0, 0, r * 0.46], bevel: 0.001, 0x8f97a0, .metal) } }
            m.cylinder(r * 0.17, 0.06, sides: 12, orange)
        }
    }

    private static func airplant(_ m: Mesh, _ t: Int) {
        let h: Float = [0.16, 0.18, 0.24, 0.34][t]
        switch t {
        case 0:
            m.box(0.44, h, 0.4, at: [-0.16, 0.03, -0.16], bevel: 0.025, 0x5aa9ee)
            fan(m, 0.15, at: [-0.16, 0.03 + h, -0.16])
            m.at([-0.16, 0.03, -0.16]) { m.windows(box: 0.44, 0.4, y: 0.06, each: 0.09, 0.05, 0.035) }
            tank(m, 0.12, at: [0.28, 0.03, -0.16], white, band: 0x5aa9ee); silo(m, 0.06, 0.32, at: [-0.28, 0.03, 0.26], 0x8fd8ff, band: 0x3f6fe0); silo(m, 0.06, 0.32, at: [-0.12, 0.03, 0.26], 0x8fd8ff, band: 0x3f6fe0)
            m.pipe([[0.06, 0.1, -0.1], [0.28, 0.1, 0.05], [0.28, 0.1, 0.26], [-0.06, 0.1, 0.26]], 0.015, copper)
            crates(m, at: [0.24, 0.035, 0.32], 3)
        case 1:
            m.box(0.8, h, 0.4, at: [0, 0.03, -0.2], bevel: 0.025, 0x5aa9ee)
            for x in [Float(-0.2), 0.2] { fan(m, 0.165, at: [x, 0.03 + h, -0.2]) }
            m.at([0, 0.03, -0.2]) { m.windows(box: 0.8, 0.4, y: 0.07, each: 0.09, 0.05, 0.04) }
            tank(m, 0.125, at: [0.27, 0.03, 0.22]); tank(m, 0.125, at: [-0.02, 0.03, 0.22])
            silo(m, 0.065, 0.42, at: [-0.27, 0.03, 0.16], 0x8fd8ff, band: 0x3f6fe0); silo(m, 0.065, 0.42, at: [-0.27, 0.03, 0.33], 0x8fd8ff, band: 0x3f6fe0)
        case 2:
            m.box(0.84, h, 0.5, at: [0, 0.03, -0.17], bevel: 0.03, 0x5aa9ee)
            for x in [Float(-0.28), 0, 0.28] { for z in [Float(-0.29), -0.05] { fan(m, 0.11, at: [x, 0.03 + h, z]) } }
            m.at([0, 0.03, -0.17]) { m.windows(box: 0.84, 0.5, y: 0.07, each: 0.08, 0.045, 0.04); m.windows(box: 0.84, 0.5, y: 0.15, each: 0.08, 0.045, 0.04) }
            for x in [Float(-0.32), -0.17] { silo(m, 0.065, 0.55, at: [x, 0.03, 0.28], 0x8fd8ff, band: 0x3f6fe0) }
            tank(m, 0.12, at: [0.02, 0.03, 0.28]); tank(m, 0.12, at: [0.3, 0.03, 0.28])
        default:
            m.lathe([[0.4, 0], [0.38, h], [0.35, h + 0.03], [0, h + 0.03]], sides: 36, at: [0, 0.03, 0], 0x5aa9ee, .matte)
            m.at([0, 0.03, 0]) {
                for y in [Float(0.07), 0.15, 0.23] { m.windows(round: 0.395 - y * 0.05, y: y, count: 30, 0.045, 0.042) }
                m.ring(6) { _ in fan(m, 0.1, at: [0.24, h + 0.03, 0]) }
            }
            m.lathe([[0.1, 0], [0.075, 0.35], [0.09, 0.62]], sides: 20, at: [0, 0.03 + h, 0], white, .matte)
            m.cylinder(0.092, 0.04, at: [0, 0.98, 0], sides: 20, bevel: 0.002, ice, .glow, gain: 1.5); fan(m, 0.09, at: [0, 1.02, 0])
        }
    }

    // MARK: Learning and care

    private static func lab(_ m: Mesh, _ t: Int) {
        switch t {
        case 0:
            m.at([-0.06, 0.03, -0.12], turn: .pi / 2) {
                m.vault(0.16, 0.62, rise: 1, sides: 18, white, .matte)
                for z in [Float(-0.3), -0.1, 0.1, 0.3] { m.vault(0.167, 0.022, at: [0, 0, z], sides: 16, 0x8a6ff0, .matte) }
            }
            for x in [Float(-0.26), -0.06, 0.14] { m.at([x, 0.09, 0.037], tilt: -0.35) { m.window(0.1, 0.055, at: [0, 0, 0.003], lit: 1, 0xbff0ff) } }
            dish(m, 0.15, at: [0.26, 0.03, 0.27], turn: 0.9)
            m.cylinder(0.05, 0.12, at: [-0.3, 0.03, 0.3], sides: 12, bone); m.dome(0.05, at: [-0.3, 0.15, 0.3], sides: 12, graphite)
            rover(m, at: [-0.06, 0.035, 0.3], turn: 1.8)
        case 1:
            m.box(0.56, 0.22, 0.42, at: [-0.14, 0.03, -0.18], bevel: 0.03, white)
            m.at([-0.14, 0.03, -0.18]) { m.windows(box: 0.56, 0.42, y: 0.05, each: 0.075, 0.055, 0.045, lit: 0.9, 0xbff0ff); m.windows(box: 0.56, 0.42, y: 0.135, each: 0.075, 0.055, 0.045, lit: 0.8, 0xbff0ff) }
            m.box(0.58, 0.014, 0.44, at: [-0.14, 0.142, -0.18], bevel: 0.002, 0x8a6ff0)
            m.cylinder(0.13, 0.05, at: [-0.25, 0.25, -0.2], sides: 20, graphite); m.dome(0.12, at: [-0.25, 0.3, -0.2], sides: 20, white)
            m.box(0.03, 0.125, 0.05, at: [-0.2, 0.3, -0.115], graphite)
            dish(m, 0.19, at: [0.27, 0.03, 0.22], turn: 0.9)
            m.at([-0.2, 0.03, 0.27], turn: .pi / 2) { m.vault(0.1, 0.34, sides: 14, 0xc8f0ea, .glass); for z in [Float(-0.1), 0, 0.1] { m.bush(0.04, at: [0, 0, z]) } }
        case 2:
            // A ring of labs around a courtyard.
            m.lathe([[0.4, 0], [0.4, 0.24], [0.385, 0.255], [0.245, 0.255], [0.23, 0.24], [0.23, 0]], sides: 40, at: [0, 0.03, 0], white, .matte)
            m.at([0, 0.03, 0]) {
                for y in [Float(0.05), 0.14] { m.windows(round: 0.4, y: y, count: 30, 0.058, 0.05, lit: 0.85, 0xbff0ff) }
                m.torus(0.4, 0.008, at: [0, 0.12, 0], sides: 40, 0x8a6ff0)
                m.ring(10) { k in m.box(0.07, 0.02, 0.05, at: [0.315, 0.255, 0], bevel: 0.004, k % 2 == 0 ? stone : navy, k % 2 == 0 ? .matte : .panel) }
            }
            m.cylinder(0.22, 0.03, at: [0, 0.03, 0], sides: 30, 0x5c8a45); m.tree(0.14, at: [0.1, 0.06, 0.08]); m.tree(0.12, at: [-0.11, 0.06, 0.09])
            dish(m, 0.2, at: [-0.02, 0.1, -0.05], turn: 0.8)
        default:
            m.lathe([[0.38, 0], [0.38, 0.16], [0.36, 0.18], [0, 0.18]], sides: 36, at: [0, 0.03, 0], white, .matte)
            m.at([0, 0.03, 0]) { m.windows(round: 0.38, y: 0.06, count: 28, 0.058, 0.06, lit: 0.9, 0xbff0ff) }
            m.lathe([[0.14, 0], [0.105, 0.3], [0.105, 0.72], [0.13, 0.82]], sides: 24, at: [0, 0.2, 0], white, .matte)
            for (y, r) in [(0.42, 0.24), (0.62, 0.2), (0.82, 0.16)] as [(Float, Float)] {
                m.torus(r, 0.028, at: [0, y, 0], sides: 32, white)
                m.torus(r + 0.022, 0.01, at: [0, y, 0], sides: 32, 0xbff0ff, .glow, gain: 1.4)
                m.ring(4, phase: y) { _ in m.rod([0.1, y, 0], [r, y, 0], 0.012, sides: 6, 0x8a6ff0, .matte) }
            }
            m.dome(0.15, at: [0, 1.02, 0], sides: 22, white); m.box(0.035, 0.155, 0.06, at: [0.03, 1.02, 0.1], graphite)
            dish(m, 0.11, at: [0.27, 0.21, 0.13], turn: 0.9)
        }
    }

    private static func clinic(_ m: Mesh, _ t: Int) {
        let mint = 0xa8f5dc
        func cross(_ p: V3, _ s: Float) {
            m.cylinder(s * 0.85, 0.012, at: p, sides: 28, teal)
            m.box(s * 1.15, 0.01, s * 0.38, at: p + [0, 0.011, 0], bevel: 0, white, .glow, gain: 0.95)
            m.box(s * 0.38, 0.0101, s * 1.15, at: p + [0, 0.011, 0], bevel: 0, white, .glow, gain: 0.95)
        }
        func ward(_ w: Float, _ h: Float, _ d: Float, at p: V3) {
            m.box(w, h, d, at: p, bevel: 0.035, white)
            m.at(p) {
                var y: Float = 0.055
                while y < h - 0.05 { m.windows(box: w - 0.04, d, y: y, each: 0.07, 0.055, 0.045, lit: 0.85, mint); y += 0.085 }
            }
            m.box(w * 0.94, 0.012, d * 0.94, at: p + [0, h, 0], bevel: 0.004, 0xdfe9e4)
        }
        switch t {
        case 0:
            ward(0.62, 0.17, 0.4, at: [-0.06, 0.03, -0.18]); cross([-0.06, 0.212, -0.18], 0.13)
            m.at([-0.18, 0.03, 0.2]) { m.vault(0.12, 0.34, sides: 16, white, .matte); m.vault(0.126, 0.03, at: [0, 0, 0.12], sides: 14, teal, .matte); m.window(0.1, 0.07, at: [0, 0.015, 0.171], lit: 1, mint) }
            rover(m, at: [0.22, 0.035, 0.25], turn: 0.3)
        case 1:
            ward(0.4, 0.34, 0.4, at: [-0.2, 0.03, -0.2]); ward(0.36, 0.2, 0.7, at: [0.22, 0.03, -0.05]); cross([-0.2, 0.383, -0.2], 0.14)
            m.cylinder(0.12, 0.03, at: [-0.2, 0.03, 0.25], sides: 20, 0x5c8a45); m.tree(0.16, at: [-0.23, 0.06, 0.24]); m.tree(0.12, at: [-0.14, 0.06, 0.28])
        case 2:
            ward(0.84, 0.26, 0.34, at: [0, 0.03, -0.24]); ward(0.32, 0.26, 0.8, at: [0, 0.03, 0]); ward(0.3, 0.5, 0.3, at: [0, 0.03, -0.2]); cross([0, 0.545, -0.2], 0.12)
            for x in [Float(-0.3), 0.3] { m.box(0.2, 0.02, 0.38, at: [x, 0.03, 0.2], 0x5c8a45); m.tree(0.14, at: [x, 0.05, 0.12]); m.tree(0.12, at: [x + 0.03, 0.05, 0.3]) }
        default:
            ward(0.84, 0.2, 0.84, at: [0, 0.03, 0])
            for (r, y, h) in [(0.31, 0.24, 0.3), (0.24, 0.56, 0.3), (0.17, 0.88, 0.16)] as [(Float, Float, Float)] {
                m.lathe([[r, 0], [r, h - 0.02], [r - 0.02, h], [0, h]], sides: 30, at: [0, y, 0], white, .matte)
                m.at([0, y, 0]) {
                    var v: Float = 0.04
                    while v < h - 0.05 { m.windows(round: r, y: v, count: Int(r * 80), 0.052, 0.048, lit: 0.85, mint); v += 0.08 }
                    m.ring(Int(r * 34)) { _ in m.bush(0.022, at: [r - 0.03, h, 0]) }
                }
            }
            cross([0, 1.045, 0], 0.13)
        }
    }

    // MARK: Food

    private static func greenhouse(_ m: Mesh, _ t: Int) {
        let crops = [0x7ccb3f, 0x3fa34d, 0xc2dc4a, 0x2f8f5b]
        func bay(_ r: Float, _ l: Float, at p: V3, _ seed: Int) {
            m.at(p) {
                m.box(r * 2.06, 0.03, l * 1.02, bevel: 0.006, stone)
                m.box(r * 1.8, 0.02, l * 0.95, at: [0, 0.025, 0], bevel: 0, 0x5a3626)
                let rows = 4, per = Int(l / 0.055)
                for x in 0..<rows { for z in 0..<per {
                    let q = V3((Float(x) - 1.5) * r * 0.42, 0.042, (Float(z) - Float(per - 1) / 2) * 0.055)
                    m.bush(0.026, at: q, crops[(x + seed) % 4])
                    if (x + seed) % 4 == 2, z % 2 == 0 { m.ball(0.009, at: q + [0.012, 0.022, 0.01], sides: 6, 0xe5442e) }
                } }
                for x in [-r * 0.4, r * 0.4] { m.box(0.016, 0.008, l * 0.9, at: [x, r * 0.86, 0], bevel: 0, grow, .glow, gain: 1.8) }
                m.vault(r, l, at: [0, 0.03, 0], sides: 16, 0xd6f5ea, .glass)
                let hoops = max(3, Int(l / 0.14))
                for k in 0...hoops {
                    let z = (Float(k) / Float(hoops) - 0.5) * l
                    for j in 0..<10 {
                        let a = Float(j) / 10 * .pi, b = Float(j + 1) / 10 * .pi
                        m.rod([cos(a) * r, 0.03 + sin(a) * r, z], [cos(b) * r, 0.03 + sin(b) * r, z], 0.0055, sides: 4, white, .matte)
                    }
                }
                m.rod([0, r + 0.03, -l / 2], [0, r + 0.03, l / 2], 0.007, sides: 4, white, .matte)
            }
        }
        switch t {
        case 0:
            for (k, x) in [Float(-0.24), 0.2].enumerated() { bay(0.19, 0.72, at: [x, 0.03, -0.07], k) }
            m.rod([-0.3, 0.09, 0.37], [0.26, 0.09, 0.37], 0.045, sides: 10, 0xe6d5bd, .printed)
            m.cylinder(0.05, 0.13, at: [0.38, 0.03, 0.38], sides: 12, 0xbfe3ec)
        case 1:
            for (k, x) in [Float(-0.29), 0, 0.29].enumerated() { bay(0.142, 0.86, at: [x, 0.03, 0], k) }
        default:
            // Farm towers: a glass wall around stacked green floors.
            let floors = t == 2 ? 4 : 9, w: Float = t == 2 ? 0.78 : 0.62, fh: Float = 0.118
            if t == 3 { m.box(0.86, 0.1, 0.86, at: [0, 0.03, 0], bone, .printed); m.at([0, 0.03, 0]) { m.windows(box: 0.86, 0.86, y: 0.035, each: 0.08, 0.05, 0.04) } }
            let y0: Float = t == 3 ? 0.13 : 0.03
            for f in 0..<floors {
                let y = y0 + Float(f) * fh
                m.box(w, 0.018, w, at: [0, y, 0], bevel: 0.004, white)
                m.box(w * 0.9, 0.01, w * 0.9, at: [0, y + fh - 0.012, 0], bevel: 0, grow, .glow, gain: 1.05)
                for k in 0..<4 { m.at([0, y + 0.018, 0], turn: Float(k) * .pi / 2) {
                    let n = Int(w / 0.06)
                    for j in 0..<n { m.bush(0.03, at: [(Float(j) - Float(n - 1) / 2) * 0.06, 0, w / 2 - 0.045], crops[(f + k) % 4]) }
                } }
            }
            let top = y0 + Float(floors) * fh
            m.box(w * 0.985, Float(floors) * fh, w * 0.985, at: [0, y0, 0], bevel: 0.01, 0xd6f5ea, .glass)
            for x in [-w / 2, w / 2] { for z in [-w / 2, w / 2] { m.rod([x, y0, z], [x, top, z], 0.01, sides: 5, white, .matte) } }
            m.box(w, 0.02, w, at: [0, top, 0], white)
            for k in 0..<3 { m.at([0, top + 0.05, (Float(k) - 1) * w * 0.3], tilt: 0.4) { m.box(w * 0.86, 0.01, w * 0.24, bevel: 0.002, navy, .panel) } }
        }
    }

    // MARK: Industry

    private static func refinery(_ m: Mesh, _ t: Int) {
        let rust = 0xd6453d, hot = 0xff8a30
        func furnace(_ r: Float, _ h: Float, at p: V3) {
            m.lathe([[r * 1.15, 0], [r, h * 0.2], [r, h * 0.62], [r * 0.62, h * 0.86], [r * 0.62, h]], sides: 20, at: p, rust, .matte)
            m.cylinder(r * 0.56, 0.01, at: p + [0, h - 0.02, 0], sides: 16, hot, .glow, gain: 2.2)
            for y in [Float(0.22), 0.42, 0.62] { m.torus(r * 1.01, r * 0.05, at: p + [0, h * y, 0], sides: 20, graphite) }
            m.at(p) { m.ring(4, phase: .pi / 4) { _ in m.box(r * 0.5, h * 0.12, 0.014, at: [0, h * 0.06, r * 1.12], bevel: 0.002, hot, .glow, gain: 2) } }
        }
        func belt(_ a: V3, _ b: V3) {
            m.rod(a, b, 0.022, sides: 4, graphite, .matte)
            for k in 1..<7 { m.ball(0.017, at: a + (b - a) * Float(k) / 7 + [0, 0.024, 0], sides: 6, 0x5a2a2a) }
            let mid = (a + b) / 2; m.rod([mid.x, 0.03, mid.z], mid, 0.008, steel)
        }
        func heap(_ r: Float, at p: V3) { m.lathe([[r, 0], [r * 0.62, r * 0.42], [r * 0.2, r * 0.75], [0, r * 0.8]], sides: 11, at: p, 0x55282a) }
        func billets(at p: V3, _ n: Int) { for k in 0..<n { m.box(0.03, 0.022, 0.13, at: p + [Float(k % 3) * 0.036, Float(k / 3) * 0.024, 0], bevel: 0.004, k == n - 1 ? hot : steel, k == n - 1 ? .glow : .metal, gain: k == n - 1 ? 1.3 : 1) } }
        switch t {
        case 0:
            furnace(0.13, 0.44, at: [-0.16, 0.03, -0.18]); heap(0.15, at: [0.27, 0.03, -0.25]); belt([0.24, 0.12, -0.24], [-0.06, 0.4, -0.18])
            m.box(0.36, 0.14, 0.2, at: [-0.18, 0.03, 0.22], 0x5d6b8c)
            m.at([-0.18, 0.03, 0.22]) { m.windows(box: 0.36, 0.2, y: 0.055, each: 0.08, 0.045, 0.04, lit: 0.9, hot) }
            billets(at: [0.18, 0.035, 0.18], 6); silo(m, 0.05, 0.2, at: [0.36, 0.03, 0.02], bone, band: orange)
        case 1:
            furnace(0.13, 0.56, at: [-0.26, 0.03, -0.22]); furnace(0.13, 0.56, at: [0.04, 0.03, -0.22]); heap(0.13, at: [0.33, 0.03, -0.3]); belt([0.33, 0.12, -0.28], [0.12, 0.5, -0.24])
            m.box(0.62, 0.2, 0.28, at: [-0.1, 0.03, 0.22], 0x5d6b8c); m.at([-0.1, 0.03, 0.22]) { m.windows(box: 0.62, 0.28, y: 0.08, each: 0.08, 0.05, 0.05, lit: 0.9, hot) }
            for k in 0..<4 { m.box(0.06, 0.03, 0.26, at: [-0.33 + Float(k) * 0.15, 0.23, 0.22], graphite) }
            billets(at: [0.29, 0.035, 0.15], 9)
        case 2:
            for x in [Float(-0.28), 0, 0.28] { furnace(0.12, 0.7, at: [x, 0.03, -0.27]) }
            m.box(0.84, 0.28, 0.4, at: [0, 0.03, 0.18], 0x5d6b8c); m.box(0.86, 0.03, 0.42, at: [0, 0.2, 0.18], bevel: 0.004, rust)
            m.at([0, 0.03, 0.18]) { m.windows(box: 0.84, 0.4, y: 0.07, each: 0.09, 0.06, 0.08, lit: 0.9, hot) }
            for k in 0..<5 { m.box(0.08, 0.05, 0.36, at: [-0.32 + Float(k) * 0.16, 0.31, 0.18], graphite) }
            m.pipe([[-0.28, 0.6, -0.27], [0, 0.6, -0.27], [0.28, 0.6, -0.27]], 0.02, copper)
        default:
            for (x, z) in [(-0.27, -0.27), (0.05, -0.27), (-0.27, 0.05)] as [(Float, Float)] { furnace(0.14, 0.95, at: [x, 0.03, z]) }
            m.box(0.42, 0.4, 0.5, at: [0.2, 0.03, 0.17], 0x5d6b8c); m.at([0.2, 0.03, 0.17]) { for y in [Float(0.07), 0.2, 0.3] { m.windows(box: 0.42, 0.5, y: y, each: 0.09, 0.06, 0.06, lit: 0.9, hot) } }
            m.box(0.44, 0.03, 0.52, at: [0.2, 0.19, 0.17], bevel: 0.004, rust)
            for k in 0..<3 { m.cylinder(0.035, 0.24, at: [0.08 + Float(k) * 0.12, 0.43, 0.05], sides: 12, graphite) }
            m.pipe([[-0.27, 0.8, -0.27], [0.05, 0.8, -0.27], [0.2, 0.8, -0.1], [0.2, 0.42, -0.02]], 0.024, copper); m.pipe([[-0.27, 0.72, 0.05], [0.02, 0.72, 0.12], [0.02, 0.35, 0.14]], 0.024, copper)
            heap(0.13, at: [-0.27, 0.03, 0.34])
        }
    }

    private static func workshop(_ m: Mesh, _ t: Int) {
        let wall = 0xffc23d
        /// A hall with a saw-tooth roof that lets in the light.
        func hall(_ w: Float, _ h: Float, _ d: Float, teeth: Int, at p: V3) {
            m.box(w, h, d, at: p, wall)
            m.box(w * 1.01, h * 0.22, d * 1.01, at: p, bevel: 0.004, graphite)
            m.at(p) {
                m.windows(box: w, d, y: h * 0.42, each: 0.09, 0.06, h * 0.3, lit: 0.85)
                let step = w / Float(teeth)
                for k in 0..<teeth {
                    let x = -w / 2 + step * Float(k), top = h + step * 0.62
                    let z = d / 2 - 0.005
                    let a = V3(x, h, z), b = V3(x + step, h, z), c = V3(x + step, top, z), back = V3(0, 0, -2 * z)
                    m.face([a, b, c], normals: [[0, 0, 1], [0, 0, 1], [0, 0, 1]], wall, .matte)
                    m.face([a + back, b + back, c + back], normals: [[0, 0, -1], [0, 0, -1], [0, 0, -1]], wall, .matte)
                    m.face([a, c, c + back, a + back], normals: Array(repeating: simd_normalize([-0.62, 1, 0]), count: 4), 0x8b8f98, .metal)
                    m.face([b, c, c + back, b + back], normals: Array(repeating: [1, 0, 0], count: 4), 0xffdca0, .glow, gain: 0.95)
                }
            }
        }
        func crane(_ p: V3, _ w: Float, _ h: Float) {
            for x in [-w / 2, w / 2] { m.rod(p + [x, 0, -0.05], p + [x, h, 0], 0.01, orange, .matte); m.rod(p + [x, 0, 0.05], p + [x, h, 0], 0.01, orange, .matte) }
            m.box(w * 1.1, 0.03, 0.035, at: p + [0, h, 0], bevel: 0.004, orange); m.box(0.05, 0.035, 0.05, at: p + [w * 0.15, h - 0.03, 0], graphite)
            m.rod(p + [w * 0.15, h - 0.03, 0], p + [w * 0.15, h * 0.45, 0], 0.004, sides: 4, graphite, .matte); m.box(0.07, 0.05, 0.07, at: p + [w * 0.15, h * 0.45 - 0.05, 0], teal)
        }
        switch t {
        case 0:
            hall(0.62, 0.2, 0.42, teeth: 3, at: [-0.1, 0.03, -0.2]); crane([0.05, 0.03, 0.25], 0.44, 0.26); crates(m, at: [-0.37, 0.035, 0.22], 5); rover(m, at: [0.38, 0.035, 0.2], turn: 0)
        case 1:
            hall(0.84, 0.26, 0.46, teeth: 4, at: [0, 0.03, -0.18]); crane([-0.05, 0.03, 0.27], 0.6, 0.3); crates(m, at: [0.31, 0.035, 0.28], 4); crates(m, at: [-0.27, 0.035, 0.25], 3)
        case 2:
            hall(0.86, 0.36, 0.52, teeth: 4, at: [0, 0.03, -0.17]); hall(0.5, 0.2, 0.28, teeth: 3, at: [-0.17, 0.03, 0.29]); crane([0.27, 0.03, 0.28], 0.24, 0.3); silo(m, 0.05, 0.6, at: [0.38, 0.03, 0.14], bone, band: orange)
        default:
            hall(0.88, 0.32, 0.86, teeth: 5, at: [0, 0.03, 0]); hall(0.5, 0.36, 0.36, teeth: 3, at: [-0.14, 0.5, -0.16])
            for z in [Float(0.12), 0.3] { silo(m, 0.06, 0.4, at: [0.33, 0.4, z], bone, band: orange) }
            crane([-0.12, 0.48, 0.25], 0.5, 0.26)
        }
    }

    private static func fab(_ m: Mesh, _ t: Int) {
        let glassBlue = 0x5b62e8, light = 0x8ff0ff
        func block(_ w: Float, _ h: Float, _ d: Float, at p: V3) {
            m.box(w, h, d, at: p, bevel: 0.025, glassBlue, .panel)
            m.at(p) {
                var y: Float = 0.05
                while y < h - 0.03 { for k in 0..<4 { let (s, o) = k % 2 == 0 ? (w, d) : (d, w); m.at([0, y, 0], turn: Float(k) * .pi / 2) { m.box(s * 0.9, 0.012, 0.006, at: [0, 0, o / 2], bevel: 0, light, .glow, gain: 1.4) } }; y += 0.075 }
            }
            m.box(w * 0.97, 0.018, d * 0.97, at: p + [0, h, 0], bevel: 0.004, white)
        }
        func vents(_ n: Int, _ d: Int, _ gap: Float, at p: V3) {
            for x in 0..<n { for z in 0..<d { let q = p + [(Float(x) - Float(n - 1) / 2) * gap, 0, (Float(z) - Float(d - 1) / 2) * gap]; m.box(gap * 0.72, 0.035, gap * 0.72, at: q, bevel: 0.006, stone); m.cylinder(gap * 0.26, 0.045, at: q, sides: 12, graphite) } }
        }
        switch t {
        case 0:
            block(0.8, 0.24, 0.52, at: [0, 0.03, -0.14]); vents(5, 3, 0.13, at: [0, 0.288, -0.14]); block(0.3, 0.14, 0.2, at: [-0.2, 0.03, 0.27])
            silo(m, 0.05, 0.24, at: [0.15, 0.03, 0.26], white, band: light); silo(m, 0.05, 0.24, at: [0.3, 0.03, 0.26], white, band: light)
        case 1:
            block(0.84, 0.32, 0.6, at: [0, 0.03, -0.1]); vents(6, 4, 0.125, at: [0, 0.368, -0.1]); for k in 0..<4 { silo(m, 0.055, 0.2, at: [-0.3 + Float(k) * 0.2, 0.03, 0.32], white, band: light) }
        case 2:
            block(0.86, 0.36, 0.86, at: [0, 0.03, 0]); block(0.58, 0.2, 0.58, at: [-0.1, 0.4, -0.1]); vents(4, 4, 0.125, at: [-0.1, 0.618, -0.1]); for k in 0..<3 { silo(m, 0.05, 0.12, at: [0.33, 0.41, -0.2 + Float(k) * 0.2], white) }
        default:
            block(0.88, 0.34, 0.88, at: [0, 0.03, 0]); block(0.4, 0.75, 0.4, at: [-0.2, 0.38, -0.2]); block(0.32, 0.5, 0.32, at: [0.22, 0.38, -0.22]); block(0.32, 0.36, 0.32, at: [-0.22, 0.38, 0.22])
            vents(3, 3, 0.11, at: [-0.2, 1.148, -0.2]); vents(2, 2, 0.13, at: [0.22, 0.898, -0.22]); vents(2, 2, 0.13, at: [-0.22, 0.758, 0.22]); vents(2, 2, 0.13, at: [0.22, 0.388, 0.22])
        }
    }

    // MARK: Commons

    private static func commons(_ m: Mesh, _ t: Int) {
        let colors = [0xff5d5d, 0xffc93d, 0x22c1b4, 0xfff4dc, 0xa97bf0]
        func park(_ r: Float, at p: V3, trees: Int) {
            m.cylinder(r * 1.08, 0.06, at: p, sides: 36, bone, .printed)
            m.at(p) { m.windows(round: r * 1.08, y: 0.016, count: Int(r * 60), 0.036, 0.028, lit: 0.9) }
            m.cylinder(r, 0.066, at: p, sides: 32, 0x679a48)
            m.cylinder(r * 0.34, 0.069, at: p, sides: 24, 0xe2c49a)
            m.at(p + [0, 0.069, 0]) {
                m.ring(4) { _ in m.box(r * 0.1, 0.0015, r * 0.7, at: [0, -0.002, r * 0.62], bevel: 0, 0xe2c49a) }
                m.ring(trees, phase: 0.4) { k in m.tree(r * (k % 2 == 0 ? 0.52 : 0.4), at: [r * (k % 3 == 0 ? 0.55 : 0.72), 0, 0]) }
                m.ring(5) { k in      // market awnings
                    m.at([0, 0, r * 0.32], tilt: 0.25) { m.box(r * 0.2, 0.008, r * 0.16, at: [0, r * 0.2, 0], bevel: 0.002, colors[k]) }
                    m.rod([0, 0, r * 0.36], [0, r * 0.18, r * 0.36], 0.004, sides: 4, white, .matte)
                }
                m.cylinder(r * 0.09, 0.02, sides: 14, stone); m.dome(r * 0.07, at: [0, 0.018, 0], sides: 12, steps: 4, ice, .glow, gain: 0.9)
            }
            m.dome(r, at: p + [0, 0.066, 0], sides: 30, steps: 10, 0xc8f0ea, .glass)
            m.lattice(r * 1.005, at: p + [0, 0.066, 0], thick: max(0.0045, r * 0.014), white)
        }
        func lanterns(_ a: V3, _ b: V3, _ n: Int) {
            for p in [a, b] { m.rod([p.x, 0.03, p.z], p, 0.007, graphite, .matte) }
            for k in 1..<n { let u = Float(k) / Float(n); m.ball(0.017, at: a + (b - a) * u - [0, sin(u * .pi) * 0.05, 0], sides: 8, colors[k % 5], .glow, gain: 1.3) }
        }
        switch t {
        case 0:
            park(0.3, at: [-0.08, 0.03, -0.08], trees: 6); airlock(m, at: [0.2, 0.03, 0.2], turn: .pi / 4); lanterns([0.42, 0.26, -0.2], [0.42, 0.26, 0.42], 7); lanterns([-0.35, 0.26, 0.42], [0.42, 0.26, 0.42], 8)
        case 1:
            park(0.32, at: [-0.1, 0.03, -0.1], trees: 8)
            // Open-air seats would be a poor idea, so the theater is sunk under its own shell.
            m.at([0.26, 0.03, 0.26], turn: .pi / 4) {
                for k in 0..<4 { m.lathe([[0.18 - Float(k) * 0.035, 0], [0.18 - Float(k) * 0.035, 0.1 - Float(k) * 0.024], [0, 0.1 - Float(k) * 0.024]], sides: 14, arc: 0 ... .pi, colors[k % 2 == 0 ? 0 : 3]) }
                m.lathe([[0.19, 0], [0.18, 0.09], [0.12, 0.16], [0, 0.19]], sides: 14, arc: .pi ... (2 * .pi), teal, .matte)
            }
            lanterns([0.42, 0.28, -0.36], [0.42, 0.28, 0.12], 6)
        case 2:
            park(0.385, at: [0, 0.1, 0], trees: 11); m.cylinder(0.44, 0.07, at: [0, 0.03, 0], sides: 36, sand, .printed); m.at([0, 0.03, 0]) { m.windows(round: 0.44, y: 0.016, count: 26, 0.05, 0.036, lit: 0.95) }
        default:
            m.lathe([[0.44, 0], [0.44, 0.2], [0.42, 0.22], [0, 0.22]], sides: 40, at: [0, 0.03, 0], bone, .printed)
            m.at([0, 0.03, 0]) { for y in [Float(0.03), 0.09, 0.15] { m.windows(round: 0.44, y: y, count: 34, 0.042, 0.04, lit: 0.85) }; m.ring(20) { k in m.box(0.05, 0.03, 0.012, at: [0, 0.2, 0.447], bevel: 0.002, colors[k % 5]) } }
            park(0.37, at: [0, 0.25, 0], trees: 12)
            m.lathe([[0.03, 0], [0.012, 0.5], [0, 0.62]], sides: 12, at: [0, 0.62, 0], steel, .metal); m.torus(0.07, 0.008, at: [0, 0.86, 0], sides: 24, amber, .glow, gain: 1.8)
        }
    }

    // MARK: Pad and Starships

    private static func pad(_ m: Mesh, _ t: Int) {
        m.lathe([[0.49, 0], [0.47, 0.05], [0.455, 0.055], [0.45, 0.035], [0.44, 0.03]], sides: 40, soil, .matte)
        m.cylinder(0.44, 0.032, sides: 44, 0x77706e, .matte)
        m.cylinder(0.4, 0.034, sides: 40, 0x55525a, .matte)
        for (r, c, s, g) in [(0.375, amber, Mesh.Surface.glow, 1.3), (0.24, white, .matte, 1)] as [(Float, Int, Mesh.Surface, Float)] { m.lathe([[r + 0.012, 0.0355], [r - 0.012, 0.0355]], sides: 40, c, s, gain: g) }
        m.ring(12) { _ in m.box(0.018, 0.003, 0.06, at: [0, 0.034, 0.31], bevel: 0, white) }
        // Scorched by many landings.
        m.lathe([[0.2, 0.0352], [0, 0.0352]], sides: 24, 0x33303c, .matte)
        m.ring(8, phase: 0.2) { _ in m.cylinder(0.014, 0.05, at: [0, 0.02, 0.45], sides: 8, graphite); m.ball(0.014, at: [0, 0.075, 0.45], sides: 6, amber, .glow, gain: 2) }
        guard t > 0 else {
            // The original survey rover, cargo and a blue strip on the relay mast.
            // All stay within the pad's footprint and share its existing draw batches.
            m.at([0.34, 0.008, -0.34], turn: -0.35, scale: 1.45) {
                rover(m, at: .zero, turn: 0)
                m.rod([0, 0.06, -0.03], [0, 0.145, -0.03], 0.006, sides: 5, steel, .metal)
                m.at([0, 0.145, -0.03], tilt: 0.8) {
                    m.lathe([[0.005, 0], [0.045, 0.013], [0.045, 0.018], [0, 0.006]], sides: 10, bone, .matte)
                }
            }
            crates(m, at: [-0.41, 0.005, 0.32], 4)
            m.rod([-0.345, 0, 0.36], [-0.345, 0.26, 0.36], 0.009, sides: 6, graphite, .matte)
            m.box(0.085, 0.04, 0.012, at: [-0.38, 0.202, 0.36], bevel: 0, 0x389af7)
            m.ball(0.018, at: [-0.345, 0.263, 0.36], sides: 6, amber, .glow, gain: 1.6)
            return
        }
        // The tower that catches them, with its two long arms.
        let h: Float = [0, 1.05, 1.45, 1.8][t]
        m.at([-0.37, 0.02, -0.37], turn: .pi / 4) {
            let w: Float = 0.055
            for x in [-w, w] { for z in [-w, w] { m.rod([x, 0, z], [x, h, z], 0.0085, sides: 5, graphite, .matte) } }
            let bays = Int(h / 0.11)
            for b in 0..<bays {
                let y0 = Float(b) * 0.11, y1 = y0 + 0.11
                for (p, q) in [(V3(-w, 0, -w), V3(w, 0, -w)), (V3(w, 0, -w), V3(w, 0, w)), (V3(w, 0, w), V3(-w, 0, w)), (V3(-w, 0, w), V3(-w, 0, -w))] {
                    m.rod(p + [0, b % 2 == 0 ? y0 : y1, 0], q + [0, b % 2 == 0 ? y1 : y0, 0], 0.0045, sides: 4, 0x6b6e7a, .matte); m.rod(p + [0, y1, 0], q + [0, y1, 0], 0.005, sides: 4, 0x6b6e7a, .matte)
                }
            }
            m.box(0.15, 0.03, 0.15, at: [0, h, 0], graphite); m.ball(0.016, at: [0, h + 0.05, 0], sides: 6, 0xff5a40, .glow, gain: 2)
            let y = h * 0.72
            m.box(0.15, 0.07, 0.15, at: [0, y, 0], bevel: 0.008, orange)
            for x in [Float(-1), 1] { m.rod([x * 0.075, y + 0.035, 0.06], [x * 0.16, y + 0.035, 0.6], 0.014, sides: 4, graphite, .matte); m.rod([x * 0.075, y + 0.09, 0.02], [x * 0.14, y + 0.045, 0.45], 0.006, sides: 4, graphite, .matte) }
        }
        for k in 0..<t { tank(m, 0.06, at: [0.4 - Float(k) * 0.02, 0.02, -0.38 + Float(k) * 0.14], k % 2 == 0 ? white : 0xbfe3ec) }
    }

    /// Bare steel on one side, black hexagonal tiles on the other, flaps, engines and legs. About 5.8 times as tall as wide for V3.
    static func starship(_ v: Starship) -> SCNNode {
        let m = Mesh()
        m.grounded = false
        let r: Float = v == .wide ? 0.2 : 0.1, h: Float = [.v3: 0.78, .v4: 1.16, .wide: 1.3][v]!, nose = r * 3.4, y0: Float = 0.1
        let body: [SIMD2<Float>] = [[r * 0.98, 0], [r, 0.01], [r, h]] + (1...12).map { k in
            let u = Float(k) / 12
            return [k == 12 ? 0 : r * pow(1 - pow(u, 1.9), 0.72), h + nose * u]
        }
        // The camera looks from +X and +Z, so steel covers that side.
        m.lathe(body, sides: 18, arc: (-.pi * 0.25) ... (.pi * 0.75), at: [0, y0, 0], 0xffffff, .hull)
        m.lathe(body.map { [$0.x * 1.012, $0.y] }, sides: 18, arc: (Float.pi * 0.75) ... (Float.pi * 1.75), at: [0, y0, 0], 0x2a2b33, .tile)
        m.lathe([[r * 0.98, 0], [r * 0.9, 0.05], [0, 0.05]], sides: 24, at: [0, y0, 0], graphite)
        m.at([0, y0, 0], turn: .pi / 4) {      // now +Z faces the camera and X runs across the hull
            func flap(_ y: Float, _ w: Float, _ l: Float, _ hull: Float, _ sweep: Float) {
                for s in [Float(-1), 1] {
                    m.at([0, y, -r * 0.18]) {
                        m.plate([[s * hull * 0.9, 0], [s * (hull + w), l * 0.06], [s * (hull + w), l * (1 - sweep)], [s * hull * 0.9, l]], 0.022, 0x34353e, .tile)
                        m.rod([s * hull * 0.97, 0, 0.004], [s * hull * 0.97, l, 0.004], 0.012, steel, .metal)
                    }
                }
            }
            flap(0.015, r * 0.95, r * 2.7, r, 0.5)
            flap(h + r * 0.35, r * 0.62, r * 1.5, r * 0.9, 0.55)
            // Payload door, windows and name plate line.
            m.at([0, 0, 0]) {
                for k in -2...2 { let a = Float(k) * 0.3; m.at([sin(a) * r * 0.985, h + r * 0.5, cos(a) * r * 0.985], turn: a, tilt: -0.12) { m.window(r * 0.17, r * 0.24, at: [0, 0, 0.004], lit: 1, 0xffdca0) } }
                for a in [Float(-0.42), 0.42] { m.rod([sin(a) * r, h * 0.62, cos(a) * r], [sin(a) * r, h * 0.94, cos(a) * r], 0.003, sides: 4, 0x6d7076, .matte) }
            }
            let engines = v == .v3 ? 6 : 9
            m.ring(engines) { _ in m.lathe([[r * 0.13, 0.05], [r * 0.2, -0.015]], sides: 10, at: [0, 0, r * 0.62], graphite, .metal) }
            m.ring(6, phase: 0.5) { _ in
                m.rod([0, 0.06, r * 0.9], [0, -0.06, r * 1.22], r * 0.055, steel, .metal)
                m.cylinder(r * 0.15, 0.012, at: [0, -0.068, r * 1.24], sides: 10, graphite)
            }
        }
        return m.node()
    }

    static func plume(_ v: Starship) -> SCNNode {
        let m = Mesh(); m.grounded = false
        let r: Float = v == .wide ? 0.15 : 0.075
        m.lathe([[r, 0.1], [r * 0.8, -0.12], [r * 0.35, -0.42], [0, -0.62]], sides: 16, 0xffb060, .glow, gain: 2.4)
        m.lathe([[r * 0.6, 0.1], [r * 0.45, -0.1], [0, -0.36]], sides: 12, 0xe8f0ff, .glow, gain: 3)
        return m.node()
    }

    /// A descendant of Ingenuity, with its two rotors on one mast.
    static func drone() -> SCNNode {
        let m = Mesh(); m.grounded = false
        m.box(0.05, 0.04, 0.05, bevel: 0.006, white); m.box(0.07, 0.004, 0.045, at: [0, 0.095, 0], bevel: 0, navy, .panel)
        m.rod([0, 0.04, 0], [0, 0.095, 0], 0.004, graphite, .matte)
        m.ring(4, phase: .pi / 4) { _ in m.rod([0, 0.02, 0.025], [0, -0.04, 0.07], 0.003, sides: 4, graphite, .matte) }
        let body = m.node()
        for (y, spin) in [(0.055, 1.0), (0.075, -1.0)] as [(Float, Double)] {
            let b = Mesh(); b.grounded = false
            b.box(0.2, 0.003, 0.016, bevel: 0, graphite)
            let n = b.node(); n.simdPosition.y = y
            n.runAction(.repeatForever(.rotateBy(x: 0, y: spin * 2 * .pi, z: 0, duration: 0.22)))
            body.addChildNode(n)
        }
        return body
    }
}

extension Models {
    /// Rooms on stilts spanning a pressurized corridor. The deck and lit rim
    /// tie them together, with a different skyline for each neighborhood.
    static func landmark(_ place: Landmark) -> SCNNode {
        let m = Mesh()
        let ink: Int
        switch place {
        case .lookout: ink = orange
        case .kitchen: ink = clay
        case .grove: ink = teal
        case .observatory: ink = navy
        case .carousel: ink = grow
        case .beacon: ink = ice
        }
        m.ring(4, phase: .pi / 4) { _ in
            m.cylinder(0.036, 0.25, at: [0, 0, 0.31], sides: 6, bone)
        }
        m.cylinder(0.415, 0.055, at: [0, 0.225, 0], graphite)
        m.cylinder(0.42, 0.022, at: [0, 0.28, 0], ink, .glow, gain: 1.5)
        m.cylinder(0.4, 0.02, at: [0, 0.302, 0], bone)
        m.at([0, 0.322, 0]) {
            switch place {
            case .lookout:
                m.ring(8) { _ in
                    m.box(0.11, 0.065, 0.075, at: [0, 0, 0.26], bevel: 0.008, orange)
                    m.rod([0, 0, 0.35], [0, 0.17, 0.35], 0.012, white)
                }
                m.torus(0.35, 0.014, at: [0, 0.17, 0], amber, .glow)
                m.dome(0.37, at: [0, 0.17, 0], squash: 0.52, ice, .glass)
                m.rod([0, 0, 0], [0, 0.66, 0], 0.019, steel)
                m.plate([[0, 0.48], [0.29, 0.56], [0, 0.66]], 0.02, clay)
            case .kitchen:
                m.ring(6) { k in
                    m.box(0.184, 0.135, 0.17, at: [0, 0, 0.234], bevel: 0.005, graphite)
                    m.box(0.15, 0.06, 0.013, at: [0, 0.06, 0.32], bevel: 0, amber, .glow, gain: 1.6)
                    m.lathe([[0.145, 0.135], [0.03, 0.275], [0, 0.275]], sides: 8, at: [0, 0, 0.23], k % 2 == 0 ? clay : orange)
                }
                m.rod(.zero, [0, 0.46, 0], 0.022, steel)
                m.ball(0.086, at: [0, 0.49, 0], sides: 10, amber, .glow, gain: 1.8)
                m.dome(0.398, squash: 1.13, ice, .glass)
            case .grove:
                m.cylinder(0.37, 0.04, teal)
                m.ring(7) { k in m.tree(k % 2 == 0 ? 0.26 : 0.34, at: [0, 0.03, 0.225]) }
                m.tree(0.53, at: [0, 0.03, 0])
                m.dome(0.405, squash: 1.52, ice, .glass)
                m.ring(6) { _ in
                    m.rod([0, 0, 0.405], [0, 0.44, 0.29], 0.012, bone)
                    m.rod([0, 0.44, 0.29], [0, 0.62, 0], 0.012, bone)
                }
            case .observatory:
                m.cylinder(0.31, 0.22, navy)
                m.windows(round: 0.31, y: 0.065, count: 14, 0.07, 0.085)
                m.dome(0.33, at: [0, 0.22, 0], white, .hull)
                m.at([0, 0.26, 0], turn: -0.5, tilt: 0.81) {
                    m.cylinder(0.105, 0.56, graphite)
                    m.cylinder(0.12, 0.05, at: [0, 0.53, 0], white)
                    m.cylinder(0.09, 0.01, at: [0, 0.585, 0], ice, .glow)
                }
            case .carousel:
                m.at(.zero, turn: .pi / 4) {
                    for s in [Float(-1), 1] { m.rod([s * 0.19, 0, -0.08], [0, 0.46, -0.08], 0.033, white) }
                    m.at([0, 0.46, 0], tilt: .pi / 2) {
                        m.torus(0.36, 0.022, white)
                        m.ring(10) { k in
                            m.rod(.zero, [0, 0, 0.36], 0.012, amber, .glow)
                            m.ball(0.069, at: [0, 0, 0.36], sides: 8, paints[k % paints.count], .glow, gain: 1.35)
                        }
                    }
                }
            case .beacon:
                for side in [Float(-1), 1] {
                    func point(_ k: Int) -> V3 {
                        let a = Float(k) * 0.22
                        return [side * 0.26 * cos(a), Float(k) * 0.046, side * 0.26 * sin(a)]
                    }
                    for k in 0..<30 {
                        m.rod(point(k), point(k + 1), 0.04, side > 0 ? ice : navy, .glow, gain: 2)
                        if k % 3 == 0 { m.rod(point(k), [0, point(k).y, 0], 0.014, steel) }
                    }
                }
                m.ball(0.13, at: [0, 1.48, 0], amber, .glow, gain: 2.4)
            }
        }
        return m.node()
    }
}
