import ImageIO
import SwiftUI

/// The look: a space poster printed in a few flat inks.
enum Ink {
    static let night = Color(rgb: 0x15173A), deep = Color(rgb: 0x0C0D26), dusk = Color(rgb: 0x2B2F6B)
    static let cream = Color(rgb: 0xFFF4DC), coral = Color(rgb: 0xFF6250), sun = Color(rgb: 0xFFC93D)
    static let teal = Color(rgb: 0x22C1B4), sky = Color(rgb: 0x5AA9EE), violet = Color(rgb: 0xA58BF5), leaf = Color(rgb: 0x6FCF6B)
}

extension Color {
    init(rgb: Int) { self.init(red: Double(rgb >> 16 & 255) / 255, green: Double(rgb >> 8 & 255) / 255, blue: Double(rgb & 255) / 255) }
}

extension Font {
    /// Heavy condensed capitals for headlines and numbers.
    static func poster(_ size: CGFloat) -> Font { .system(size: size, weight: .black).width(.compressed) }
    static func label(_ size: CGFloat = 11) -> Font { .system(size: size, weight: .bold).width(.condensed) }
}

extension Kind {
    var withArticle: String { ("aeiou".contains(name.lowercased().first!) ? "an " : "a ") + name.lowercased() }
    var ink: Color {
        switch self {
        case .corridor: Color(rgb: 0xCDBFA8)
        case .habitat: Ink.coral
        case .solar: Color(rgb: 0x4A78F0)
        case .well: Color(rgb: 0x35BFE0)
        case .airplant: Ink.sky
        case .lab: Ink.violet
        case .greenhouse: Ink.leaf
        case .refinery: Color(rgb: 0xE8483F)
        case .pad: Color(rgb: 0x9AA3BC)
        case .commons: Color(rgb: 0xF285B5)
        case .reactor: Color(rgb: 0x7FE3F2)
        case .workshop: Ink.sun
        case .clinic: Color(rgb: 0x7FE3C0)
        case .fab: Color(rgb: 0x7C82FF)
        }
    }
}

extension Int { var short: String { formatted(.number.notation(.compactName).precision(.significantDigits(1...3))) } }

/// A solid button with a hard edge, like something you could press with a glove on.
struct Slab: ButtonStyle {
    var ink = Ink.sun
    var size: CGFloat = 17
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed && enabled
        configuration.label
            .font(.poster(size)).textCase(.uppercase).tracking(0.6)
            .lineLimit(1).minimumScaleFactor(0.7)
            .padding(.horizontal, 16)
            .frame(minHeight: 46)
            .foregroundStyle(enabled ? Ink.deep : Ink.cream.opacity(0.55))
            .background(enabled ? ink : Ink.dusk, in: .rect(cornerRadius: 13))
            .offset(y: down ? 3 : 0)
            .background(alignment: .bottom) { RoundedRectangle(cornerRadius: 13).fill(enabled ? ink : Ink.dusk).brightness(-0.28).offset(y: 4) }
            .padding(.bottom, 4)
            .animation(.easeOut(duration: 0.08), value: down)
    }
}

extension View {
    func card(_ radius: CGFloat = 18, _ fill: Color = Ink.night.opacity(0.93)) -> some View {
        background(fill, in: .rect(cornerRadius: radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(Ink.cream.opacity(0.12), lineWidth: 1) }
    }
}

struct Bar: View {
    var value: Double
    var ink = Ink.teal
    var height: CGFloat = 8
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Ink.cream.opacity(0.14))
                Capsule().fill(ink).frame(width: max(height, g.size.width * min(1, max(0, value))))
            }
        }
        .frame(height: height)
    }
}

/// A Starship in profile.
struct ShipShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + r.width * x, y: r.minY + r.height * y) }
        p.move(to: pt(0.5, 0))
        p.addQuadCurve(to: pt(0.74, 0.3), control: pt(0.72, 0.1))
        p.addLine(to: pt(0.74, 0.62)); p.addLine(to: pt(1, 0.84)); p.addLine(to: pt(1, 0.97)); p.addLine(to: pt(0.74, 0.95)); p.addLine(to: pt(0.7, 1))
        p.addLine(to: pt(0.3, 1)); p.addLine(to: pt(0.26, 0.95)); p.addLine(to: pt(0, 0.97)); p.addLine(to: pt(0, 0.84)); p.addLine(to: pt(0.26, 0.62))
        p.addLine(to: pt(0.26, 0.3))
        p.addQuadCurve(to: pt(0.5, 0), control: pt(0.28, 0.1))
        for s in [-1.0, 1] {    // forward flaps
            p.move(to: pt(0.5 + s * 0.2, 0.16)); p.addLine(to: pt(0.5 + s * 0.4, 0.27)); p.addLine(to: pt(0.5 + s * 0.4, 0.33)); p.addLine(to: pt(0.5 + s * 0.2, 0.31)); p.closeSubpath()
        }
        return p
    }
}

