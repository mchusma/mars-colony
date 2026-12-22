import SwiftUI

struct GameView: View {
    @Bindable var game: Game
    @State private var panel: Panel?

    enum Panel: String, Identifiable { case colony, tech; var id: String { rawValue } }

    var body: some View {
        ZStack {
            if game.onTitle { TitleView(game: game).transition(.opacity) } else { play }
        }
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.5), value: game.onTitle)
        .sensoryFeedback(.impact(weight: .light), trigger: game.builds)
        .sensoryFeedback(.success, trigger: game.city.goals.count)
        .sensoryFeedback(.impact(weight: .heavy), trigger: game.city.landed?.number)
    }

    private var play: some View {
        ZStack {
            CityMap(game: game, world: game.view).ignoresSafeArea()
            VStack(spacing: 7) {
                Header(game: game, panel: $panel)
                HStack(alignment: .top) { Goals(game: game); Spacer(minLength: 0) }
                Spacer()
                if let f = game.arrival { Arrival(fleet: f, note: game.arrivalNote).transition(.move(edge: .bottom).combined(with: .opacity)) }
                if game.city.canClosePort {
                    Button("Close the port to Earth") { game.closePort() }.buttonStyle(Slab(ink: Ink.coral, size: 22))
                }
                Text(game.toast ?? game.advice).font(.footnote.weight(.semibold)).multilineTextAlignment(.center)
                    .foregroundStyle(game.toast == nil ? Ink.cream : Ink.deep)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(game.toast == nil ? Ink.night.opacity(0.8) : Ink.sun, in: .capsule)
                if let i = game.selected { Inspector(game: game, tile: i) }
                else if case .build(let k) = game.tool { Blueprint(game: game, kind: k) }
                Toolbar(game: game)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: 760)
            if game.city.launchOpen {
                Group { if game.city.wonYear != nil, let b = game.city.nextBeyond { BeyondView(game: game, goal: b) } else { LaunchView(game: game) } }
                    .transition(.move(edge: .bottom))
            }
            if game.arrival == nil, let s = game.city.inbox.first { StoryCard(game: game, story: s).transition(.opacity) }
        }
        .foregroundStyle(Ink.cream)
        .animation(.easeOut(duration: 0.2), value: game.toast)
        .animation(.easeOut(duration: 0.25), value: game.arrival == nil ? game.city.inbox.first?.id : nil)
        .animation(.spring(duration: 0.5), value: game.city.launchOpen)
        .animation(.spring(duration: 0.5), value: game.arrival)
        .sheet(item: $panel) { p in
            switch p {
            case .tech: TechView(game: game)
            case .colony: ColonyPanel(game: game).presentationDetents([.medium, .large])
            }
        }
        .onChange(of: panel) { game.sheetOpen = panel != nil }
    }
}

private struct Header: View {
    let game: Game
    @Binding var panel: GameView.Panel?

