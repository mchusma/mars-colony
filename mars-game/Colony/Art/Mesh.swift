import SceneKit

#if os(macOS)
typealias PColor = NSColor
#else
typealias PColor = UIColor
#endif

typealias V3 = SIMD3<Float>

func hex(_ v: Int, _ a: CGFloat = 1) -> PColor {
    PColor(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a)
}

/// Vertex colors are read as linear light, so sRGB hex values are converted first.
func linear(_ v: Int) -> V3 {
    let c = V3(Float(v >> 16 & 255), Float(v >> 8 & 255), Float(v & 255)) / 255
    return V3(pow(c.x, 2.2), pow(c.y, 2.2), pow(c.z, 2.2))
}

func ease(_ a: Float, _ b: Float, _ x: Float) -> Float {
    let t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)
}

/// Collects triangles into a few shared surfaces, so a whole building costs a handful of draw calls.
/// Contact shadow and dust are baked into the vertex colors as shapes are added.
final class Mesh {
    enum Surface: Int, CaseIterable { case matte, printed, metal, hull, panel, tile, glow, glass }

    // Pick geometry detail once, so neighboring blocks always share the same prototypes.
    static let compact: Bool = {
        #if os(iOS)
        let device = ProcessInfo.processInfo
        return device.physicalMemory < 5 * 1_073_741_824 || device.isLowPowerModeEnabled
            || CommandLine.arguments.contains("-compact")
        #else
        return CommandLine.arguments.contains("-compact")
        #endif
    }()

    // A reference per surface keeps appending faces from copying all prior vertices.
    private final class Part {
        var p: [V3] = [], n: [V3] = [], uv: [SIMD2<Float>] = [], c: [SIMD4<Float>] = [], i: [UInt32] = []
    }
    private var parts: [Surface: Part] = [:]
    private func buffer(_ s: Surface) -> Part {
        if let part = parts[s] { return part }
        let created = Part()
        parts[s] = created
        return created
    }
    private var frame = matrix_identity_float4x4
    private var dice = Dice(state: 99)
    /// Ships and drones move about, so they carry no baked ground shadow.
    var grounded = true
    static let dust = linear(0xc99468)

    // MARK: Placing

    func at(_ p: V3, turn: Float = 0, tilt: Float = 0, scale: Float = 1, _ body: () -> Void) {
        at(p, simd_quatf(angle: turn, axis: [0, 1, 0]) * simd_quatf(angle: tilt, axis: [1, 0, 0]), scale, body)
    }

    func at(_ p: V3, _ q: simd_quatf, _ scale: Float = 1, _ body: () -> Void) {
        let old = frame
        var m = simd_float4x4(q)
        m.columns.0 *= scale; m.columns.1 *= scale; m.columns.2 *= scale
        m.columns.3 = SIMD4(p, 1)
        frame = old * m
        body()
        frame = old
    }

    func ring(_ count: Int, phase: Float = 0, _ body: (Int) -> Void) {
        for k in 0..<count { at(.zero, turn: phase + Float(k) / Float(count) * 2 * .pi) { body(k) } }
    }

    // MARK: Triangles

    /// Any convex polygon. The winding is corrected to match the normals, so callers need not care.
    func face(_ pts: [V3], normals: [V3]? = nil, uv: [SIMD2<Float>]? = nil, _ color: Int, _ s: Surface, gain: Float = 1) {
        let flat = simd_normalize(simd_cross(pts[1] - pts[0], pts[2] - pts[0]))
        let part = buffer(s)
        let base = UInt32(part.p.count), rgb = linear(color) * gain
        for k in pts.indices {
            let w = frame * SIMD4(pts[k], 1), n4 = frame * SIMD4(normals?[k] ?? flat, 0)
            let p = V3(w.x, w.y, w.z), n = simd_normalize(V3(n4.x, n4.y, n4.z))
            var c = rgb
            if s != .glow, s != .glass, grounded {
                let low = 1 - ease(0, 0.16, p.y)
                c = simd_mix(c, Self.dust, V3(repeating: 0.26 * low + 0.05 * max(0, n.y)))
                c *= 0.62 + 0.38 * ease(-0.02, 0.32, p.y)
            }
            part.p.append(p); part.n.append(n); part.c.append(SIMD4(c, 1))
            part.uv.append(uv?[k] ?? (abs(flat.y) > 0.7 ? [pts[k].x, pts[k].z] : [abs(flat.x) > 0.7 ? pts[k].z : pts[k].x, pts[k].y]))
        }
        let mean = normals.map { $0.reduce(.zero, +) } ?? flat
        let forward = simd_dot(flat, mean) >= 0
        for k in 1..<(pts.count - 1) {
            part.i += forward ? [base, base + UInt32(k), base + UInt32(k + 1)] : [base, base + UInt32(k + 1), base + UInt32(k)]
        }
    }