/// Every flight gets a name and a patch of its own.
struct Mission {
    var number: Int
    private static let names = ["First Light", "Blue Dusk", "Long Shadow", "Warm Hands", "Second Wind", "Open Door", "Paper Lantern", "Far Harbor", "Good Company", "Slow Thunder",
                                "Bright Side", "New Bread", "Small Hours", "High Garden", "Kind Weather", "Red Kite", "Night Market", "Deep Well", "Lucky Stone", "Glass River",
                                "Tall Order", "Sunday Best", "Quiet Engine", "Wide Awake", "Copper Moon", "Loud Hello", "Soft Landing", "Second Helping", "Old Friends", "Morning Shift",
                                "Green Room", "Silver Thread", "Full House", "Last Crate", "Home Team", "Wild Honey"]
    var name: String { Self.names[(max(1, number) - 1) % Self.names.count] }
    var inks: [Color] {
        let sets: [[Color]] = [[Ink.night, Ink.coral, Ink.sun], [Color(rgb: 0x14506B), Ink.sun, Ink.sky], [Color(rgb: 0x4B2A78), Ink.teal, Ink.coral],
                               [Color(rgb: 0x0F5C55), Ink.sun, Ink.cream], [Color(rgb: 0x8C2F45), Ink.sky, Ink.sun], [Color(rgb: 0x23408E), Color(rgb: 0xF285B5), Ink.sun]]
        return sets[number % sets.count]
    }
}

struct Patch: View {
    var mission: Mission
    var symbol: String?
    var size: CGFloat = 150

    var body: some View {
        let c = mission.inks, s = size, name = Array("\(mission.name.uppercased()) ✦ FLIGHT \(mission.number) ✦ ")
        ZStack {
            Circle().fill(Ink.cream)
            Circle().fill(c[0]).padding(s * 0.02)
            Circle().strokeBorder(c[2], lineWidth: s * 0.012).padding(s * 0.155)
            ForEach(name.indices, id: \.self) { i in
                Text(String(name[i])).font(.system(size: s * min(0.092, 2.3 / Double(name.count)), weight: .black).width(.condensed)).foregroundStyle(Ink.cream)
                    .offset(y: -s * 0.418)
                    .rotationEffect(.degrees(Double(i) / Double(name.count) * 360 - 60))
            }
            ZStack {
                Canvas { g, z in
                    var d = Dice(state: UInt64(mission.number) &* 7919)
                    for _ in 0..<26 {
                        let r = Double.random(in: 0.006...0.016, using: &d) * z.width
                        g.fill(Path(ellipseIn: CGRect(x: .random(in: 0...z.width, using: &d), y: .random(in: 0...z.height * 0.75, using: &d), width: r, height: r)), with: .color(Ink.cream))
                    }
                    // A swoosh from the blue planet to the big one.
                    var arc = Path(); arc.move(to: CGPoint(x: z.width * 0.12, y: z.height * 0.3)); arc.addQuadCurve(to: CGPoint(x: z.width * 0.96, y: z.height * 0.62), control: CGPoint(x: z.width * 0.62, y: z.height * 0.02))
                    g.stroke(arc, with: .color(c[2]), style: StrokeStyle(lineWidth: z.width * 0.02, lineCap: .round, dash: [z.width * 0.045, z.width * 0.04]))
                }
                Circle().fill(Ink.sky).frame(width: s * 0.1).offset(x: -s * 0.24, y: -s * 0.13)
                Circle().fill(c[1]).frame(width: s * 0.78).offset(y: s * 0.41)
                Circle().fill(.black.opacity(0.16)).frame(width: s * 0.1).offset(x: -s * 0.15, y: s * 0.17)
                Circle().fill(.black.opacity(0.16)).frame(width: s * 0.06).offset(x: s * 0.19, y: s * 0.2)
                ShipShape().fill(Ink.cream).frame(width: s * 0.17, height: s * 0.4).rotationEffect(.degrees(mission.number % 2 == 0 ? 14 : -10)).offset(x: s * 0.02, y: -s * 0.035)
                if let symbol { Image(systemName: symbol).font(.system(size: s * 0.1, weight: .bold)).foregroundStyle(c[0]).offset(y: s * 0.235) }
            }
            .frame(width: s * 0.69, height: s * 0.69).clipShape(Circle())
        }
        .frame(width: s, height: s)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Mission patch, \(mission.name), flight \(mission.number)")
    }
}

/// Read the bundled JPEG directly. The story and the town book share the same print.
struct ChapterArt: View {
    let chapter: String

    private static func read(_ name: String) -> CGImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "jpg"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    // Static lets are lazy, so an early colony only loads the first picture.
    private static let landing = read("landfall")
    private static let arrival = read("crew")
    private static let city = read("million")

    private var art: (CGImage?, String) {
        switch chapter {
        case "landfall": (Self.landing, "A survey rover rolls away from the first ship at sunrise.")
        case "crew": (Self.arrival, "The crew sees the rover from the open airlock.")
        case "million": (Self.city, "The original rover stands beside a busy train line.")
        default: (nil, "")
        }
    }

    @ViewBuilder var body: some View {
        let (image, description) = art
        if let image {
            Image(image, scale: 1, label: Text(description))
                .resizable().aspectRatio(CGFloat(image.width) / CGFloat(image.height), contentMode: .fit)
                .accessibilityIdentifier("illustration-" + chapter)
        }
    }
}