    var body: some View {
        let c = game.city, learn = Tech.allCases.contains { c.checkLearn($0) == nil }
        VStack(spacing: 9) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: -4) {
                    Text(String(c.year)).font(.poster(42)).foregroundStyle(Ink.sun).contentTransition(.numericText())
                    Text("\(Calendar.current.shortMonthSymbols[c.monthOfYear]) · \(c.site.name)").font(.label(12)).textCase(.uppercase).tracking(0.6).opacity(0.75).lineLimit(1)
                }
                Spacer(minLength: 0)
                HStack(spacing: 2) {
                    ForEach(Speed.allCases, id: \.self) { s in
                        Button { game.speed = s; Sound.play(.tap) } label: {
                            Image(systemName: s.symbol).font(.system(size: 14, weight: .bold)).frame(width: 40, height: 40)
                                .background(game.speed == s ? Ink.sun : .clear, in: .circle).foregroundStyle(game.speed == s ? Ink.deep : Ink.cream)
                        }
                        .buttonStyle(.plain).accessibilityLabel(s.label).accessibilityAddTraits(game.speed == s ? .isSelected : [])
                    }
                }
                .padding(3).background(Ink.cream.opacity(0.09), in: .capsule)
            }
            HStack(spacing: 6) {
                stat("person.2.fill", c.population.short, "People", Ink.coral) { panel = .colony }
                stat("shippingbox.fill", Int(c.materials).short, "Materials", Ink.sun) { panel = .colony }
                stat("flask.fill", Int(c.knowledge).short, learn ? "Learn now" : "Knowledge", Ink.violet, alert: learn) { panel = .tech }
                stat("globe.europe.africa.fill", "\(Int(game.report.independence * 100))%", "Made here", Ink.teal) { panel = .colony }
            }
            window
        }
        .padding(12).card(20)
    }

    /// The rhythm of the game: when Earth can next launch, and where the ships are now.
    private var window: some View {
        let c = game.city
        let (text, v, ink): (String, Double, Color) =
            if c.wonYear != nil { ("Mars stands on its own", 1, Ink.teal) }
            else if let q = c.quiet { ("Port closed. \(City.window - q) months to go", Double(q) / Double(City.window), Ink.coral) }
            else if let f = c.fleet { ("\(Mission(number: f.number).name) lands in \(c.monthsToShip) mo", 1 - Double(c.monthsToShip) / Double(City.transit), Ink.coral) }
            else { ("Next launch window in \(c.monthsToLaunch) mo", 1 - Double(c.monthsToLaunch) / Double(City.window - City.transit), Ink.sky) }
        return VStack(spacing: 4) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Bar(value: v, ink: ink, height: 6).padding(.top, 5)
                    ShipShape().fill(Ink.cream).frame(width: 9, height: 20).rotationEffect(.degrees(90)).offset(x: max(0, (g.size.width - 16) * min(1, v)))
                }
            }
            .frame(height: 16)
            Text(text).font(.label(12)).textCase(.uppercase).tracking(0.5).foregroundStyle(ink).frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(text)
    }

    private func stat(_ icon: String, _ value: String, _ name: String, _ ink: Color, alert: Bool = false, action: @escaping () -> Void) -> some View {
        Button { Sound.play(.tap); action() } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) { Image(systemName: icon).font(.system(size: 12)).foregroundStyle(alert ? Ink.deep : ink); Text(value).font(.poster(21)).monospacedDigit() }
                Text(name).font(.label(10)).opacity(0.75)
            }
            .lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 9)
            .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
            .foregroundStyle(alert ? Ink.deep : Ink.cream)
            .background(alert ? Ink.sun : ink.opacity(0.17), in: .rect(cornerRadius: 11))
        }
        .buttonStyle(.plain)
    }
}

private struct Goals: View {
    let game: Game
    @State private var open = false

    var body: some View {
        let goals = game.city.openGoals
        if !goals.isEmpty {
            Button { withAnimation(.spring(duration: 0.3)) { open.toggle() } } label: {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(open ? goals : Array(goals.prefix(1))) { g in
                        HStack(spacing: 8) {
                            ZStack {
                                Circle().stroke(Ink.cream.opacity(0.2), lineWidth: 3)
                                Circle().trim(from: 0, to: min(1, g.progress(game.city, game.report))).stroke(Ink.leaf, style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90))
                            }
                            .frame(width: 16, height: 16)
                            Text(g.text).font(.system(size: 13, weight: .semibold))
                            if g.reward > 0 { Text("+\(g.reward)").font(.label(12)).foregroundStyle(Ink.violet) }
                        }
                    }
                }
                .padding(.horizontal, 12).frame(minHeight: 36).padding(.vertical, open ? 8 : 0).card(18, Ink.night.opacity(0.8))
            }
            .buttonStyle(.plain).accessibilityHint(open ? "Shows one goal" : "Shows all goals")
        }
    }
}

private struct Arrival: View {
    let fleet: Fleet
    let note: String
    var body: some View {
        HStack(spacing: 14) {
            Patch(mission: Mission(number: fleet.number), symbol: fleet.special?.symbol, size: 74)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(Mission(number: fleet.number).name) is down").font(.poster(26)).textCase(.uppercase).lineLimit(1).minimumScaleFactor(0.6)
                Text(note).font(.subheadline.weight(.semibold)).opacity(0.9)
            }
            Spacer(minLength: 0)
        }
        .padding(11).card(20)
    }
}