    // MARK: Solids

    /// A box standing on `p`, with chamfered edges that catch the light.
    func box(_ w: Float, _ h: Float, _ d: Float, at p: V3 = .zero, bevel: Float = 0.012, _ color: Int, _ s: Surface = .matte, gain: Float = 1) {
        let e = V3(w, h, d) / 2, c = p + [0, h / 2, 0], b = Self.compact ? 0 : min(bevel, min(w, h, d) * 0.45)
        func corner(_ sign: V3, _ axis: Int) -> V3 {
            var q = sign * (e - V3(repeating: b))
            q[axis] = sign[axis] * e[axis]
            return c + q
        }
        let signs: [Float] = [-1, 1]
        for axis in 0..<3 {
            let u = (axis + 1) % 3, v = (axis + 2) % 3
            for s0 in signs {
                var n = V3.zero; n[axis] = s0
                let quad = [(-1, -1), (1, -1), (1, 1), (-1, 1)].map { (a, b) -> V3 in
                    var g = V3.zero; g[axis] = s0; g[u] = Float(a); g[v] = Float(b)
                    return corner(g, axis)
                }
                face(quad, normals: Array(repeating: n, count: 4), color, s, gain: gain)
            }
            guard b > 0.001 else { continue }
            for su in signs { for sv in signs {     // the edge that runs along `axis`
                var lo = V3.zero; lo[axis] = -1; lo[u] = su; lo[v] = sv
                var hi = lo; hi[axis] = 1
                var n = V3.zero; n[u] = su; n[v] = sv
                n = simd_normalize(n)
                face([corner(lo, u), corner(lo, v), corner(hi, v), corner(hi, u)], normals: Array(repeating: n, count: 4), color, s, gain: gain)
            } }
        }
        guard b > 0.001 else { return }
        for x in signs { for y in signs { for z in signs {
            let g = V3(x, y, z)
            face([corner(g, 0), corner(g, 1), corner(g, 2)], normals: Array(repeating: simd_normalize(g), count: 3), color, s, gain: gain)
        } } }
    }

    /// Spins a profile of (radius, height) points around the vertical axis. Gentle bends are smoothed, sharp ones stay crisp.
    func lathe(_ profile: [SIMD2<Float>], sides: Int = 24, arc: ClosedRange<Float> = 0...(2 * .pi), at p: V3 = .zero, _ color: Int, _ s: Surface = .matte, gain: Float = 1) {
        let sides = Self.compact && sides > 8 ? max(8, sides / 2) : sides
        let wide = profile.map(\.x).max() ?? 1
        let dirs = zip(profile, profile.dropFirst()).map { a, b in simd_normalize(SIMD2(b.y - a.y, a.x - b.x) + SIMD2(1e-7, 0)) }
        func normal(_ seg: Int, _ other: Int) -> SIMD2<Float> {
            guard dirs.indices.contains(other), simd_dot(dirs[seg], dirs[other]) > 0.72 else { return dirs[seg] }
            return simd_normalize(dirs[seg] + dirs[other])
        }
        var run: Float = 0
        for k in dirs.indices {
            let a = profile[k], b = profile[k + 1], na = normal(k, k - 1), nb = normal(k, k + 1), length = simd_distance(a, b)
            for j in 0..<sides {
                let t0 = arc.lowerBound + (arc.upperBound - arc.lowerBound) * Float(j) / Float(sides)
                let t1 = arc.lowerBound + (arc.upperBound - arc.lowerBound) * Float(j + 1) / Float(sides)
                func pt(_ q: SIMD2<Float>, _ t: Float) -> V3 { p + [cos(t) * q.x, q.y, sin(t) * q.x] }
                func nm(_ q: SIMD2<Float>, _ t: Float) -> V3 { [cos(t) * q.x, q.y, sin(t) * q.x] }
                var pts = [pt(a, t0), pt(a, t1), pt(b, t1), pt(b, t0)], ns = [nm(na, t0), nm(na, t1), nm(nb, t1), nm(nb, t0)]
                var uv: [SIMD2<Float>] = [[t0 * wide, run], [t1 * wide, run], [t1 * wide, run + length], [t0 * wide, run + length]]
                if a.x < 1e-4 { pts.remove(at: 0); ns.remove(at: 0); uv.remove(at: 0) }
                else if b.x < 1e-4 { pts.remove(at: 3); ns.remove(at: 3); uv.remove(at: 3) }
                face(pts, normals: ns, uv: uv, color, s, gain: gain)
            }
            run += length
        }
    }

