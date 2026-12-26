import SceneKit
import SwiftUI

/// The real planet, from NASA and USGS Viking images, with the landing sites pinned at their true coordinates.
@MainActor final class Planet {
    let scene = SCNScene(), camera = SCNNode()
    private let globe = SCNNode()
    private var pins: [String: SCNNode] = [:]
    static var map: Any? = Bundle.main.url(forResource: "mars", withExtension: "jpg")

    init() {
        scene.background.contents = PColor.clear
        camera.camera = SCNCamera()
        camera.camera!.fieldOfView = 34
        camera.simdPosition = [0, 0, 4.3]
        scene.rootNode.addChildNode(camera)
        // Latitude and longitude laid out by hand, so the picture and the pins cannot disagree. The map starts at 180 degrees east.
        let rows = 48, cols = 96
        var p: [SCNVector3] = [], uv: [CGPoint] = [], idx: [Int32] = []
        for r in 0...rows { for c in 0...cols {
            let u = Double(c) / Double(cols), v = Double(r) / Double(rows)
            p.append(SCNVector3(Self.point(90 - v * 180, 180 + u * 360)))
            uv.append(CGPoint(x: u, y: v))
        } }
        for r in 0..<rows { for c in 0..<cols {
            let a = Int32(r * (cols + 1) + c), b = a + 1, d = a + Int32(cols + 1), e = d + 1
            idx += [a, d, b, b, d, e]
        } }
        let g = SCNGeometry(sources: [SCNGeometrySource(vertices: p), SCNGeometrySource(normals: p), SCNGeometrySource(textureCoordinates: uv)], elements: [SCNGeometryElement(indices: idx, primitiveType: .triangles)])
        g.firstMaterial!.diffuse.contents = Self.map
        g.firstMaterial!.lightingModel = .lambert
        // The mosaic is flat and dim on its own. Lift it, and warm the bright dust against the blue-gray basalt.
        g.firstMaterial!.shaderModifiers = [.surface: "float3 c = _surface.diffuse.rgb; float l = dot(c, float3(0.3, 0.6, 0.1)); c = mix(float3(l), c, 1.35); _surface.diffuse.rgb = saturate(c * mix(float3(1.25, 1.45, 2.0), float3(2.1, 1.65, 1.35), smoothstep(0.05, 0.28, l)));"]
        globe.geometry = g
        for s in Site.all {
            let m = SCNMaterial(); m.lightingModel = .constant; m.diffuse.contents = hex(0xFFC93D)
            let pin = SCNNode(geometry: SCNSphere(radius: 0.017)); pin.geometry!.firstMaterial = m
            pin.simdPosition = Self.point(s.latitude, s.longitude) * 1.01
            let ring = SCNTorus(ringRadius: 0.034, pipeRadius: 0.0036)
            ring.ringSegmentCount = 32
            ring.pipeSegmentCount = 5
            let rim = SCNMaterial()
            rim.lightingModel = .constant
            rim.diffuse.contents = hex(0xFFF8CF)
            ring.firstMaterial = rim
            let halo = SCNNode(geometry: ring)
            halo.simdOrientation = simd_quatf(from: [0, 1, 0], to: simd_normalize(pin.simdPosition))
            pin.addChildNode(halo)
            globe.addChildNode(pin); pins[s.id] = pin
        }
        scene.rootNode.addChildNode(globe)
        let sun = SCNNode(); sun.light = SCNLight(); sun.light!.type = .directional; sun.light!.intensity = 1500; sun.light!.color = hex(0xFFF0DC)
        sun.simdPosition = [-4, 2, 1.65]; sun.simdLook(at: .zero); scene.rootNode.addChildNode(sun)
        let fill = SCNNode(); fill.light = SCNLight(); fill.light!.type = .ambient; fill.light!.intensity = 185; fill.light!.color = hex(0x8A8CF0); scene.rootNode.addChildNode(fill)
        show(Site.all[0], animated: false)
    }

    /// East is to the right when seen from +Z.
    private static func point(_ lat: Double, _ lon: Double) -> SIMD3<Float> {
        let a = Float(lat * .pi / 180), o = Float(lon * .pi / 180)
        return [cos(a) * sin(o), sin(a), cos(a) * cos(o)]
    }

    func show(_ s: Site, animated: Bool = true) {
        let q = simd_quatf(angle: Float((s.latitude - 14) * .pi / 180), axis: [1, 0, 0]) * simd_quatf(angle: Float(-s.longitude * .pi / 180), axis: [0, 1, 0])
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 1.1 : 0
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        globe.simdOrientation = q
        for (id, p) in pins {
            p.simdScale = .init(repeating: id == s.id ? 1.9 : 0.8)
            p.geometry!.firstMaterial!.diffuse.contents = hex(id == s.id ? 0xFFBD3B : 0xFFF4DC)
            p.childNodes.first?.isHidden = id != s.id
        }
        SCNTransaction.commit()
    }
}