private struct Toolbar: View {
    let game: Game

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 5) {
                item("hand.draw.fill", "Look", nil, .look, Ink.cream)
                item("arrow.up.square.fill", "Grow", nil, .upgrade, Ink.leaf)
                item("trash.fill", "Clear", nil, .demolish, Ink.coral)
                Rectangle().fill(Ink.cream.opacity(0.15)).frame(width: 1, height: 44).padding(.horizontal, 3)
                ForEach(Kind.allCases, id: \.self) { k in
                    let locked = k.tech.map { !game.city.known.contains($0) } ?? false
                    let price = game.city.freeBuilds > 0 && k != .corridor ? 0 : game.city.price(k, at: City.size / 2 * City.size + City.size / 2)
                    item(k.symbol, k.name, locked ? "🔒" : price == 0 ? "Free" : "\(price)", .build(k), k.ink)
                        .saturation(locked ? 0 : 1).opacity(locked ? 0.45 : Double(price) > game.city.materials ? 0.6 : 1)
                }
            }
            .padding(8)
        }
        .scrollIndicators(.hidden).card(20)
    }

    private func item(_ icon: String, _ name: String, _ note: String?, _ tool: Tool, _ ink: Color) -> some View {
        let on = game.tool == tool
        return Button { game.tool = on ? .look : tool; Sound.play(.tap) } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundStyle(Ink.deep).frame(width: 40, height: 34)
                    .background(ink, in: .rect(cornerRadius: 10))
                Text(name).font(.label(11))
                Text(note ?? " ").font(.label(11)).opacity(0.7)
            }
            .frame(minWidth: 58, minHeight: 68)
            .background(on ? Ink.cream.opacity(0.18) : .clear, in: .rect(cornerRadius: 13))
            .overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(on ? ink : .clear, lineWidth: 2) }
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// What the tool in hand will build.
private struct Blueprint: View {
    let game: Game
    let kind: Kind
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: kind.symbol).font(.title2).foregroundStyle(kind.ink).frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(kind.name).font(.poster(21)).textCase(.uppercase)
                Text(kind.tech.flatMap { game.city.known.contains($0) ? nil : "First learn: \($0.info.name)." } ?? kind.blurb).font(.caption).opacity(0.9)
                if let f = kind.friend { Label("Works 15% better beside \(f.withArticle)", systemImage: "link").font(.caption.weight(.bold)).foregroundStyle(Ink.sun) }
            }
            Spacer(minLength: 0)
        }
        .padding(12).card(16)
    }
}

private struct Inspector: View {
    let game: Game
    let tile: Int

    var body: some View {
        let city = game.city
        HStack(spacing: 12) {
            if let b = city.tiles[tile] {
                Image(systemName: b.kind.symbol).font(.title2).foregroundStyle(b.kind.ink).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(b.kind == .corridor ? b.kind.name : "\(Tier.names[b.tier]) \(b.kind.name)").font(.poster(21)).textCase(.uppercase).lineLimit(1).minimumScaleFactor(0.6)
                    Text(b.online ? effect(b) : "Not connected to a landing pad").font(.caption).opacity(0.9)
                    let bonus = city.neighborly(b.kind, at: tile)
                    if bonus > 1, let f = b.kind.friend { Label("+\(Int(((bonus - 1) * 100).rounded()))% beside \(f.withArticle)", systemImage: "link").font(.caption.weight(.bold)).foregroundStyle(Ink.sun) }
                }
                Spacer(minLength: 0)
                if let cost = city.upgradePrice(b) {
                    let need = Tier.population[b.tier + 1], t = Tier.tech[b.tier + 1], locked = t.map { !city.known.contains($0) } ?? false
                    Button(city.population < need ? "\(need.short) people" : locked ? t!.info.name : "Grow · \(cost.short)") { game.upgradeSelected() }
                        .buttonStyle(Slab(ink: Ink.leaf, size: 16)).disabled(city.checkUpgrade(at: tile) != nil)
                }
            } else {
                Text(ground(city.terrain[tile])).font(.subheadline.weight(.medium))
                Spacer()
            }
        }
        .padding(12).card(16)
    }

    private func ground(_ t: Terrain) -> String {
        let s = game.city.site
        return switch t {
        case .plain: "Open ground. Anything can go here."
        case .rock: "Rock. Only a corridor can tunnel through, for \(game.city.price(.corridor, at: tile)) materials."
        case .ice: "\(s.waterGround.capitalized). Good for a well."
        case .ore: "\(s.oreGround.capitalized). Good for a refinery."
        }
    }

    private func effect(_ b: Building) -> String {
        let c = game.city, out = c.output(b) * c.neighborly(b.kind, at: tile), n = Int(out).formatted()
        let made: String? = switch b.kind {
        case .corridor: "Carries people, power and air"
        case .habitat: "Homes for \(n)"
        case .pad: Int(out) == 1 ? "1 Starship each window" : "\(n) Starships each window"
        case .refinery: "\(n) materials a month"
        case .solar, .reactor: nil
        case .lab: "\((Tier.research[b.tier] * c.neighborly(.lab, at: tile)).formatted(.number.precision(.fractionLength(0...1)))) knowledge a month"
        case .commons: "Evenings out for \(n)"
        default: b.kind.good.map { "\($0.name) for \(n)" }
        }
        let power = b.power == 0 ? nil : b.power > 0 ? "makes \(Int(c.powerMade(b)).formatted()) power" : "uses \(Int(-b.power).formatted()) power"
        return [made, power].compactMap { $0 }.joined(separator: " · ")
    }
}