    func cylinder(_ r: Float, _ h: Float, at p: V3 = .zero, sides: Int = 18, bevel: Float = 0.012, _ color: Int, _ s: Surface = .matte, gain: Float = 1) {
        let b = min(bevel, r * 0.5, h * 0.45)
        lathe([[r, 0], [r, h - b], [r - b, h], [0, h]], sides: sides, at: p, color, s, gain: gain)
    }

    /// The top part of a ball. `cut` 0 is a hemisphere, -1 is a full ball. `squash` flattens it.
    func dome(_ r: Float, at p: V3 = .zero, cut: Float = 0, squash: Float = 1, sides: Int = 24, steps: Int = 8, _ color: Int, _ s: Surface = .matte, gain: Float = 1) {
        let steps = Self.compact ? min(steps, cut < 0 ? 5 : 4) : steps
        let from = asin(cut)
        lathe((0...steps).map { k in
            let a = from + (.pi / 2 - from) * Float(k) / Float(steps)
            return [k == steps ? 0 : cos(a) * r, sin(a) * r * squash]
        }, sides: sides, at: p, color, s, gain: gain)
    }

    func ball(_ r: Float, at p: V3, sides: Int = 14, _ color: Int, _ s: Surface = .matte, gain: Float = 1) {
        dome(r, at: p, cut: -1, sides: sides, steps: max(5, sides / 2), color, s, gain: gain)
    }

    func torus(_ r: Float, _ thick: Float, at p: V3 = .zero, sides: Int = 28, _ color: Int, _ s: Surface = .matte, gain: Float = 1) {
        let steps = Self.compact ? 4 : 8
        lathe((0...steps).map { k in
            let a = Float(k) / Float(steps) * 2 * .pi
            return [r + cos(a) * thick, sin(a) * thick]
        }, sides: sides, at: p, color, s, gain: gain)
    }

    /// A pipe or strut between two points.
    func rod(_ a: V3, _ b: V3, _ r: Float, sides: Int = 6, _ color: Int, _ s: Surface = .metal, gain: Float = 1) {
        let d = b - a, l = simd_length(d)
        guard l > 1e-5 else { return }
        let q = d.y / l < -0.9999 ? simd_quatf(angle: .pi, axis: [1, 0, 0]) : simd_quatf(from: [0, 1, 0], to: d / l)
        at(a, q) { lathe([[r, 0], [r, l], [0, l]], sides: sides, color, s, gain: gain) }
    }

    /// Pipes that follow a path with ball joints.
    func pipe(_ pts: [V3], _ r: Float, _ color: Int, _ s: Surface = .metal) {
        for (a, b) in zip(pts, pts.dropFirst()) { rod(a, b, r, color, s) }
        for p in pts.dropFirst().dropLast() { ball(r * 1.05, at: p, sides: 8, color, s) }
    }

