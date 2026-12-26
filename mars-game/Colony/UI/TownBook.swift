import SwiftUI

/// A little screen print of the settlement. More towers appear as the town grows.
struct Skyline: View {
    let population: Int
    let siteID: String
    let places: Set<Landmark>

    var body: some View {
        Canvas { g, z in
            let w = z.width, h = z.height
            let dust = Ground.palette(siteID)
            var dice = Dice(state: 1121)
            func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color) {
                let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
                g.fill(Path(ellipseIn: rect), with: .color(color))
            }
            for _ in 0..<45 {
                dot(.random(in: 0...w, using: &dice), .random(in: 0...h * 0.55, using: &dice),
                    .random(in: 0.35...1.1, using: &dice), Ink.cream.opacity(0.7))
            }
            dot(w * 0.72, h * 0.61, h * 0.38, Ink.sun.opacity(0.12))
            dot(w * 0.72, h * 0.61, h * 0.32, Ink.sun)
            for n in 0...2 {
                var ridge = Path()
                ridge.move(to: CGPoint(x: 0, y: h))
                for k in 0...24 {
                    let x = CGFloat(k) / 24
                    let rise = sin(8 * x + CGFloat(n) * 2) * 0.1 + CGFloat.random(in: -0.04...0.04, using: &dice)
                    ridge.addLine(to: CGPoint(x: x * w, y: h * (0.60 + CGFloat(n) * 0.13 + rise)))
                }
                ridge.addLine(to: CGPoint(x: w, y: h))
                ridge.closeSubpath()
                g.fill(ridge, with: .color([Ink.coral, Color(rgb: 0x903F61), Ink.night][n]))
                if n < 2 { g.fill(ridge, with: .color(Color(rgb: dust[n == 0 ? 1 : 3]).opacity(0.36))) }
            }
            func line(_ x: CGFloat, _ y: CGFloat, _ dx: CGFloat, _ dy: CGFloat, _ color: Color, _ width: CGFloat = 1) {
                var path = Path()
                path.move(to: CGPoint(x: x, y: y))
                path.addLine(to: CGPoint(x: x + dx, y: y + dy))
                g.stroke(path, with: .color(color), lineWidth: width)
            }
            func block(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color, _ radius: CGFloat = 0) {
                let rect = CGRect(x: x, y: y, width: width, height: height)
                g.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
            }
            let base = h * 0.88, slate = Color(rgb: 0x373263)
            // Keep the same lots as the settlement grows and leave the setting sun visible.
            let towers: [(x: CGFloat, height: CGFloat, width: CGFloat, opens: Int)] = [
                (0.41, 0.19, 0.10, 10), (0.47, 0.34, 0.083, 1200), (0.55, 0.55, 0.106, 20000),
                (0.604, 0.38, 0.064, 10000), (0.65, 0.22, 0.11, 100), (0.79, 0.29, 0.07, 5000),
                (0.855, 0.43, 0.096, 500000), (0.91, 0.26, 0.094, 1000), (0.96, 0.15, 0.08, 60)
            ]
            for (i, tower) in towers.enumerated() where population >= tower.opens {
                let x = tower.x * w, r = h * tower.width / 2, roof = base - tower.height * h
                if i == 2 || i == 6 {
                    line(x, roof, 0, -h * 0.107, Ink.night, 1.4)
                    dot(x, roof - h * 0.107, 1.4, Ink.coral)
                    block(x - r * 0.64, roof - 3, r * 1.28, 6, slate, 1.5)
                }
                block(x - r, roof, 2 * r, base - roof + 2, Ink.night, r * 0.72)
                block(x, roof + 1, r - 1, base - roof, slate, r * 0.4)
                line(x - r, roof + 4, r * 2, 0, i % 3 == 0 ? Ink.teal : Ink.coral, 1.6)
                for y in stride(from: roof + 8, to: base - 1, by: 4) {
                    if i % 2 == 0 { line(x - r * 0.71, y, 1.42 * r, 0, Ink.sun) }
                    else {
                        dot(x - r * 0.42, y, 0.85, Ink.cream)
                        dot(x + r * 0.42, y, 0.85, Ink.sun)
                    }
                }
            }
            func garden(_ fraction: CGFloat, _ r: CGFloat) {
                let x = fraction * w, foot = base - 3
                let dome = CGRect(x: x - r, y: foot - r, width: r * 2, height: r * 2)
                g.drawLayer { c in
                    c.clip(to: Path(CGRect(x: dome.minX, y: dome.minY, width: r * 2, height: r)))
                    c.fill(Path(ellipseIn: dome), with: .linearGradient(Gradient(colors: [Ink.teal, slate]),
                          startPoint: CGPoint(x: x, y: foot - r), endPoint: CGPoint(x: x, y: foot)))
                    for scale in [CGFloat(0), 0.47, 0.79] {
                        c.stroke(Path(ellipseIn: dome.insetBy(dx: r * scale, dy: 0)), with: .color(Ink.cream.opacity(0.8)), lineWidth: 0.85)
                    }
                }
                line(x - r * 0.88, foot - r * 0.45, r * 1.76, 0, Ink.cream.opacity(0.68), 0.75)
                block(x - r - 1, foot, 2 * r + 2, 5, Ink.night)
            }
            if places.contains(.grove) { garden(0.36, h * 0.15) }
            else if population > 0 { garden(0.36, h * 0.088) }
            if places.contains(.carousel) {
                let r = min(w * 0.055, h * 0.15), x = w * 0.72, y = base - r - 4
                line(x, y, -r * 0.45, r + 4, Ink.night, 2.5)
                line(x, y, r * 0.45, r + 4, Ink.night, 2.5)
                let wheel = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
                g.stroke(Path(ellipseIn: wheel), with: .color(Ink.night), lineWidth: 2)
                for k in 0..<10 {
                    let a = CGFloat(k) * .pi / 5, dx = cos(a) * r, dy = sin(a) * r
                    line(x, y, dx, dy, Ink.night, 0.8)
                    dot(x + dx, y + dy, 1.8, k.isMultiple(of: 2) ? Ink.cream : Ink.teal)
                }
                dot(x, y, 2, Ink.sun)
            } else if population >= 100 { garden(0.72, h * 0.15) }
            if places.contains(.observatory) {
                let x = w * 0.94, y = base - h * 0.33
                block(x - 6, y, 12, base - y, Ink.night)
                dot(x, y, 6, Ink.cream)
                line(x, y, -7, -8, Ink.night, 4)
                dot(x - 7, y - 8, 1.5, Ink.sky)
                line(x - 5, y + 7, 10, 0, Ink.sun, 1.8)
            }
            if population >= 20000 {
                // Evening express on a viaduct.
                for k in 0..<7 {
                    let t = CGFloat(k) / 7
                    line(w * (0.45 + 0.55 * t), base, 0, -4 - 9 * t, Ink.night, 2)
                }
                line(w * 0.45, base - 4, w * 0.55, -9, Ink.night, 3)
                line(w * 0.45, base - 4, w * 0.55, -9, Ink.teal, 0.8)
                for k in 0..<3 {
                    let x = w * 0.55 + CGFloat(k) * 10, y = base - 9 - (x / w - 0.45) * 9 / 0.55
                    block(x, y, 9.5, 3.6, Ink.cream, 1.6)
                    block(x + 1.4, y + 1, 6.7, 1.3, Ink.coral)
                }
            }
            for k in 0..<3 {
                let x = w * 0.028 + CGFloat(k) * h * 0.101
                line(x + 3, base - 4, 0, 4, Ink.cream, 0.8)
                line(x, base - 5, h * 0.084, -2, Ink.sky, 2.6)
            }
            let rocket = CGRect(x: w * 0.2, y: h * 0.22, width: h * 0.22, height: h * 0.66)
            g.fill(ShipShape().path(in: rocket), with: .color(Ink.cream))
            dot(rocket.midX, h * 0.41, h * 0.033, Ink.deep)
            if places.contains(.lookout) {
                let x = w * 0.15
                line(x, base, 0, -h * 0.22, Ink.night, 3)
                block(x - 8, base - h * 0.24, 16, 5, Ink.night, 2)
                line(x - 6, base - h * 0.24 + 2, 12, 0, Ink.sun, 1.5)
                line(x, base - h * 0.24, 0, -8, Ink.cream)
                line(x, base - h * 0.24 - 7, 6, 0, Ink.coral, 3)
            }
            if places.contains(.kitchen) {
                for k in 0..<3 {
                    let x = w * 0.41 + CGFloat(k) * 8
                    block(x, base - 9, 7, 10, slate)
                    block(x - 1, base - 11, 9, 4, k == 1 ? Ink.coral : Ink.cream, 2)
                    line(x + 1, base - 5, 5, 0, Ink.sun, 2)
                }
            }
            if places.contains(.beacon) {
                // The blue thread from the first landing, now visible across town.
                let x = w * 0.08
                for side in [CGFloat(-1), 1] {
                    var ribbon = Path()
                    for k in 0...32 {
                        let t = CGFloat(k) / 32
                        let p = CGPoint(x: x + side * 5 * sin(3 * .pi * t), y: base - t * h * 0.51)
                        if k == 0 { ribbon.move(to: p) } else { ribbon.addLine(to: p) }
                    }
                    g.stroke(ribbon, with: .color(side < 0 ? Ink.sky : Color(rgb: 0x94E5FF)), lineWidth: 2.4)
                }
                dot(x, base - h * 0.51, 2.5, Ink.cream)
            }
            g.fill(Path(CGRect(x: 0, y: h * 0.87, width: w, height: h * 0.13)), with: .color(Ink.night))
            for i in 0..<12 { dot((CGFloat(i) + 0.5) * w / 12, h * 0.91, 1.3, Ink.sun) }
        }
        .background(LinearGradient(colors: [Ink.night, Color(rgb: 0x674299), Color(rgb: 0xFF9265)], startPoint: .top, endPoint: .bottom))
        .clipShape(.rect(cornerRadius: 15))
        .accessibilityHidden(true)
    }
}