private struct StoryCard: View {
    let game: Game
    let story: Story

    var body: some View {
        ZStack {
            Ink.deep.opacity(0.6).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                Text(String(game.city.year)).font(.label(15)).tracking(2).foregroundStyle(Ink.sun)
                Text(story.title).font(.poster(46)).textCase(.uppercase).minimumScaleFactor(0.6)
                Rectangle().fill(Ink.coral).frame(width: 60, height: 5)
                Text(story.body).font(.system(.body, design: .serif)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                if story.choices.isEmpty { choice("Continue", nil, Ink.sun) }
                else { ForEach(Array(story.choices.enumerated()), id: \.offset) { k, c in choice(c.label, c, k == 0 ? Ink.sun : Ink.sky) } }
            }
            .padding(24)
            .background(LinearGradient(colors: [Ink.night, Color(rgb: 0x4B2A78)], startPoint: .top, endPoint: .bottom), in: .rect(cornerRadius: 26))
            .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Ink.cream.opacity(0.2), lineWidth: 1.5) }
            .frame(maxWidth: 440).padding(18)
        }
        .accessibilityAddTraits(.isModal)
    }

    private func choice(_ label: String, _ c: Story.Choice?, _ ink: Color) -> some View {
        Button { game.dismissStory(c) } label: { Text(label).frame(maxWidth: .infinity) }.buttonStyle(Slab(ink: ink))
    }
}

private struct ColonyPanel: View {
    let game: Game
    @State private var confirm = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let c = game.city, r = game.report
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Made on Mars").font(.poster(34)).textCase(.uppercase)
                Text("To win, reach \(City.goal.formatted()) people with every bar full, then close the port and last \(City.window) months.").font(.subheadline).opacity(0.85)
                VStack(spacing: 11) {
                    ForEach(Good.allCases, id: \.self) { g in meter(g.name, r.coverage[g] ?? 0) }
                    meter("Power", r.powerUsed == 0 ? 1 : r.powerMade / r.powerUsed)
                }
                .padding(14).card()
                VStack(spacing: 9) {
                    row("People", "\(c.population.formatted()) in \(r.housing.formatted()) beds")
                    row("Arrived from Earth", c.arrivals.formatted()); row("Born on Mars", c.births.formatted())
                    meter("Morale", c.morale / 100); meter("Evenings out", r.morale)
                }
                .padding(14).card()
                VStack(spacing: 9) {
                    row("Materials each month", "+\(Int(r.materials).formatted())")
                    let need = c.monthlyImports(r)
                    row("Earth supplies last", need < 1 ? "Not needed" : "\(Int(c.supplies / need).formatted()) months")
                    row("The fleet", "\(Int(r.landings).formatted()) × \(c.starship.rawValue)"); row("Payload", "\(Int(r.tonnes).formatted()) tonnes a window")
                    if let n = Starship.allCases.first(where: { $0.firstYear > c.year }) { row(n.rawValue, "Arrives \(String(n.firstYear))") }
                }
                .padding(14).card()
                Toggle("Sound", isOn: Binding(get: { !game.muted }, set: { game.muted = !$0 })).tint(Ink.teal).padding(14).card()
                Button { confirm = true } label: { Text("Choose a new site").frame(maxWidth: .infinity) }.buttonStyle(Slab(ink: Ink.cream))
            }
            .padding(18)
        }
        .foregroundStyle(Ink.cream).background(Ink.deep)
        .confirmationDialog("Your colony stays saved until you land somewhere new.", isPresented: $confirm, titleVisibility: .visible) {
            Button("See the landing sites") { dismiss(); game.toTitle() }
        }
    }

    private func row(_ a: String, _ b: String) -> some View { HStack { Text(a).opacity(0.85); Spacer(); Text(b).fontWeight(.bold) }.font(.subheadline) }

    private func meter(_ name: String, _ v: Double) -> some View {
        VStack(spacing: 4) { row(name, "\(Int(v * 100))%"); Bar(value: v, ink: v >= 1 ? Ink.leaf : v >= 0.5 ? Ink.sun : Ink.coral) }.accessibilityElement(children: .combine)
    }
}