    /// A flat outline in the XY plane given some thickness along Z.
    func plate(_ outline: [SIMD2<Float>], _ thick: Float, _ color: Int, _ s: Surface = .matte, gain: Float = 1) {
        let f = outline.map { V3($0.x, $0.y, thick / 2) }, b = outline.map { V3($0.x, $0.y, -thick / 2) }
        face(f, normals: f.map { _ in [0, 0, 1] }, color, s, gain: gain)
        face(b, normals: b.map { _ in [0, 0, -1] }, color, s, gain: gain)
        let mid = outline.reduce(.zero, +) / Float(outline.count)
        for k in outline.indices {
            let j = (k + 1) % outline.count, e = outline[j] - outline[k]
            var n = SIMD2(e.y, -e.x)
            if simd_dot(n, outline[k] - mid) < 0 { n = -n }
            let n3 = simd_normalize(V3(n.x, n.y, 0))
            face([f[k], f[j], b[j], b[k]], normals: [n3, n3, n3, n3], color, s, gain: gain)
        }
    }

    /// A half pipe lying along Z, open underneath. `from` and `to` are angles, 0 to pi, for partial shells.
    func vault(_ r: Float, _ length: Float, at p: V3 = .zero, rise: Float = 1, sides: Int = 14, _ color: Int, _ s: Surface, ends: Bool = true, gain: Float = 1) {
        let sides = Self.compact ? min(7, sides) : sides
        for k in 0..<sides {
            let a = Float(k) / Float(sides) * .pi, b = Float(k + 1) / Float(sides) * .pi
            func pt(_ t: Float, _ z: Float) -> V3 { p + [cos(t) * r, sin(t) * r * rise, z] }
            func nm(_ t: Float) -> V3 { simd_normalize([cos(t) * rise, sin(t), 0]) }
            let h = length / 2
            face([pt(a, -h), pt(b, -h), pt(b, h), pt(a, h)], normals: [nm(a), nm(b), nm(b), nm(a)],
                 uv: [[-h, a * r], [-h, b * r], [h, b * r], [h, a * r]], color, s, gain: gain)
            if ends {
                for z in [-h, h] { face([p + [0, 0, z], pt(a, z), pt(b, z)], normals: Array(repeating: [0, 0, z > 0 ? 1 : -1], count: 3), color, s, gain: gain) }
            }
        }
    }

    // MARK: Windows and plants

    /// One window facing +Z. Most are lit, some are dark, always the same ones.
    func window(_ w: Float, _ h: Float, at p: V3, lit: Float = 0.75, _ color: Int = 0xffc070) {
        let on = Float.random(in: 0...1, using: &dice) < lit, warm = Float.random(in: 0.75...1.5, using: &dice)
        let q: [V3] = [p + [-w / 2, 0, 0], p + [w / 2, 0, 0], p + [w / 2, h, 0], p + [-w / 2, h, 0]]
        face(q, normals: q.map { _ in [0, 0, 1] }, on ? color : 0x4a6076, on ? .glow : .matte, gain: on ? warm : 1)
    }

    /// Windows around a round wall.
    func windows(round r: Float, y: Float, count: Int, _ w: Float, _ h: Float, lean: Float = 0, lit: Float = 0.75, _ color: Int = 0xffc070) {
        ring(count, phase: 0.13) { _ in at([0, y, r + 0.003], tilt: -lean) { window(w, h, at: .zero, lit: lit, color) } }
    }

    /// Windows on all four sides of a box of width `w` and depth `d` centered on the frame.
    func windows(box w: Float, _ d: Float, y: Float, each: Float, _ ww: Float, _ h: Float, lit: Float = 0.75, _ color: Int = 0xffc070) {
        for (k, (side, out)) in [(w, d), (d, w), (w, d), (d, w)].enumerated() {
            let n = max(1, Int((side - 0.04) / each))
            at(.zero, turn: Float(k) * .pi / 2) {
                for j in 0..<n { window(ww, h, at: [(Float(j) - Float(n - 1) / 2) * each, y, out / 2 + 0.003], lit: lit, color) }
            }
        }
    }