struct TownBook: View {
    let game: Game
    @State private var memories = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let c = game.city
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading) {
                    Text(c.site.name).font(.poster(32)).textCase(.uppercase)
                    Text("\(String(c.year))   /   \(c.population.formatted()) residents").font(.label(14)).foregroundStyle(Ink.sun)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").frame(width: 44, height: 44).background(Ink.dusk, in: .circle)
                }.accessibilityLabel("Close")
            }
            .padding()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    Skyline(population: c.population, siteID: c.siteID, places: Set(c.tiles.compactMap { $0?.landmark }))
                        .frame(height: 134)
                    Picker("Town book", selection: $memories) {
                        Text("Landmarks").tag(false)
                        Text("Stories").tag(true)
                    }.pickerStyle(.segmented)
                    if memories {
                        ForEach(Story.timeline.filter { c.seen.contains($0.id) }, id: \.id) { entry in
                            page(entry.title, entry.body, chapter: entry.id)
                        }
                        ForEach(Landmark.allCases.filter { c.seen.contains("place-\($0.rawValue)") }) { place in
                            page(place.plan.name, place.plan.memory)
                        }
                        ForEach(c.beyond) { b in page(b.name, b.sendoff) }
                    } else {
                        Text("Corridor beside both · Corners count · +2 morale target")
                            .font(.subheadline).lineSpacing(2)
                        ForEach(Landmark.allCases) { place in project(place, in: c) }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 22)
            }
        }
        .frame(maxWidth: 580)
        .frame(maxWidth: .infinity)
        .foregroundStyle(Ink.cream).background(Ink.deep)
    }

    private func project(_ place: Landmark, in c: City) -> some View {
        let p = place.plan, site = c.location(of: place)
        let unlocked = c.population >= p.residents
        let ready = unlocked && c.materials >= Double(p.cost)
        let fits = ready && game.sites[place] != nil
        let ink = site != nil ? Ink.teal : fits ? Ink.sun : Ink.violet
        return VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 12) {
                Image(systemName: p.symbol).font(.title2).frame(width: 48, height: 48)
                    .foregroundStyle(Ink.deep).background(ink, in: .circle)
                VStack(alignment: .leading, spacing: 3) {
                    Text(p.name).font(.poster(24)).textCase(.uppercase)
                    Text(p.recipe).font(.subheadline.weight(.semibold)).foregroundStyle(ink)
                }
            }
            if let i = site {
                Text(c.tiles[i]?.online == true ? p.memory : "Reconnect to reopen.")
                    .font(.system(.subheadline, design: .serif)).lineSpacing(3)
            }
            if site != nil || fits {
                Button {
                    game.visit(place)
                    dismiss()
                } label: {
                    Text(site == nil ? "Choose a site · \(p.cost.short) materials" : "Visit").frame(maxWidth: .infinity)
                }.buttonStyle(Slab(ink: ink))
            } else {
                Label(!unlocked ? (p.residents == 1 ? "1 resident" : "\(p.residents.formatted()) residents") :
                        !ready ? "Needs \(p.cost.formatted()) materials" : "Needs a junction · \(p.cost.short) materials",
                      systemImage: unlocked ? "hammer.fill" : "lock.fill")
                    .font(.footnote).opacity(0.85)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).card()
    }

    private func page(_ title: String, _ body: String, chapter: String = "") -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ChapterArt(chapter: chapter).clipShape(.rect(cornerRadius: 12))
            Text(title).font(.poster(25)).foregroundStyle(Ink.sun)
            Text(body).font(.system(.body, design: .serif)).lineSpacing(4)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(16).card()
    }
}

