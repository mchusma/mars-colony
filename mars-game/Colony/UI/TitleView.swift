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
            globe.addChildNode(pin); pins[s.id] = pin
        }
        scene.rootNode.addChildNode(globe)
        let sun = SCNNode(); sun.light = SCNLight(); sun.light!.type = .directional; sun.light!.intensity = 1500; sun.light!.color = hex(0xFFF0DC)
        sun.simdPosition = [-3, 2, 3]; sun.simdLook(at: .zero); scene.rootNode.addChildNode(sun)
        let fill = SCNNode(); fill.light = SCNLight(); fill.light!.type = .ambient; fill.light!.intensity = 260; fill.light!.color = hex(0x8A8CF0); scene.rootNode.addChildNode(fill)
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
        for (id, p) in pins { p.simdScale = .init(repeating: id == s.id ? 1.9 : 0.8); p.geometry!.firstMaterial!.diffuse.contents = hex(id == s.id ? 0xFF6250 : 0xFFF4DC) }
        SCNTransaction.commit()
    }
}

struct TitleView: View {
    let game: Game
    @State private var planet = Planet()
    @State private var pick = 0
    @State private var confirm = false

    var body: some View {
        let site = Site.all[pick]
        ZStack {
            LinearGradient(colors: [Ink.deep, Ink.night, Color(rgb: 0x4B2A78), Color(rgb: 0xC2506A), Color(rgb: 0xFFB35C)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                Text("Colony").font(.poster(96)).textCase(.uppercase).tracking(2).foregroundStyle(Ink.cream).shadow(color: Ink.coral, radius: 0, x: 3, y: 3)
                Text("One ship. One million people. No way back needed.").font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                SceneBox(scene: planet.scene, camera: planet.camera).background {
                    GeometryReader { g in       // air: a soft glow just past the edge of the globe
                        let r = min(g.size.width, g.size.height) * 0.391
                        RadialGradient(stops: [.init(color: Ink.coral.opacity(0.75), location: 0.77), .init(color: Ink.sun.opacity(0.28), location: 0.85), .init(color: .clear, location: 1)], center: .center, startRadius: 0, endRadius: r * 1.27)
                    }
                }
                .frame(maxHeight: 360).padding(.vertical, -6)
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
                    Text(site.summary).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    Text(site.tradeoff).font(.subheadline.weight(.bold)).foregroundStyle(Ink.sun).fixedSize(horizontal: false, vertical: true)
                    HStack { gauge("drop.fill", "Water", site.water / 1.4, Ink.sky); gauge("cube.fill", "Iron", site.iron / 1.6, Ink.coral); gauge("sun.max.fill", "Sun", (site.sunlight - 0.7) / 0.62, Ink.sun) }
                    Button { if game.canResume { confirm = true } else { game.begin(site) } } label: { Text("Land here").frame(maxWidth: .infinity) }.buttonStyle(Slab(ink: Ink.coral, size: 26))
                    if game.canResume { Button { game.resume() } label: { Text("Back to \(game.city.site.name), \(String(game.city.year))").frame(maxWidth: .infinity) }.buttonStyle(Slab(ink: Ink.cream, size: 18)) }
                }
                .padding(16).card(24)
                .layoutPriority(1)      // on a short screen the globe gives way, not the words
            }
            .padding(14).frame(maxWidth: 520)
        }
        .foregroundStyle(Ink.cream)
        .confirmationDialog("Landing here replaces your colony at \(game.city.site.name).", isPresented: $confirm, titleVisibility: .visible) {
            Button("Start a new colony", role: .destructive) { game.begin(site) }
        }
        .onAppear { planet.show(site, animated: false) }
        .onChange(of: pick) { planet.show(Site.all[pick]) }
    }

    private func arrow(_ icon: String, _ name: String, _ d: Int) -> some View {
        Button { pick = (pick + d + Site.all.count) % Site.all.count; Sound.play(.tap) } label: { Image(systemName: icon).font(.title3.bold()).frame(width: 44, height: 44).background(Ink.dusk, in: .circle) }
            .buttonStyle(.plain).accessibilityLabel(name)
    }

    private func gauge(_ icon: String, _ name: String, _ v: Double, _ ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) { Label(name, systemImage: icon).font(.label(12)).foregroundStyle(ink); Bar(value: v, ink: ink, height: 6) }
    }
}