    func tree(_ h: Float, at p: V3) {
        let greens = [0x43a047, 0x7cc242, 0x2b8a57, 0xa8d14b]
        rod(p, p + [0, h * 0.5, 0], h * 0.05, sides: 5, 0x6b4630, .matte)
        for _ in 0..<3 {
            let o = V3(.random(in: -1...1, using: &dice), .random(in: 0...1, using: &dice), .random(in: -1...1, using: &dice)) * h * 0.18
            ball(h * .random(in: 0.2...0.3, using: &dice), at: p + [0, h * 0.62, 0] + o, sides: 8, greens.randomElement(using: &dice)!)
        }
    }

    func bush(_ r: Float, at p: V3, _ color: Int? = nil) {
        dome(r, at: p, sides: 7, steps: 3, color ?? [0x4fae4a, 0x86c947, 0x2f9159].randomElement(using: &dice)!)
    }

    /// Struts along the edges of a subdivided icosahedron, the classic glass dome.
    func lattice(_ r: Float, at p: V3, thick: Float, _ color: Int) {
        if Self.compact {
            // Retain the dome silhouette with three arches instead of a dense truss.
            ring(3) { _ in
                for k in 0..<6 {
                    let a = Float(k) * .pi / 6, b = Float(k + 1) * .pi / 6
                    rod(p + [cos(a) * r, sin(a) * r, 0], p + [cos(b) * r, sin(b) * r, 0],
                        thick, sides: 4, color, .matte)
                }
            }
            return
        }
        let g = (1 + Float(5).squareRoot()) / 2
        let v: [V3] = [[-1, g, 0], [1, g, 0], [-1, -g, 0], [1, -g, 0], [0, -1, g], [0, 1, g], [0, -1, -g], [0, 1, -g], [g, 0, -1], [g, 0, 1], [-g, 0, -1], [-g, 0, 1]].map(simd_normalize)
        let tris = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
                    [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
        // Turn a vertex to the top so the rings run level.
        let up = simd_quatf(from: v[0], to: [0, 1, 0])
        var seen = Set<[Int]>()
        func code(_ v: V3) -> Int {
            let q = (v * 50).rounded(.toNearestOrAwayFromZero)
            return Int(q.x) * 40_000 + Int(q.y) * 200 + Int(q.z)
        }
        for t in tris {
            let a = v[t[0]], b = v[t[1]], c = v[t[2]]
            let ab = simd_normalize(a + b), bc = simd_normalize(b + c), ca = simd_normalize(c + a)
            for (s, e) in [(a, ab), (ab, b), (b, bc), (bc, c), (c, ca), (ca, a), (ab, bc), (bc, ca), (ca, ab)] {
                let s = up.act(s), e = up.act(e)
                guard s.y > -0.02, e.y > -0.02 else { continue }
                let key = [code(s), code(e)].sorted()
                if seen.insert(key).inserted { rod(p + s * r, p + e * r, thick, sides: 4, color, .matte) }
            }
        }
    }

    /// A flat band around a tower, much cheaper than a torus.
    func band(_ r: Float, _ h: Float, at p: V3, sides: Int, _ color: Int) {
        lathe([[r - 0.004, 0], [r + 0.005, 0], [r + 0.005, h], [r - 0.004, h]], sides: sides, at: p, color, .matte)
    }

    // MARK: Result

    /// Copies another finished mesh into this one, so a whole block of the city can be drawn at once.
    func add(_ other: Mesh, at offset: V3) {
        for (s, o) in other.parts {
            let part = buffer(s)
            let base = UInt32(part.p.count)
            part.p.append(contentsOf: o.p.lazy.map { $0 + offset })
            part.n.append(contentsOf: o.n); part.uv.append(contentsOf: o.uv); part.c.append(contentsOf: o.c)
            part.i.append(contentsOf: o.i.lazy.map { $0 + base })
        }
    }

    func node() -> SCNNode {
        let out = SCNNode()
        let sources = Part()
        let count = parts.values.reduce(0) { $0 + $1.p.count }
        sources.p.reserveCapacity(count)
        sources.n.reserveCapacity(count)
        sources.uv.reserveCapacity(count)
        sources.c.reserveCapacity(count)
        var elements: [SCNGeometryElement] = [], materials: [SCNMaterial] = []
        for s in Surface.allCases {
            guard let part = parts[s] else { continue }
            let base = UInt32(sources.p.count)
            sources.p += part.p; sources.n += part.n; sources.uv += part.uv; sources.c += part.c
            elements.append(SCNGeometryElement(indices: part.i.map { $0 + base }, primitiveType: .triangles))
            materials.append(Surfaces.material(s))
        }
        func source<T>(_ a: [T], _ semantic: SCNGeometrySource.Semantic, _ parts: Int) -> SCNGeometrySource {
            SCNGeometrySource(data: a.withUnsafeBytes { Data($0) }, semantic: semantic, vectorCount: a.count, usesFloatComponents: true,
                              componentsPerVector: parts, bytesPerComponent: 4, dataOffset: 0, dataStride: MemoryLayout<T>.stride)
        }
        let g = SCNGeometry(sources: [source(sources.p, .vertex, 3), source(sources.n, .normal, 3), source(sources.uv, .texcoord, 2), source(sources.c, .color, 4)], elements: elements)
        g.materials = materials
        out.geometry = g
        return out
    }

    var triangles: Int { parts.values.reduce(0) { $0 + $1.i.count / 3 } }
}

/// The shared materials. Color comes from the vertices; these add texture, shine and light.
enum Surfaces {
    private static var made: [Mesh.Surface: SCNMaterial] = [:]

