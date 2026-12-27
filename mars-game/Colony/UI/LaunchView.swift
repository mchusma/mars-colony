import SwiftUI

/// Sun, Earth and Mars where they stand, and the path between them.
/// Earth goes around in 12 months and Mars in 22.6, so the planets line up about every 26 months.
struct Orbits: View {
    var months: Double          // since the window opened; negative before it
    var number: Int
    var flight: Double?         // 0 at Earth, 1 at Mars

    var body: some View {
        Canvas { g, z in
            let mid = CGPoint(x: z.width / 2, y: z.height / 2), au = min(z.width, z.height) / 2 / 1.66
            func at(_ r: Double, _ a: Double) -> CGPoint { CGPoint(x: mid.x + cos(a) * r * au, y: mid.y - sin(a) * r * au) }
            func ring(_ r: Double, _ c: Color) { g.stroke(Path(ellipseIn: CGRect(x: mid.x - r * au, y: mid.y - r * au, width: 2 * r * au, height: 2 * r * au)), with: .color(c.opacity(0.35)), lineWidth: 1.5) }
            func dot(_ p: CGPoint, _ r: Double, _ c: Color) { g.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)), with: .color(c)) }
            var d = Dice(state: 5)
            for _ in 0..<70 { dot(CGPoint(x: .random(in: 0...z.width, using: &d), y: .random(in: 0...z.height, using: &d)), .random(in: 0.4...1.2, using: &d), Ink.cream.opacity(0.5)) }
            ring(1, Ink.sky); ring(1.524, Ink.coral)
            let start = 2.6 + Double(number) * 1.05, sweep = 135.0 * .pi / 180, marsYear = 22.57, transit = 6.0
            let earth = start + months / 12 * 2 * .pi
            let mars = start + sweep + (months - transit) / marsYear * 2 * .pi
            // A quick transfer: leaves along Earth's motion and climbs to where Mars will be.
            func way(_ t: Double) -> CGPoint { at(1 + 0.524 * (0.35 * t + 0.65 * t * t * (3 - 2 * t)), start + sweep * t) }
            var path = Path(); path.move(to: way(0))
            for k in 1...40 { path.addLine(to: way(Double(k) / 40)) }
            g.stroke(path, with: .color(Ink.sun), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [2, 7]))
            let meet = way(1)
            g.stroke(Path(ellipseIn: CGRect(x: meet.x - 9, y: meet.y - 9, width: 18, height: 18)), with: .color(Ink.coral), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
            for k in (1...4).reversed() { dot(mid, 8 + Double(k) * 5, Ink.sun.opacity(0.10)) }
            dot(mid, 10, Ink.sun)
            dot(at(1, earth), 8, Ink.sky); dot(at(1.524, mars), 7, Ink.coral)
            if let f = flight { dot(way(f), 8, Ink.sun.opacity(0.35)); dot(way(f), 4, Ink.cream) }
        }
        .accessibilityLabel("Earth and Mars are lined up for launch")
    }
}

