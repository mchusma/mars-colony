import SwiftUI

struct GameView: View {
    @Bindable var game: Game
    @State private var panel: Panel?

    enum Panel: String, Identifiable { case colony, tech, book, port; var id: String { rawValue } }

    var body: some View {
        ZStack {
            if game.onTitle { TitleView(game: game).transition(.opacity) } else { play }
        }
        .preferredColorScheme(.dark)
        #if os(iOS)
        .statusBarHidden(game.sightseeing)
        #endif
        .animation(.easeInOut(duration: 0.5), value: game.onTitle)
        .sensoryFeedback(.impact(weight: .light), trigger: game.builds)
        .sensoryFeedback(.success, trigger: game.city.goals.count)
        .sensoryFeedback(.impact(weight: .heavy), trigger: game.city.landed?.number)
    }

    private var play: some View {
        ZStack {
            CityMap(game: game, world: game.view).ignoresSafeArea()
            if game.sightseeing { ScenicView(game: game) }
            else {
                GeometryReader { size in
                    controls(short: size.size.height < 710).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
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
            case .book: TownBook(game: game)
            case .port: PortReview(game: game).presentationDetents([.medium, .large])
            case .colony: ColonyPanel(game: game).presentationDetents([.medium, .large])
            }
        }
        .onChange(of: panel) { game.sheetOpen = panel != nil }
    }

    private func controls(short: Bool) -> some View {
        VStack(spacing: short ? 4 : 7) {
            Header(game: game, panel: $panel, short: short)
            HStack(alignment: .top, spacing: 6) {
                Goals(game: game)
                Spacer(minLength: 0)
                Button { panel = .book } label: {
                    Image(systemName: "book.fill").foregroundStyle(Ink.sun).frame(width: 44, height: 44).card(22)
                }
                .overlay(alignment: .topTrailing) {
                    if game.readyLandmark != nil {
                        Circle().fill(Ink.leaf).frame(width: 12, height: 12)
                            .overlay { Circle().stroke(Ink.night, lineWidth: 2) }.allowsHitTesting(false)
                    }
                }
                .accessibilityLabel("Town book and landmarks")
                .accessibilityValue(game.readyLandmark.map { "\($0.plan.name) ready" } ?? "")
                Button {
                    game.tool = .look
                    game.sightseeing = true
                } label: {
                    Image(systemName: "camera.fill").frame(width: 44, height: 44).card(22)
                }.accessibilityLabel("Scenic view")
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
            if let f = game.arrival { Arrival(fleet: f, note: game.arrivalNote).transition(.move(edge: .bottom).combined(with: .opacity)) }
            if game.city.canClosePort(using: game.report) {
                Button("Close port") { panel = .port }.buttonStyle(Slab(ink: Ink.coral, size: 22))
            }
            if let message = game.toast ?? overlayHint {
                Text(message).font(.footnote.weight(.semibold)).multilineTextAlignment(.center)
                    .foregroundStyle(game.toast == nil ? Ink.cream : Ink.deep)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(game.toast == nil ? Ink.night.opacity(0.88) : Ink.sun, in: .rect(cornerRadius: 17))
            }
            if case .project(let place) = game.tool {
                HStack {
                    VStack(alignment: .leading) {
                        Text(place.plan.name).font(.poster(22))
                        Text("Tap green · \(place.plan.cost.short) materials").font(.caption)
                    }
                    Spacer()
                    Button("Cancel") { game.tool = .look }.buttonStyle(Slab(ink: Ink.cream))
                }.padding(12).card()
            } else {
                if !short || game.arrival == nil {
                    if let i = game.selected { Inspector(game: game, tile: i) }
                    else if case .build(let k) = game.tool { Blueprint(game: game, kind: k, hint: buildHint(k)) }
                }
                Toolbar(game: game)
            }
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: 760)
    }

    private var deckReady: Bool {
        game.readyLandmark == .lookout && !game.city.seen.contains("place-lookout")
        && game.city.arrivals == 0 && game.report.powerRatio == 1
    }

    // Show one instruction at a time. Building guidance lives inside its tool.
    private var overlayHint: String? {
        switch game.tool {
        case .demolish: return "Half refund · Landmarks first"
        case .upgrade: return "Tap or drag to grow."
        case .look:
            if deckReady { return "Open the book for the arrival deck." }
            guard game.selected == nil, !game.advice.isEmpty else { return nil }
            return game.advice
        case .project, .build: return nil
        }
    }

    private func buildHint(_ k: Kind) -> String {
        if let t = k.tech, !game.city.known.contains(t) { return "Learn \(t.info.name) first." }
        if deckReady && (k == .corridor || k == .solar) { return "Arrival deck ready. Open the book." }
        if k == .corridor { return "Drag from a pad or corridor." }
        if k == .solar {
            if game.report.powerMade == 0 { return "Tap green beside the pad." }
            if !game.city.seen.contains("place-lookout") { return "Connect pad and solar field." }
        }
        if k.requiredTerrain != nil { return "Green connects. Amber needs a corridor." }
        return k.blurb
    }

}

/// Keep speed changes local to the four buttons. The rest of the header
/// reads the city, including the available research and launch forecast.
private struct SpeedControls: View {
    let game: Game

    var body: some View {
        let current = game.speed
        HStack(spacing: 0) {
            ForEach(Speed.allCases, id: \.self) { speed in
                let selected = current == speed
                Button {
                    game.speed = speed
                    Sound.play(.tap)
                } label: {
                    Image(systemName: speed.symbol)
                        .font(.system(size: 14, weight: .bold))
                        .frame(width: 40, height: 40)
                        .background(selected ? Ink.sun : .clear, in: .circle)
                        .foregroundStyle(selected ? Ink.deep : Ink.cream)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(speed.label)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(1).background(Ink.cream.opacity(0.09), in: .capsule)
    }
}

private struct Header: View {
    let game: Game
    @Binding var panel: GameView.Panel?
    let short: Bool

    var body: some View {
        let c = game.city, learn = Tech.allCases.contains { c.checkLearn($0) == nil }
        VStack(spacing: short ? 5 : 9) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: -4) {
                    Text(String(c.year)).font(.poster(short ? 32 : 42)).foregroundStyle(Ink.sun).contentTransition(.numericText())
                    Text("\(Calendar.current.shortMonthSymbols[c.monthOfYear]) · \(c.site.name)").font(.label(12)).textCase(.uppercase).tracking(0.6).opacity(0.75).lineLimit(1)
                }
                Spacer(minLength: 0)
                SpeedControls(game: game)
            }
            HStack(spacing: 6) {
                stat("person.2.fill", c.population.short, "People", Ink.coral) { panel = .colony }
                stat("shippingbox.fill", Int(c.materials).short, "Materials", Ink.sun) { panel = .colony }
                stat("flask.fill", Int(c.knowledge).short, learn ? "Learn now" : "Knowledge", Ink.violet, alert: learn) { panel = .tech }
                    .accessibilityIdentifier("research")
                stat("globe.europe.africa.fill", "\(Int(game.report.independence * 100))%", "Made here", Ink.teal) { panel = .colony }
            }
            window
        }
        .padding(short ? 8 : 12).card(20)
    }

    /// The rhythm of the game: when Earth can next launch, and where the ships are now.
    private var window: some View {
        let c = game.city
        let (text, v, ink): (String, Double, Color) =
            if c.wonYear != nil, let next = c.nextBeyond {
                ("\(next.name) · launch in \(c.monthsToLaunch) mo", 1 - Double(c.monthsToLaunch) / Double(City.window), Ink.teal)
            }
            else if c.wonYear != nil { ("6 expeditions away", 1, Ink.teal) }
            else if let q = c.quiet { ("Port closed · \(City.window - q) months to go", Double(q) / Double(City.window), Ink.coral) }
            else if let f = c.fleet { ("\(Mission(number: f.number).name) lands in \(c.monthsToShip) mo", 1 - Double(c.monthsToShip) / Double(City.transit), Ink.coral) }
            else { ("Launch in \(c.monthsToLaunch) mo", 1 - Double(c.monthsToLaunch) / Double(City.window - City.transit), Ink.sky) }
        return VStack(spacing: 4) {
            if short { Bar(value: v, ink: ink, height: 3) }
            else {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Bar(value: v, ink: ink, height: 6).padding(.top, 5)
                        ShipShape().fill(Ink.cream).frame(width: 9, height: 20).rotationEffect(.degrees(90))
                            .offset(x: max(0, (g.size.width - 16) * min(1, v)))
                    }
                }
                .frame(height: 16)
            }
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
        let goals = game.city.openGoals.filter { $0.progress(game.city, game.report) < 1 }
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
        .accessibilityIdentifier("tool-" + name)
    }
}

/// What the tool in hand will build.
private struct Blueprint: View {
    let game: Game
    let kind: Kind
    let hint: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: kind.symbol).font(.title2).foregroundStyle(kind.ink).frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(kind.name).font(.poster(21)).textCase(.uppercase)
                    let balance = game.report.powerMade - game.report.powerUsed
                    Label(balance < 0 ? "\(Int(ceil(-balance)).short) short" : "\(Int(balance).short) spare", systemImage: "bolt.fill").font(.label(12))
                        .foregroundStyle(balance < 0 ? Ink.coral : Ink.sun)
                }
                Text(hint).font(.caption).opacity(0.9)
                if let f = kind.friend { Label("+15% beside \(f.withArticle)", systemImage: "link").font(.caption.weight(.bold)).foregroundStyle(Ink.sun) }
            }
            Spacer(minLength: 0)
            if let t = kind.requiredTerrain {
                Button { game.findDeposit(t) } label: {
                    Image(systemName: "scope").frame(width: 44, height: 44).background(Ink.dusk, in: .circle)
                }.buttonStyle(.plain).accessibilityLabel("Find a site for this building")
            }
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
                    Text(b.landmark?.plan.name ?? (b.kind == .corridor ? b.kind.name : "\(Tier.names[b.tier]) \(b.kind.name)")).font(.poster(21)).textCase(.uppercase).lineLimit(1).minimumScaleFactor(0.6)
                    Text(b.online ? effect(b) : "Disconnected").font(.caption).opacity(0.9)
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
        case .corridor: b.landmark == nil ? "Carries people, power and air" : "Open · +2 morale target · corridor below"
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
            ViewThatFits(in: .vertical) {
                letter.fixedSize(horizontal: false, vertical: true)
                ScrollView { letter }
            }
        }
        .accessibilityAddTraits(.isModal)
    }

    private var letter: some View {
        VStack(alignment: .leading, spacing: 14) {
            if ["landfall", "crew", "million"].contains(story.id) {
                ChapterArt(chapter: story.id)
                    .padding(.horizontal, -22).padding(.top, -22)
            }
            if story.id == "won" || story.id == "beyond-stars" {
                Skyline(population: game.city.population, siteID: game.city.siteID,
                        places: Set(game.city.tiles.compactMap { $0?.landmark })).frame(height: 106)
            }
            HStack(spacing: 8) {
                Image(systemName: "sparkle")
                Text("\(game.city.site.name)  /  \(String(game.city.year))").textCase(.uppercase)
            }
            .font(.label(14)).tracking(1.5).foregroundStyle(Ink.sun)
            Text(story.title).font(.poster(46)).textCase(.uppercase).minimumScaleFactor(0.6)
            Rectangle().fill(Ink.coral).frame(width: 60, height: 5)
            Text(story.body).font(.system(.body, design: .serif)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
            if story.id == "won" || story.id == "beyond-stars" {
                Text("\(game.city.population.formatted()) residents · \(game.city.births.formatted()) born here · \(game.city.flights) inbound flights")
                    .font(.subheadline.weight(.bold)).foregroundStyle(Ink.sun)
            }
            if story.choices.isEmpty { choice(story.id == "beyond-stars" ? "Keep building" : "Continue", nil, Ink.sun) }
            else { ForEach(Array(story.choices.enumerated()), id: \.offset) { k, c in choice(c.label, c, k == 0 ? Ink.sun : Ink.sky) } }
        }
        .padding(22)
        .background(LinearGradient(colors: [Color(rgb: 0x36345F), Ink.night, Ink.deep], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(.rect(cornerRadius: 26))
        .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Ink.cream.opacity(0.22), lineWidth: 1) }
        .frame(maxWidth: 440).padding(18)
    }

    private func choice(_ label: String, _ c: Story.Choice?, _ ink: Color) -> some View {
        Button { game.dismissStory(c) } label: { Text(label).frame(maxWidth: .infinity) }.buttonStyle(Slab(ink: ink))
    }
}

