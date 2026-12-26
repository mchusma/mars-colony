import SceneKit

/// The land around and under the colony. Shape is a height map; color and fine relief come from a shader, so it stays sharp at any zoom.
enum Ground {
    static let half = Float(City.size / 2)

    static func node(_ city: City) -> SCNNode {
        let out = SCNNode()
        out.addChildNode(land(city))
        out.addChildNode(rocks(city))
        return out
    }

    /// Shows the building grid while a tool is held.
    static func showGrid(_ on: Bool, in node: SCNNode) {
        node.childNode(withName: "land", recursively: true)?.geometry?.firstMaterial?.setValue(NSNumber(value: on ? Float(1) : 0), forKey: "grid")
    }

    // MARK: Shape

    private static func hash(_ x: Int, _ y: Int) -> Float {
        var h = UInt32(truncatingIfNeeded: x &* 374_761_393 &+ y &* 668_265_263)
        h = (h ^ (h >> 13)) &* 1_274_126_177
        return Float((h ^ (h >> 16)) & 0xffff) / 65_535
    }

    private static func noise(_ x: Float, _ y: Float) -> Float {
        let fx = x.rounded(.down), fy = y.rounded(.down), i = Int(fx), j = Int(fy)
        let u = ease(0, 1, x - fx), v = ease(0, 1, y - fy)
        let a = hash(i, j) + (hash(i + 1, j) - hash(i, j)) * u
        let b = hash(i, j + 1) + (hash(i + 1, j + 1) - hash(i, j + 1)) * u
        return a + (b - a) * v
    }