/// The big decision: what flies. Everything else in the game keeps moving; this waits for you.
struct LaunchView: View {
    let game: Game
    @State private var special: Special?
    @State private var count: Int?
    @State private var climb = 0.0
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let c = game.city, m = c.manifest, cargo = game.report.cargo, mission = Mission(number: c.flights + 1)
        ZStack {
            LinearGradient(colors: [Ink.deep, Ink.night, Color(rgb: 0x4B2A78), Color(rgb: 0xB9476B)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Launch · \(String(c.year))").font(.label(13)).textCase(.uppercase).tracking(1.4).foregroundStyle(Ink.sun)
                            Text(mission.name).font(.poster(50)).textCase(.uppercase).lineLimit(2).minimumScaleFactor(0.6)
                            Text("\(Int(game.report.landings).formatted()) × \(c.starship.rawValue) · \(Int(game.report.tonnes).short) tonnes").font(.subheadline.weight(.semibold)).opacity(0.85)
                        }
                        Spacer(minLength: 4)
                        Patch(mission: mission, symbol: special?.symbol, size: 112)
                    }
                    Orbits(months: climb * 6, number: c.flights, flight: climb).frame(height: 168)
                    manifest(m, cargo)
                    ForEach(c.offers) { o in offer(o) }
                }
                .padding(18)
                .frame(maxWidth: 560)
            }
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaInset(edge: .bottom) {
                Button { go() } label: { Text(count.map { $0 > 0 ? "\($0)" : "Liftoff" } ?? (special == nil && !c.offers.isEmpty ? "Pick a special load" : "Launch")).frame(maxWidth: .infinity) }
                    .buttonStyle(Slab(ink: Ink.coral, size: 28))
                    .disabled(count != nil || (special == nil && !c.offers.isEmpty))
                    .padding(.horizontal, 18).padding(.top, 26).padding(.bottom, 8).frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    // The cards fade out before they reach the button.
                    .background { LinearGradient(stops: [.init(color: Color(rgb: 0xA8436C).opacity(0), location: 0), .init(color: Color(rgb: 0xA8436C), location: 0.3), .init(color: Color(rgb: 0xB9476B), location: 1)], startPoint: .top, endPoint: .bottom).ignoresSafeArea() }
            }
            .disabled(count != nil)
            if count != nil { liftoff }
        }
        .foregroundStyle(Ink.cream)
        .onAppear { loadSensibly() }
    }

    /// Nobody flies before the first crew year, so no hold is set aside for them until then.
    private func loadSensibly() {
        let c = game.city, m = c.manifest
        if !c.crewCanFly { game.setManifest(Manifest(settlers: 0, materials: m.settlers > 0 ? 0.8 : m.materials)) }
        else if c.arrivals == 0, m.settlers == 0 { game.setManifest(Manifest()) }
    }

    private func manifest(_ m: Manifest, _ cargo: Double) -> some View {
        let c = game.city, beds = max(0, game.report.housing - c.population), crewed = c.crewCanFly
        let load = Delivery(cargo: cargo, manifest: m, special: special, beds: beds, crew: crewed && c.morale >= 40)
        let months = load.runway(in: c, using: game.report)
        return VStack(spacing: 10) {
            GeometryReader { g in
                HStack(spacing: 3) {
                    ForEach([(m.settlers, Ink.coral), (m.materials, Ink.sun), (m.supplies, Ink.teal)].filter { $0.0 > 0.001 }, id: \.1) { v, ink in
                        RoundedRectangle(cornerRadius: 5).fill(ink).frame(width: max(0, (g.size.width - 6) * v))
                    }
                }
            }
            .frame(height: 18).animation(.easeOut(duration: 0.15), value: m)
            if crewed {
                slider("figure.2", "Settlers", "\(load.seats.formatted()) seats, \(beds.formatted()) free beds", m.settlers, Ink.coral) {
                    game.setManifest(Manifest(settlers: $0, materials: min(m.materials, 1 - $0)))
                }
            } else {
                HStack { Label("Settlers", systemImage: "figure.2").foregroundStyle(Ink.coral); Spacer(); Text("Crew from \(String(City.firstCrewYear))").opacity(0.85) }.font(.subheadline.weight(.semibold))
            }
            slider("shippingbox.fill", "Materials", "+\(Int(load.materials).short)", m.materials, Ink.sun) {
                game.setManifest(Manifest(settlers: min(m.settlers, 1 - $0), materials: $0))
            }
            HStack {
                Label("Supplies", systemImage: "cross.vial.fill").foregroundStyle(Ink.teal)
                Spacer()
                Text(months.map { "≈ \($0.short) mo" } ?? (c.population + load.people == 0 ? "+\(Int(load.supplies).short)" : "Self-sufficient"))
                    .foregroundStyle((months ?? City.window) < City.window ? Ink.sun : Ink.cream)
            }
            .font(.subheadline.weight(.semibold))
            if crewed && load.seats > 0 && c.morale < 40 {
                Text("Crew needs 40 morale at landing.").font(.caption).foregroundStyle(Ink.sun)
            } else if crewed && load.seats > beds {
                Text("Spare seats carry supplies.").font(.caption).foregroundStyle(Ink.sun)
            } else if let months, months < City.window {
                Text("Pack enough for 26 months.").font(.caption).foregroundStyle(Ink.sun)
            }
        }
        .padding(14).card()
    }

    private func slider(_ icon: String, _ name: String, _ note: String, _ v: Double, _ ink: Color, set: @escaping (Double) -> Void) -> some View {
        VStack(spacing: 2) {
            HStack { Label(name, systemImage: icon).foregroundStyle(ink); Spacer(); Text(note).opacity(0.85) }.font(.subheadline.weight(.semibold))
            Slider(value: Binding(get: { v }, set: set), in: 0...1, step: 0.05).tint(ink).accessibilityLabel(name)
        }
    }

    private func offer(_ o: Special) -> some View {
        let on = special == o
        return Button { special = o; Sound.play(.tap) } label: {
            HStack(spacing: 14) {
                Image(systemName: o.symbol).font(.title2).frame(width: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text(o.name).font(.poster(21))
                    Text(o.effect).font(.footnote).opacity(0.85)
                }
                Spacer()
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title3)
            }
            .padding(13)
            .foregroundStyle(on ? Ink.deep : Ink.cream)
            .card(15, on ? Ink.sun : Ink.night.opacity(0.75))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var liftoff: some View {
        GeometryReader { g in
            ZStack {
                Rectangle().fill(Ink.deep.opacity(0.55))
                if let n = count, n > 0 { Text("\(n)").font(.poster(210)).foregroundStyle(Ink.sun).id(n).transition(.scale(scale: 1.7).combined(with: .opacity)) }
                VStack(spacing: -6) {
                    ShipShape().fill(LinearGradient(colors: [.white, Color(rgb: 0x9AA3BC)], startPoint: .leading, endPoint: .trailing)).frame(width: 74, height: 190)
                    Ellipse().fill(LinearGradient(colors: [.white, Ink.sun, Ink.coral.opacity(0)], startPoint: .top, endPoint: .bottom)).frame(width: 40, height: count == 0 ? 210 : 30)
                }
                .position(x: g.size.width / 2, y: g.size.height * (0.86 - 1.5 * climb * climb))
            }
        }
        .ignoresSafeArea().allowsHitTesting(false)
    }

    private func go() {
        guard count == nil else { return }
        count = still ? 0 : 3
        Task {
            if !still {
                for n in [3, 2, 1] {
                    withAnimation(.spring(duration: 0.3)) { count = n }
                    Sound.play(.tick)
                    try? await Task.sleep(for: .milliseconds(560))
                }
            }
            withAnimation { count = 0 }
            Sound.play(.launch)
            withAnimation(.easeIn(duration: still ? 0.3 : 2)) { climb = 1 }
            try? await Task.sleep(for: .milliseconds(still ? 300 : 2000))
            game.launch(special)
        }
    }
}