/// Pause the simulation and frame a view. Restore the actual sun when play resumes.
struct ScenicView: View {
    let game: Game
    @State private var original = 0.0
    #if DEBUG
    @State private var hidden = CommandLine.arguments.contains("-scenic")
    #else
    @State private var hidden = false
    #endif

    var body: some View {
        VStack {
            HStack {
                if !hidden {
                    Button("Done") { game.sightseeing = false }
                        .frame(minWidth: 56, minHeight: 48)
                    Spacer()
                    Text(game.city.site.name).font(.poster(21)).textCase(.uppercase)
                }
                Spacer()
                // Keep the toggle in the same place in both modes. Its whole
                // frame receives touches, including the space around the eye.
                Button { hidden.toggle() } label: {
                    Image(systemName: hidden ? "eye" : "eye.slash")
                        .font(.headline).frame(width: 52, height: 52)
                        .background(Ink.deep.opacity(hidden ? 0.42 : 0.01), in: .circle)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(hidden ? "Show controls" : "Hide controls")
            }
            .padding(.leading, 10)
            .background(hidden ? .clear : Ink.night.opacity(0.92), in: .rect(cornerRadius: 24))
            Spacer()
            if !hidden {
                HStack(spacing: 8) {
                    light("Noon", "sun.max.fill", 0)
                    light("Dusk", "sunset.fill", 0.24)
                    light("Night", "moon.stars.fill", 0.5)
                    light("Dawn", "sunrise.fill", 0.78)
                }.padding(8).card()
            }
        }
        .buttonStyle(.plain).padding(12).frame(maxWidth: 460)
        .onAppear { original = game.view.hour }
        .onDisappear { game.view.hour = original }
    }

    private func light(_ label: String, _ icon: String, _ hour: Double) -> some View {
        Button { game.view.hour = hour } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).foregroundStyle(Ink.sun)
                Text(label).font(.label(13))
            }.frame(maxWidth: .infinity, minHeight: 46)
        }.accessibilityLabel(label)
    }
}