    static func material(_ s: Mesh.Surface) -> SCNMaterial {
        if let m = made[s] { return m }
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = PColor.white
        m.metalness.contents = 0
        m.roughness.contents = 0.8
        switch s {
        case .matte:
            // Faint panel seams and wear.
            texture(m, 128, repeats: 1 / 0.5) { c, n, d in
                c.setFillColor(PColor.white.cgColor); c.fill(CGRect(x: 0, y: 0, width: n, height: n))
                for _ in 0..<260 {
                    let v = CGFloat.random(in: 0.82...0.95, using: &d), w = CGFloat.random(in: 1...9, using: &d)
                    c.setFillColor(PColor(white: v, alpha: 0.35).cgColor)
                    c.fill(CGRect(x: .random(in: 0...CGFloat(n), using: &d), y: .random(in: 0...CGFloat(n), using: &d), width: w, height: CGFloat.random(in: 1...4, using: &d)))
                }
                c.setStrokeColor(PColor(white: 0.45, alpha: 0.5).cgColor)
                c.stroke(CGRect(x: 0, y: 0, width: n / 2, height: n)); c.stroke(CGRect(x: 0, y: 0, width: n, height: n / 2))
            }
        case .printed:
            // Layers laid down by a printer, one bead of melted soil at a time.
            m.roughness.contents = 0.92
            texture(m, 128, repeats: 1 / 0.4) { c, n, d in
                for row in 0..<(n / 8) {
                    let tone = CGFloat.random(in: 0.94...1, using: &d)
                    for k in 0..<8 {
                        c.setFillColor(PColor(white: tone * [0.84, 0.93, 0.98, 1, 1, 0.99, 0.96, 0.91][k], alpha: 1).cgColor)
                        c.fill(CGRect(x: 0, y: row * 8 + k, width: n, height: 1))
                    }
                }
            }
        case .metal, .hull:
            // The hull is polished, but kept bright enough to read as steel from far away.
            m.metalness.contents = s == .hull ? 0.55 : 0.95
            m.roughness.contents = s == .hull ? 0.28 : 0.34
            // Rolled rings welded one on another.
            texture(m, 128, repeats: 1 / 0.6) { c, n, d in
                for row in 0..<4 {
                    c.setFillColor(PColor(white: .random(in: 0.88...1, using: &d), alpha: 1).cgColor)
                    c.fill(CGRect(x: 0, y: row * n / 4, width: n, height: n / 4))
                    c.setFillColor(PColor(white: 0.55, alpha: 1).cgColor)
                    c.fill(CGRect(x: 0, y: row * n / 4, width: n, height: 1))
                }
            }
        case .panel:
            m.metalness.contents = 0.35
            m.roughness.contents = 0.2
            texture(m, 128, repeats: 1 / 0.16) { c, n, d in
                for x in 0..<4 { for y in 0..<4 {
                    let v = CGFloat.random(in: 0.75...1, using: &d)
                    c.setFillColor(PColor(white: v, alpha: 1).cgColor)
                    c.fill(CGRect(x: x * n / 4, y: y * n / 4, width: n / 4, height: n / 4))
                } }
                c.setStrokeColor(PColor(white: 0.25, alpha: 1).cgColor); c.setLineWidth(3)
                for k in 0...4 {
                    let q = CGFloat(k * n / 4), n = CGFloat(n)
                    c.strokeLineSegments(between: [CGPoint(x: q, y: 0), CGPoint(x: q, y: n), CGPoint(x: 0, y: q), CGPoint(x: n, y: q)])
                }
            }
        case .tile:
            m.roughness.contents = 0.5
            // Hexagonal heat shield tiles.
            texture(m, 128, repeats: 1 / 0.12) { c, n, d in
                c.setFillColor(PColor(white: 0.25, alpha: 1).cgColor); c.fill(CGRect(x: 0, y: 0, width: n, height: n))
                let w = CGFloat(n) / 4, h = CGFloat(n) / 4
                for row in -1...4 { for col in -1...4 {
                    let x = (CGFloat(col) + (row % 2 == 0 ? 0.5 : 1)) * w, y = (CGFloat(row) + 0.5) * h
                    c.setFillColor(PColor(white: .random(in: 0.7...1, using: &d), alpha: 1).cgColor)
                    c.move(to: CGPoint(x: x, y: y + h * 0.6))
                    for k in 1..<6 { let a = CGFloat(k) * .pi / 3; c.addLine(to: CGPoint(x: x + sin(a) * w * 0.52, y: y + cos(a) * h * 0.6)) }
                    c.closePath(); c.fillPath()
                } }
            }
        case .glow:
            m.lightingModel = .constant
        case .glass:
            // Plain shading here. Physically based glass picks up so much sky that nothing shows through it.
            m.lightingModel = .blinn
            m.specular.contents = PColor(white: 0.9, alpha: 1)
            m.shininess = 0.9
            m.transparency = 0.2
            m.writesToDepthBuffer = false
            m.isDoubleSided = false
        }
        made[s] = m
        return m
    }