private struct PortReview: View {
    let game: Game
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let city = game.city
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("The quiet window").font(.poster(34)).textCase(.uppercase)
                Text("House and supply 1M residents for \(City.window) months. Shortages reopen the port.")
                if let warning = city.trialWarning(using: game.report) {
                    Label(warning, systemImage: "leaf.fill").foregroundStyle(Ink.sun)
                }
                if city.fleet != nil {
                    Label("Incoming crew and cargo will turn back.", systemImage: "arrow.uturn.left")
                        .foregroundStyle(Ink.sun)
                }
                Button {
                    game.closePort()
                    dismiss()
                } label: { Text("Start the trial").frame(maxWidth: .infinity) }
                .buttonStyle(Slab(ink: Ink.coral, size: 22))
                Button { dismiss() } label: { Text("Keep building").frame(maxWidth: .infinity) }
                    .buttonStyle(Slab(ink: Ink.cream))
            }
            .padding(20)
        }
        .foregroundStyle(Ink.cream).background(Ink.deep)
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
                if let year = c.wonYear {
                    Text("Independent since \(String(year)) · \(c.beyond.count) of \(Beyond.allCases.count) expeditions sent").font(.subheadline.bold()).foregroundStyle(Ink.sun)
                } else {
                    Text("Reach \(City.goal.formatted()) people with every bar full, then close the port for \(City.window) months.").font(.subheadline).opacity(0.85)
                }
                VStack(spacing: 11) {
                    ForEach(Good.allCases, id: \.self) { g in meter(g.name, r.coverage[g] ?? 0) }
                    meter("Power", r.powerUsed == 0 ? 1 : r.powerMade / r.powerUsed)
                }
                .padding(14).card()
                VStack(spacing: 9) {
                    row("People", "\(c.population.formatted()) in \(r.housing.formatted()) beds")
                    row("From Earth", c.arrivals.formatted()); row("Born on Mars", c.births.formatted())
                    row("Landmarks", "\(r.landmarks) of \(Landmark.allCases.count)")
                    meter("Morale", c.morale / 100); meter("Evenings out", r.morale)
                }
                .padding(14).card()
                VStack(spacing: 9) {
                    row("Materials / month", "+\(Int(r.materials).formatted())")
                    let need = c.monthlyImports(r)
                    row("Reserves", need < 1 ? "Not needed" : "\(Int(c.supplies / need).formatted()) months")
                    row("Fleet", "\(Int(r.landings).formatted()) × \(c.starship.rawValue)"); row("Payload", "\(Int(r.tonnes).formatted()) tonnes a window")
                    if let n = Starship.allCases.first(where: { $0.firstYear > c.year }) { row(n.rawValue, "Arrives \(String(n.firstYear))") }
                }
                .padding(14).card()
                Toggle("Sound", isOn: Binding(get: { !game.muted }, set: { game.muted = !$0 })).tint(Ink.teal).padding(14).card()
                Button { confirm = true } label: { Text("Change site").frame(maxWidth: .infinity) }.buttonStyle(Slab(ink: Ink.cream))
            }
            .padding(18)
        }
        .foregroundStyle(Ink.cream).background(Ink.deep)
        .confirmationDialog("Landing elsewhere replaces this save.", isPresented: $confirm, titleVisibility: .visible) {
            Button("View sites") { dismiss(); game.toTitle() }
        }
    }

    private func row(_ a: String, _ b: String) -> some View { HStack { Text(a).opacity(0.85); Spacer(); Text(b).fontWeight(.bold) }.font(.subheadline) }

    private func meter(_ name: String, _ v: Double) -> some View {
        VStack(spacing: 4) { row(name, "\(Int(v * 100))%"); Bar(value: v, ink: v >= 1 ? Ink.leaf : v >= 0.5 ? Ink.sun : Ink.coral) }.accessibilityElement(children: .combine)
    }
}