    private static func land(_ city: City) -> SCNNode {
        let n = Mesh.compact ? 76 : 150, size: Float = 150, step = size / Float(n)
        let site = city.site, hills = Float(site.hills)
        var dice = Dice(state: UInt64(abs(site.longitude) * 100))
        let craters = (0..<12).map { _ -> (SIMD2<Float>, Float) in
            let a = Float.random(in: 0...(2 * .pi), using: &dice), d = Float.random(in: 21...52, using: &dice)
            return ([cos(a) * d, sin(a) * d], .random(in: 1.4...4.5, using: &dice))
        }
        func height(_ x: Float, _ z: Float) -> Float {
            let d = max(abs(x), abs(z)), far = ease(half + 1, half + 26, d), near = ease(half + 0.5, half + 4, d)
            guard d > half + 0.5 else { return 0 }
            var ridge: Float = 0, amp: Float = 1, f: Float = 0.055
            for k in 0..<4 {
                ridge += amp * (1 - abs(2 * noise(x * f + 31 + Float(k) * 7, z * f + 17) - 1))
                amp *= 0.48; f *= 2.1
            }
            var h = far * hills * max(0, ridge - 0.95) * 6.5 + near * (noise(x * 0.16, z * 0.16) - 0.45) * 0.9
            for (c, r) in craters {
                let q = simd_distance(c, [x, z]) / r
                if q < 1.8 { h += near * r * (q < 1 ? 0.32 * (q * q - 1) + 0.13 * q * q : 0.13 * (1 - ease(1, 1.8, q))) }
            }
            return h
        }
        var p: [V3] = [], hs = [Float](repeating: 0, count: (n + 1) * (n + 1))
        for j in 0...n { for i in 0...n { hs[j * (n + 1) + i] = height(Float(i) * step - size / 2, Float(j) * step - size / 2) } }
        var normals: [V3] = []
        for j in 0...n { for i in 0...n {
            func at(_ a: Int, _ b: Int) -> Float { hs[min(n, max(0, b)) * (n + 1) + min(n, max(0, a))] }
            p.append([Float(i) * step - size / 2, at(i, j), Float(j) * step - size / 2])
            normals.append(simd_normalize([at(i - 1, j) - at(i + 1, j), 2 * step, at(i, j - 1) - at(i, j + 1)]))
        } }
        var idx: [UInt32] = []
        for j in 0..<n { for i in 0..<n {
            let a = UInt32(j * (n + 1) + i), b = a + 1, c = a + UInt32(n + 1), d = c + 1
            idx += [a, c, b, b, c, d]
        } }
        let g = SCNGeometry(sources: [SCNGeometrySource(vertices: p.map { SCNVector3($0) }), SCNGeometrySource(normals: normals.map { SCNVector3($0) }),
                                      SCNGeometrySource(textureCoordinates: p.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.z)) })],
                            elements: [SCNGeometryElement(indices: idx, primitiveType: .triangles)])
        g.firstMaterial = material(city)
        let node = SCNNode(geometry: g)
        node.name = "land"
        node.castsShadow = !Mesh.compact && hills > 0.6
        return node
    }

    // MARK: Color

    /// Shadowed soil, sunlit soil, bright dust and dark sand. Mars is butterscotch, ocher and slate at least as often as it is red.
    static func palette(_ site: String) -> [Int] {
        switch site {
        case "AP-9": [0xa8745c, 0xd3a585, 0xeed9c4, 0x6b7a94]      // rose dust over a glacier
        case "EM-16": [0x7f6a78, 0xb39a96, 0xddcfc4, 0x4f6484]     // violet hills
        case "PM-1": [0xa98d5e, 0xd6bb86, 0xf3e6bd, 0x6d8472]      // golden, with olive sand
        case "MER": [0xb27a6c, 0xdba993, 0xf4d8c2, 0x55618c]       // salmon plains, blue-gray hematite
        default: [0xb58d6c, 0xdcba94, 0xf3e3c6, 0x74849f]          // butterscotch
        }
    }

    private static func material(_ city: City) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.roughness.contents = 0.95
        m.metalness.contents = 0
        m.shaderModifiers = [.surface: shader]
        // One texel for each tile: red is water, green is iron, blue is rock.
        let n = City.size
        var px = [UInt8](repeating: 255, count: n * n * 4)
        for i in city.terrain.indices {
            px[i * 4] = city.terrain[i] == .ice ? 255 : 0
            px[i * 4 + 1] = city.terrain[i] == .ore ? 255 : 0
            px[i * 4 + 2] = city.terrain[i] == .rock ? 255 : 0
        }
        let image = CGImage(width: n, height: n, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.linearSRGB)!,
                            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: CGDataProvider(data: Data(px) as CFData)!,
                            decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
        m.setValue(SCNMaterialProperty(contents: image), forKey: "mask")
        m.setValue(NSNumber(value: Float(0)), forKey: "grid")
        for (name, color) in zip(["low", "high", "pale", "sand"], palette(city.site.id)) { m.setValue(NSValue(scnVector3: SCNVector3(linear(color))), forKey: name) }
        m.setValue(NSNumber(value: Float(city.site.id == "MER" ? 1 : 0)), forKey: "sulfate")
        return m
    }

    // On smaller GPUs skip the three expensive per-fragment relief samples.
    // Keep the resource edges, dust colors, lighting and grid identical.
    private static let shader = """
    #pragma arguments
    texture2d<float, access::sample> mask;
    float grid;
    float sulfate;
    float3 low;
    float3 high;
    float3 pale;
    float3 sand;

    #pragma declaration
    static float gh(float2 p) { p = fract(p * float2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
    static float gn(float2 p) {
        float2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
        return mix(mix(gh(i), gh(i + float2(1, 0)), f.x), mix(gh(i + float2(0, 1)), gh(i + float2(1, 1)), f.x), f.y);
    }
    static float gf(float2 p) { return gn(p) * 0.55 + gn(p * 2.03 + 7.1) * 0.29 + gn(p * 4.1 + 3.7) * 0.16; }
    // Distance to the nearest cell wall, for polygon cracks.
    static float2 gcell(float2 p) {
        float2 i = floor(p), f = fract(p); float a = 8.0, b = 8.0; 
        for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
            float2 o = float2(x, y), c = o + float2(gh(i + o), gh(i + o + 19.7)) * 0.85 - f; float d = dot(c, c);
            if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
        }
        return float2(sqrt(a), sqrt(b) - sqrt(a));
    }
    static float grelief(float2 p) {
        // Wind ripples that come and go, small craters, and grit.
        float calm = smoothstep(0.42, 0.68, gf(p * 0.23 + 4.0));
        float2 q = p + 0.55 * float2(gf(p * 0.6), gf(p * 0.6 + 9.0));
        float r = (0.5 + 0.5 * sin(dot(q, float2(9.0, 15.0)))) * 0.016 * calm;
        float2 i = floor(p * 0.55), f = fract(p * 0.55) - 0.5;
        float k = gh(i + 3.3);
        if (k > 0.62) {
            float s = 0.10 + 0.22 * gh(i + 8.1), d = length(f - (float2(gh(i + 1.7), gh(i + 5.9)) - 0.5) * 0.4) / s;
            r += (d < 1.0 ? (d * d - 0.75) : 0.25 * (1.0 - smoothstep(1.0, 1.7, d))) * s * 0.32;
        }
        return r + gf(p * 7.0) * 0.022;
    }

    #pragma body
    constexpr sampler ms(filter::linear, address::clamp_to_edge);
    float3 gw = (scn_frame.inverseViewTransform * float4(_surface.position, 1.0)).xyz;
    float2 gp = gw.xz;
    float2 warp = (float2(gf(gp * 1.3), gf(gp * 1.3 + 21.0)) - 0.5) * 1.1;
    float3 gm = mask.sample(ms, (gp + warp + \(half) + 0.5) / \(Float(City.size))).rgb;
    float inside = 1.0 - smoothstep(\(half), \(half) + 2.5, max(abs(gp.x), abs(gp.y)));
    float ice = smoothstep(0.38, 0.62, gm.r) * inside, ore = smoothstep(0.34, 0.64, gm.g) * inside, rock = gm.b * inside;

    float big = gf(gp * 0.16 + 2.0), mid = gf(gp * 0.9), fine = gf(gp * 9.0);
    float3 col = mix(low, high, smoothstep(0.3, 0.72, big));
    col = mix(col, pale, 0.55 * smoothstep(0.52, 0.8, mid));
    col *= 0.80 + 0.36 * fine;
    // Dark volcanic sand drifts across the plain in long streaks.
    float drift = gf(float2(gp.x * 0.22 + gp.y * 0.10, gp.y * 0.62 - gp.x * 0.30) + 13.0);
    col = mix(col, sand * (0.8 + 0.4 * fine), 0.75 * smoothstep(0.55, 0.72, drift));
    col = mix(col, sand * 0.7, rock * 0.5);

    // Iron-rich ground: dark, slightly glinting sand.
    float3 dark = mix(float3(0.045, 0.05, 0.10), float3(0.12, 0.10, 0.19), mid) * (0.75 + 0.5 * fine);
    col = mix(col, dark, ore * 0.92);
    float2 gi = floor(gp * 26.0), gc = fract(gp * 26.0) - 0.5;
    float glint = step(0.90, gh(gi)) * (1.0 - smoothstep(0.12, 0.30, length(gc))) * ore;
    col += glint * float3(0.20, 0.30, 0.55) * (0.4 + gh(gi + 4.0));

    // Water-bearing ground: polygons of dusty ice, or pale layered salts at Meridiani.
    if (ice > 0.001) {
    float2 cell = gcell(gp * 2.1 + warp * 0.5);
    float crack = 1.0 - smoothstep(0.02, 0.10, cell.y);
    float3 frost = mix(float3(0.16, 0.56, 0.72), float3(0.62, 0.90, 0.95), smoothstep(0.3, 0.7, gf(gp * 2.0 + 5.0)));
    frost = mix(frost, float3(0.72, 0.60, 0.42) * (0.85 + 0.25 * sin(gw.x * 7.0 + mid * 9.0)), sulfate);
    frost = mix(frost, col, 0.45 * smoothstep(0.5, 0.78, gf(gp * 1.7 + 11.0)));
    frost = mix(frost, float3(0.05, 0.27, 0.42), crack * 0.6 * (1.0 - sulfate * 0.5));
    col = mix(col, frost, ice);
    }

    \(Mesh.compact ? "" : relief)

    float2 line = abs(fract(gp + 0.5) - 0.5);
    float edge = 1.0 - smoothstep(0.012, 0.03, 0.5 - max(line.x, line.y) < 0.03 ? 0.5 - max(line.x, line.y) : 1.0);
    float board = step(max(abs(gp.x - (\(Float(City.size)) * 0.5 - \(half) - 0.5)), abs(gp.y - (\(Float(City.size)) * 0.5 - \(half) - 0.5))), \(Float(City.size)) * 0.5);
    col = mix(col, float3(1.0, 0.82, 0.55), edge * grid * board * 0.30);

    _surface.diffuse = float4(col, 1.0);
    _surface.roughness = mix(mix(0.96, 0.42, ice * (1.0 - sulfate)), 0.62, ore);
    """

    private static let relief = """
    // Fine relief from the slope of the height function.
    float e = 0.018, h0 = grelief(gp);
    float2 slope = float2(grelief(gp + float2(e, 0)) - h0, grelief(gp + float2(0, e)) - h0) / e;
    slope *= mix(0.95, 0.35, max(ice, ore * 0.4));
    float3 wn = normalize((scn_frame.inverseViewTransform * float4(_surface.normal, 0.0)).xyz);
    wn = normalize(wn - float3(slope.x, 0.0, slope.y));
    _surface.normal = normalize((scn_frame.viewTransform * float4(wn, 0.0)).xyz);
    """

    // MARK: Rocks

    private static func rocks(_ city: City) -> SCNNode {
        let m = Mesh(), n = City.size
        var dice = Dice(state: 7)
        func spot(_ i: Int) -> V3 { [Float(i % n) - half, 0, Float(i / n) - half] }
        for i in city.terrain.indices {
            if city.terrain[i] == .rock {
                boulder(m, at: spot(i) + [.random(in: -0.1...0.1, using: &dice), 0, .random(in: -0.1...0.1, using: &dice)], .random(in: 0.3...0.44, using: &dice), detail: true, &dice)
                for _ in 0..<3 { boulder(m, at: spot(i) + [.random(in: -0.48...0.48, using: &dice), 0, .random(in: -0.48...0.48, using: &dice)], .random(in: 0.06...0.17, using: &dice), detail: false, &dice) }
            } else if Int.random(in: 0..<3, using: &dice) == 0 {
                boulder(m, at: spot(i) + [.random(in: -0.5...0.5, using: &dice), 0, .random(in: -0.5...0.5, using: &dice)], .random(in: 0.014...0.04, using: &dice), detail: false, &dice)
            }
        }
        for _ in 0..<260 {
            let a = Float.random(in: 0...(2 * .pi), using: &dice), d = half * 1.42 + .random(in: 0...26, using: &dice)
            boulder(m, at: [cos(a) * d, -0.12, sin(a) * d], pow(.random(in: 0.25...0.95, using: &dice), 2.6), detail: false, &dice)
        }
        return m.node()
    }

    private static let shapes: (small: [[V3]], big: [[V3]]) = {
        let g = (1 + Float(5).squareRoot()) / 2
        let v: [V3] = [[-1, g, 0], [1, g, 0], [-1, -g, 0], [1, -g, 0], [0, -1, g], [0, 1, g], [0, -1, -g], [0, 1, -g], [g, 0, -1], [g, 0, 1], [-g, 0, -1], [-g, 0, 1]].map(simd_normalize)
        let t = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
                 [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
        let small = t.map { $0.map { v[$0] } }
        let big = small.flatMap { f -> [[V3]] in
            let a = simd_normalize(f[0] + f[1]), b = simd_normalize(f[1] + f[2]), c = simd_normalize(f[2] + f[0])
            return [[f[0], a, c], [a, f[1], b], [c, b, f[2]], [a, b, c]]
        }
        return (small, big)
    }()

    private static func boulder(_ m: Mesh, at p: V3, _ size: Float, detail: Bool, _ dice: inout Dice) {
        let seed = Float.random(in: 0...90, using: &dice)
        let scale = V3(size, size * .random(in: 0.55...0.95, using: &dice), size * .random(in: 0.7...1.05, using: &dice))
        let color = [0x9a7763, 0x7d6a6c, 0xb08a68, 0x5f6478].randomElement(using: &dice)!
        // Neighbors share a direction, so they move together and the faces stay closed.
        func push(_ v: V3) -> V3 {
            let k = 0.72 + 0.5 * noise(v.x * 1.9 + seed, v.y * 1.9 + v.z * 2.7 + seed)
            return v * k * scale
        }
        m.at(p, turn: seed) { for f in detail ? shapes.big : shapes.small where f.contains(where: { $0.y > -0.3 }) { m.face(f.map(push), color, .matte) } }
    }
}
