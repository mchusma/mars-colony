import SwiftUI

/// Everything Mars has to know before it can stop asking.
struct TechView: View {
    let game: Game
    @State private var picked: Tech?
    @Environment(\.dismiss) private var dismiss

    private let cell = CGSize(width: 148, height: 74), gap = CGSize(width: 34, height: 14)
    private func center(_ t: Tech) -> CGPoint {
        CGPoint(x: CGFloat(t.column) * (cell.width + gap.width) + cell.width / 2, y: CGFloat(t.info.row) * (cell.height + gap.height) + cell.height / 2)
    }

    var body: some View {
        let shown = picked ?? Tech.allCases.first { game.city.checkLearn($0) == nil } ?? Tech.allCases.first { !game.city.known.contains($0) } ?? .chips
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text("What Mars knows").font(.poster(34)).textCase(.uppercase)
                    Label("\(Int(game.city.knowledge).formatted()) knowledge · +\(game.report.research.formatted(.number.precision(.fractionLength(1)))) a month", systemImage: "flask.fill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Ink.violet)
                }
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44).background(Ink.dusk, in: .circle) }.buttonStyle(.plain).accessibilityLabel("Close")
            }
            .padding(18)
            ScrollView([.horizontal, .vertical]) {
                ZStack(alignment: .topLeading) {
                    Canvas { g, _ in
                        for t in Tech.allCases { for n in t.info.needs {
                            let a = CGPoint(x: center(n).x + cell.width / 2, y: center(n).y), b = CGPoint(x: center(t).x - cell.width / 2, y: center(t).y), done = game.city.known.contains(n)
                            var p = Path(); p.move(to: a); p.addCurve(to: b, control1: CGPoint(x: a.x + 24, y: a.y), control2: CGPoint(x: b.x - 24, y: b.y))
                            g.stroke(p, with: .color(done ? Ink.sun : Ink.cream.opacity(0.22)), lineWidth: done ? 3 : 2)
                        } }
                    }
                    ForEach(Tech.allCases) { t in node(t, on: t == shown).position(center(t)) }
                }
                .frame(width: CGFloat((Tech.allCases.map(\.column).max() ?? 0) + 1) * (cell.width + gap.width) - gap.width,
                       height: CGFloat((Tech.allCases.map(\.info.row).max() ?? 0) + 1) * (cell.height + gap.height) - gap.height)
                .padding(18)
            }
            .scrollIndicators(.hidden)
            detail(shown)
        }
        .foregroundStyle(Ink.cream)
        .background(LinearGradient(colors: [Ink.deep, Ink.night, Ink.dusk], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }

    private func node(_ t: Tech, on: Bool) -> some View {
        let known = game.city.known.contains(t), ready = game.city.checkLearn(t) == nil
        let open = t.info.needs.allSatisfy(game.city.known.contains)
        return Button { picked = t; Sound.play(.tap) } label: {
            HStack(spacing: 8) {
                Image(systemName: t.info.symbol).font(.title3).frame(width: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(t.info.name).font(.system(size: 14, weight: .heavy).width(.condensed)).lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.leading)
                    Text(known ? "Known" : t.info.cost.formatted()).font(.label(12)).opacity(0.8)
                }
                Spacer(minLength: 0)
            }
            .padding(10).frame(width: cell.width, height: cell.height)
            .foregroundStyle(known || ready ? Ink.deep : Ink.cream)
            .background(known ? Ink.teal : ready ? Ink.sun : Ink.dusk, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(on ? Ink.cream : .clear, lineWidth: 3) }
            .opacity(open || known ? 1 : 0.6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(known ? "\(t.info.name), Known" : "\(t.info.name), \(t.info.cost) knowledge")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func detail(_ t: Tech) -> some View {
        let e = game.city.checkLearn(t)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(t.info.name).font(.poster(27)).textCase(.uppercase).lineLimit(1).minimumScaleFactor(0.6)
                Spacer()
                Text(t.info.status.rawValue).font(.label(12)).padding(.horizontal, 9).padding(.vertical, 4)
                    .foregroundStyle(Ink.deep).background(t.info.status == .unknown ? Ink.coral : Ink.leaf, in: .capsule)
            }
            Text(t.info.effect).font(.headline).foregroundStyle(Ink.sun)
            DisclosureGroup("How it works") {
                Text(t.info.basis).font(.subheadline).opacity(0.88).fixedSize(horizontal: false, vertical: true)
            }
            .font(.subheadline).tint(Ink.sky).id(t)
            if e == .known {
                Label("Known", systemImage: "checkmark.seal.fill").font(.headline).foregroundStyle(Ink.teal)
            } else {
                Button { picked = t; game.learn(t) } label: { Text(e == nil ? "Learn · \(t.info.cost.formatted())" : e!.message).frame(maxWidth: .infinity) }
                    .buttonStyle(Slab(ink: Ink.sun)).disabled(e != nil)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).card(22).padding(10)
    }
}