/// After independence, the ships leave from Mars.
struct BeyondView: View {
    let game: Game
    let goal: Beyond

    var body: some View {
        let ready = game.city.materials >= goal.cost
        ZStack {
            LinearGradient(colors: [Ink.deep, Color(rgb: 0x1C2F6E), Color(rgb: 0x16606E)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            World(goal: goal).ignoresSafeArea()
            VStack(spacing: 16) {
                Spacer()
                Text("From Mars").font(.label(14)).textCase(.uppercase).tracking(1.6).foregroundStyle(Ink.sun)
                Text(goal.name).font(.poster(66)).textCase(.uppercase).minimumScaleFactor(0.5).lineLimit(1)
                HStack(spacing: 10) {
                    ForEach(Beyond.allCases) { b in
                        Circle().fill(game.city.beyond.contains(b) ? Ink.sun : b == goal ? Ink.coral : Ink.cream.opacity(0.2)).frame(width: b == goal ? 26 : 14)
                    }
                }
                Text(goal.pitch).font(.title3).multilineTextAlignment(.center).lineSpacing(4)
                Text("\(Int(goal.cost).short) materials. You have \(Int(game.city.materials).short).").font(.subheadline.weight(.semibold)).foregroundStyle(Ink.sun)
                Button { Sound.play(.launch); game.reachBeyond(true) } label: { Text("Send them").frame(maxWidth: .infinity) }.buttonStyle(Slab(ink: Ink.coral, size: 26)).disabled(!ready)
                Button { game.reachBeyond(false) } label: { Text("Skip").frame(maxWidth: .infinity) }.buttonStyle(Slab(ink: Ink.cream, size: 18))
            }
            .padding(26).frame(maxWidth: 480)
        }
        .foregroundStyle(Ink.cream)
    }
}

/// Where the ship is going, seen from close by.
private struct World: View {
    let goal: Beyond

    var body: some View {
        Canvas { context, size in
            draw(in: &context, size: size)
        }
        .accessibilityHidden(true)
    }

    private var palette: (Color, Color) {
        switch goal {
        case .phobos: (Color(rgb: 0xC9AE98), Color(rgb: 0x5B4A55))
        case .earth: (Color(rgb: 0x5AB4F5), Color(rgb: 0x173A8C))
        case .ceres: (Color(rgb: 0xC5CAD6), Color(rgb: 0x565D78))
        case .europa: (Color(rgb: 0xF4ECDD), Color(rgb: 0x8C93B8))
        case .titan: (Color(rgb: 0xFFC766), Color(rgb: 0xA8562B))
        case .stars: (Color(rgb: 0xFFD9A0), Color(rgb: 0xFF6250))
        }
    }

    private func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }

    private func draw(in g: inout GraphicsContext, size: CGSize) {
        var dice = Dice(state: 11)
        for _ in 0..<150 {
            let star = circle(.random(in: 0...size.width, using: &dice),
                              .random(in: 0...size.height, using: &dice),
                              .random(in: 0.4...1.5, using: &dice))
            let opacity = Double.random(in: 0.2...0.8, using: &dice)
            g.fill(star, with: .color(Ink.cream.opacity(opacity)))
        }

        let r = min(size.width * 0.36, size.height * 0.2)
        let x = size.width / 2, y = size.height * 0.27
        let (light, dark) = palette
        if goal != .phobos {
            let step: CGFloat = goal == .stars ? 0.13 : 0.035
            for k in 1...5 {
                g.fill(circle(x, y, r * (1 + CGFloat(k) * step)), with: .color(light.opacity(0.07)))
            }
        }
        let disc = outline(x: x, y: y, radius: r)
        g.drawLayer { c in
            c.clip(to: disc)
            let bounds = CGRect(x: x - r * 1.2, y: y - r * 1.2, width: r * 2.4, height: r * 2.4)
            let center = CGPoint(x: x - r * 0.4, y: y - r * 0.4)
            c.fill(Path(bounds), with: .radialGradient(Gradient(colors: [light, dark]), center: center,
                                                       startRadius: 0, endRadius: r * 1.75))
            surface(in: &c, x: x, y: y, radius: r, light: light, dice: &dice)
        }
        g.drawLayer { c in
            c.translateBy(x: x + r * 0.95, y: y + r * 0.95)
            c.rotate(by: .degrees(-40))
            c.fill(Path(ellipseIn: CGRect(x: -4, y: 30, width: 8, height: 54)), with: .linearGradient(Gradient(colors: [.white, Ink.sun, Ink.coral.opacity(0)]), startPoint: CGPoint(x: 0, y: 30), endPoint: CGPoint(x: 0, y: 84)))
            c.fill(ShipShape().path(in: CGRect(x: -13, y: -34, width: 26, height: 66)), with: .color(Ink.cream))
        }
    }

    private func outline(x: CGFloat, y: CGFloat, radius r: CGFloat) -> Path {
        guard goal == .phobos else { return circle(x, y, r) }
        // Phobos is too small for gravity to pull it into a sphere.
        var path = Path()
        for k in 0...60 {
            let a = CGFloat(k) / 60 * 2 * .pi
            let ridge = 0.09 * sin(2 * a + 0.6) + 0.035 * sin(5 * a)
            let q = r * (0.9 + ridge + 0.02 * sin(9 * a))
            let point = CGPoint(x: x + cos(a) * q * 1.08, y: y + sin(a) * q * 0.9)
            if k == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }

    private func surface(in c: inout GraphicsContext, x: CGFloat, y: CGFloat, radius r: CGFloat,
                         light: Color, dice: inout Dice) {
        func offset(_ range: ClosedRange<CGFloat>) -> CGFloat { .random(in: range, using: &dice) * r }
        switch goal {
        case .phobos, .ceres:
            for k in 0..<26 {
                let q = k == 0 ? r * 0.3 : offset(0.03...0.13)
                let a = x + offset(-0.9...0.9), b = y + offset(-0.9...0.9)
                c.fill(circle(a, b, q), with: .color(.black.opacity(0.2)))
                c.fill(circle(a + q * 0.12, b + q * 0.14, q * 0.86), with: .color(light.opacity(0.35)))
            }
            if goal == .ceres {
                let spots: [(CGFloat, CGFloat, CGFloat)] = [(0.1, -0.2, 0.05), (0.17, -0.16, 0.025), (0.04, -0.14, 0.02)]
                for (a, b, q) in spots { c.fill(circle(x + a * r, y + b * r, q * r), with: .color(.white)) }
            }
        case .earth:
            for _ in 0..<7 {
                let a = x + offset(-0.8...0.8), b = y + offset(-0.7...0.7)
                for _ in 0..<9 {
                    let land = circle(a + offset(-0.16...0.16), b + offset(-0.13...0.13), offset(0.05...0.13))
                    c.fill(land, with: .color(Color(rgb: 0x57B56A)))
                }
            }
            for _ in 0..<13 {
                let width = offset(0.25...0.7)
                let rect = CGRect(x: x + offset(-1...0.7), y: y + offset(-0.95...0.95), width: width, height: r * 0.05)
                c.fill(Path(roundedRect: rect, cornerRadius: r * 0.025), with: .color(.white.opacity(0.75)))
            }
        case .europa:
            for _ in 0..<24 {
                var path = Path()
                path.move(to: CGPoint(x: x + offset(-1...1), y: y - r))
                let end = CGPoint(x: x + offset(-1...1), y: y + r)
                path.addQuadCurve(to: end, control: CGPoint(x: x + offset(-1.6...1.6), y: y + offset(-0.5...0.5)))
                let color = Color(rgb: 0xB0603F).opacity(.random(in: 0.25...0.65, using: &dice))
                c.stroke(path, with: .color(color), lineWidth: .random(in: 0.8...2.6, using: &dice))
            }
        case .titan:
            for k in 0..<9 {
                let band = CGRect(x: x - r, y: y - r + CGFloat(k) * r * 0.23, width: 2 * r, height: r * 0.1)
                let color = k % 2 == 0 ? Color.white : Color(rgb: 0x8C3F1E)
                c.fill(Path(band), with: .color(color.opacity(0.1)))
            }
        case .stars: break
        }
    }
}