    private static func texture(_ m: SCNMaterial, _ n: Int, repeats: Float, _ draw: (CGContext, Int, inout Dice) -> Void) {
        let c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        var d = Dice(state: UInt64(n) + UInt64(repeats * 100))
        draw(c, n, &d)
        m.diffuse.contents = c.makeImage()!
        m.diffuse.contentsTransform = SCNMatrix4MakeScale(SCNFloat(repeats), SCNFloat(repeats), 1)
        m.diffuse.wrapS = .repeat
        m.diffuse.wrapT = .repeat
        m.diffuse.mipFilter = .linear
        m.diffuse.maxAnisotropy = 4
    }

    /// Light from every direction: a butterscotch sky, a bright hazy horizon and red ground. Steel and glass reflect it.
    static func sky() -> CGImage {
        let w = 256, h = 128
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let stops: [(CGFloat, Int)] = [(0, 0x4a261c), (0.38, 0x8a4a30), (0.49, 0xc98a5e), (0.52, 0xffe3bd), (0.62, 0xdcae90), (0.8, 0x9a8494), (1, 0x6d6a86)]
        let g = CGGradient(colorsSpace: nil, colors: stops.map { hex($0.1).cgColor } as CFArray, locations: stops.map(\.0))!
        c.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: h), options: [])
        // The low sun and its halo.
        let sun = CGGradient(colorsSpace: nil, colors: [hex(0xffffff).cgColor, hex(0xfff0d0, 0.7).cgColor, hex(0xffe0b0, 0).cgColor] as CFArray, locations: [0, 0.25, 1])!
        c.drawRadialGradient(sun, startCenter: CGPoint(x: 70, y: 84), startRadius: 0, endCenter: CGPoint(x: 70, y: 84), endRadius: 34, options: [])
        return c.makeImage()!
    }
}

#if os(macOS)
typealias SCNFloat = CGFloat
#else
typealias SCNFloat = Float
#endif