struct TitleView: View {
    let game: Game
    @State private var planet: Planet?
    @State private var cityOpen = false
    @State private var pick = 0
    @State private var confirm = false
    // The first autosave should not reshape the title while it fades away.
    @State private var returning: Bool

    init(game: Game) {
        self.game = game
        _returning = State(initialValue: game.canResume)
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let site = Site.all[pick]
        ZStack {
            LaunchSky().ignoresSafeArea()
            VStack(spacing: 0) {
                Text("COLONY").font(.poster(returning ? 78 : 92)).tracking(5)
                    .foregroundStyle(LinearGradient(colors: [.white, Ink.cream, Color(rgb: 0xFFCB90)], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Color(rgb: 0xD94537), radius: 0, x: 0, y: 3)
                    .lineLimit(1).minimumScaleFactor(0.7)
                ZStack {
                    if let planet { SceneBox(scene: planet.scene, camera: planet.camera) }
                    else { Color.clear }
                }.background {
                    GeometryReader { g in       // air: a soft glow just past the edge of the globe
                        let r = min(g.size.width, g.size.height) * 0.391
                        RadialGradient(stops: [.init(color: Ink.sun.opacity(0.8), location: 0.73), .init(color: Ink.coral.opacity(0.45), location: 0.8), .init(color: .clear, location: 1)], center: .center, startRadius: 0, endRadius: r * 1.33)
                        TransferArc(near: false)
                    }
                }
                .overlay { TransferArc(near: true) }
                .frame(maxHeight: 420).padding(.vertical, -4)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        arrow("chevron.left", "Previous site", -1)
                        VStack(spacing: 0) {
                            Text(site.name).font(.poster(34)).textCase(.uppercase).lineLimit(1).minimumScaleFactor(0.6)
                            Text("\(site.coordinates)   \(site.elevation.formatted()) km").font(.caption.monospaced()).opacity(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        arrow("chevron.right", "Next site", 1)
                    }
                    Text(site.tradeoff).font(.subheadline.weight(.semibold)).foregroundStyle(Ink.sun).frame(maxWidth: .infinity).multilineTextAlignment(.center).accessibilityHint(site.summary)
                    HStack { gauge("drop.fill", "Water", site.water / 1.4, Ink.sky); gauge("cube.fill", "Iron", site.iron / 1.6, Ink.coral); gauge("sun.max.fill", "Sun", (site.sunlight - 0.7) / 0.62, Ink.sun) }
                    HStack(spacing: 10) {
                        #if os(iOS)
                        Button { cityOpen = true } label: {
                            Text("Build a city").frame(maxWidth: .infinity)
                        }.buttonStyle(Slab(ink: Ink.coral, size: 21))
                        #endif
                        Button { if game.canResume { confirm = true } else { game.begin(site) } } label: {
                            Text("Land here").frame(maxWidth: .infinity)
                        }.buttonStyle(Slab(ink: Ink.sun, size: 21))
                    }
                    if returning { Button { game.resume() } label: { Text("Back to \(game.city.site.name), \(String(game.city.year))").frame(maxWidth: .infinity) }.buttonStyle(Slab(ink: Ink.cream, size: 18)) }
                }
                .padding(16)
                .background(LinearGradient(colors: [Color(rgb: 0x242241), Ink.deep], startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 24))
                .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Ink.cream.opacity(0.24)) }
                .layoutPriority(1)      // on a short screen the globe gives way, not the words
            }
            .padding(14).frame(maxWidth: 520)
        }
        .foregroundStyle(Ink.cream)
        #if os(iOS)
        .fullScreenCover(isPresented: $cityOpen) {
            CityArrival(site: site.id) { cityOpen = false }
                .statusBarHidden(true)
        }
        #endif
        .confirmationDialog("Replace your colony at \(game.city.site.name)?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Start a new colony", role: .destructive) { game.begin(site) }
        }
        .task {
            // Present the controls before setting up SceneKit. Build the
            // globe once per visit, even if the title view updates again.
            guard planet == nil else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            let globe = Planet()
            globe.show(Site.all[pick], animated: false)
            planet = globe
        }
        .onChange(of: pick) { planet?.show(Site.all[pick], animated: !reduceMotion) }
    }

    private func arrow(_ icon: String, _ name: String, _ d: Int) -> some View {
        Button { pick = (pick + d + Site.all.count) % Site.all.count; Sound.play(.tap) } label: { Image(systemName: icon).font(.title3.bold()).frame(width: 44, height: 44).background(Ink.dusk, in: .circle) }
            .buttonStyle(.plain).accessibilityLabel(name)
    }

    private func gauge(_ icon: String, _ name: String, _ v: Double, _ ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) { Label(name, systemImage: icon).font(.label(12)).foregroundStyle(ink); Bar(value: v, ink: ink, height: 6) }
    }
}

#if os(iOS)
/// Keep the sky up until the first terrain frame has reached WebKit.
/// The cover is discarded on arrival, including when resuming an old city.
private struct CityArrival: View {
    let site: String
    let close: () -> Void
    @State private var ready = false

    var body: some View {
        ZStack {
            CityGame(site: site, ready: { ready = true }, close: close)
                .ignoresSafeArea().accessibilityHidden(!ready)
            if !ready {
                LaunchSky().ignoresSafeArea()
                VStack(spacing: -2) {
                    ShipShape()
                        .fill(LinearGradient(colors: [Ink.cream, .white, Ink.sky], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 34, height: 82)
                    Capsule()
                        .fill(LinearGradient(colors: [.white, Ink.sun, Ink.coral.opacity(0)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 12, height: 42)
                        .shadow(color: Ink.coral, radius: 9)
                }
                .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .topTrailing) {
            if !ready {
                Button(action: close) {
                    Image(systemName: "xmark.circle.fill").font(.title2)
                        .foregroundStyle(Ink.cream).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Cancel landing")
                .padding(8)
            }
        }
    }
}
#endif

/// Fixed stars and two distant mountain silhouettes, drawn once per layout.
private struct LaunchSky: View {
    var body: some View {
        Canvas { g, size in
            let w = size.width, h = size.height
            let sky = Gradient(colors: [Color(rgb: 0x060920), Color(rgb: 0x19183B), Color(rgb: 0x5E3055), Color(rgb: 0xFC7850), Ink.deep])
            g.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(sky, startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            var seed = Dice(state: 2031)
            for k in 0..<170 {
                let x = CGFloat.random(in: 0...w, using: &seed)
                let y = CGFloat.random(in: 0...(h * 0.68), using: &seed)
                let r = CGFloat.random(in: 0.35...1.1, using: &seed)
                let ink = k % 5 == 0 ? Ink.sky : Ink.cream
                g.fill(Path(ellipseIn: CGRect(x: x-r, y: y-r, width: 2*r, height: 2*r)), with: .color(ink.opacity(Double(r) * 0.7)))
                if k % 23 == 0 {
                    var p = Path()
                    p.move(to: CGPoint(x: x - 3, y: y)); p.addLine(to: CGPoint(x: x + 3, y: y))
                    p.move(to: CGPoint(x: x, y: y - 4)); p.addLine(to: CGPoint(x: x, y: y + 4))
                    g.stroke(p, with: .color(ink.opacity(0.83)), lineWidth: 0.75)
                }
            }
            for i in 0...1 {
                var ridge = Path()
                ridge.move(to: CGPoint(x: 0, y: h))
                for k in 0...40 {
                    let x = CGFloat(k) / 40
                    let height = 0.74 + CGFloat(i) * 0.08 - abs(x - 0.5) * 0.31
                    let y = height + CGFloat.random(in: -0.022...0.022, using: &seed)
                    ridge.addLine(to: CGPoint(x: x * w, y: y * h))
                }
                ridge.addLine(to: CGPoint(x: w, y: h))
                g.fill(ridge, with: .color(i == 0 ? Color(rgb: 0x82394E) : Ink.night))
            }
        }.accessibilityHidden(true)
    }
}

/// Draw the far side behind the 3D globe. Only the lower arc crosses the disc.
private struct TransferArc: View {
    let near: Bool
    var body: some View {
        Canvas { g, size in
            let r = min(size.width, size.height) * 0.39
            guard r > 12 else { return }
            g.translateBy(x: size.width / 2, y: size.height / 2)
            g.rotate(by: .degrees(-19))
            let w = min(size.width * 0.49, r * 1.55)
            let h = r * 0.46
            var path = Path()
            path.move(to: CGPoint(x: -w, y: 0))
            let y = (near ? h : -h) * 4 / 3
            path.addCurve(to: CGPoint(x: w, y: 0), control1: CGPoint(x: -w, y: y), control2: CGPoint(x: w, y: y))
            let c = Ink.cream.opacity(near ? 0.72 : 0.48)
            g.stroke(path, with: .color(c), style: StrokeStyle(lineWidth: 1.1, lineCap: .round, dash: near ? [] : [2, 5]))
            if near {
                g.translateBy(x: w * 0.79, y: h * 0.68)
                g.rotate(by: .degrees(67))
                g.fill(Path(ellipseIn: CGRect(x: -13, y: -13, width: 26, height: 26)), with: .color(Ink.deep.opacity(0.8)))
                g.fill(ShipShape().path(in: CGRect(x: -4, y: -10, width: 8, height: 17)), with: .color(Ink.cream))
                g.fill(Path(ellipseIn: CGRect(x: -1.5, y: 7, width: 3, height: 4)), with: .color(Ink.sun))
            }
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}
