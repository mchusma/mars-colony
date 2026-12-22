import Foundation

/// Everything Mars has to learn before it can stop asking. `basis` says where the idea stands in the real world.
enum Tech: String, Codable, CaseIterable, Identifiable {
    case iron, oxygen, soil, robots
    case concrete, propellant, storage, commons
    case fission, nitrogen, steel, recycling
    case plastics, medicine, glass
    case machines, childhood
    case chips

    enum Status: String {
        case mars = "Done on Mars", space = "Done in space", earth = "Done on Earth"
        case lab = "Shown in the lab", unknown = "Nobody knows yet"
    }

    struct Info {
        var name: String
        var symbol: String
        var cost: Int
        var row: Int
        var needs: [Tech] = []
        var effect: String
        var status: Status
        var basis: String
    }

    var id: String { rawValue }
    var info: Info { Self.table[self]! }

    /// How far from the start: one more than the furthest thing it needs.
    var column: Int { (info.needs.map(\.column).max() ?? -1) + 1 }

    static let table: [Tech: Info] = [
        .iron: Info(name: "Iron from sand", symbol: "hammer.fill", cost: 4, row: 0,
                    effect: "Build refineries.", status: .lab,
                    basis: "Martian soil is rich in iron oxide. In 2025 a Swinburne and CSIRO team made iron from simulated Martian soil at about 1,000°C under Mars-like pressure."),
        .oxygen: Info(name: "Oxygen from air", symbol: "wind", cost: 6, row: 2,
                      effect: "Build air plants.", status: .mars,
                      basis: "The air is about 95% carbon dioxide. MOXIE, aboard the Perseverance rover, split oxygen out of it 16 times between 2021 and 2023."),
        .soil: Info(name: "Soil washing", symbol: "leaf.fill", cost: 8, row: 4,
                    effect: "Build greenhouses.", status: .earth,
                    basis: "The Phoenix lander found perchlorate salts in the soil in 2008. They are toxic, but they dissolve in water and can be rinsed out before planting."),
        .robots: Info(name: "Robot crews", symbol: "figure.walk", cost: 25, row: 6,
                      effect: "Everything costs 15% less to build.", status: .earth,
                      basis: "Musk has said Tesla's Optimus robots would go to Mars first and lay the groundwork for people."),
        .concrete: Info(name: "Waterless concrete", symbol: "square.stack.3d.up.fill", cost: 40, row: 0, needs: [.iron],
                        effect: "Buildings can grow to town size.", status: .lab,
                        basis: "Water is too precious to pour. Researchers at Northwestern made strong concrete from simulated Martian soil and molten sulfur."),
        .propellant: Info(name: "Propellant plant", symbol: "fuelpump.fill", cost: 60, row: 2, needs: [.oxygen],
                          effect: "Starships refuel and leave sooner. Pads land 50% more.", status: .space,
                          basis: "Carbon dioxide and hydrogen make methane and water: the Sabatier reaction. A unit ran on the space station, and Starship burns methane and oxygen."),
        .commons: Info(name: "Public rooms", symbol: "theatermasks.fill", cost: 30, row: 5, needs: [.soil],
                       effect: "Build commons.", status: .earth,
                       basis: "Winter crews in Antarctica learned it first. Shared meals, green plants and somewhere to go keep people well."),
        .storage: Info(name: "Storm reserves", symbol: "battery.100percent", cost: 70, row: 3, needs: [.oxygen],
                       effect: "Dust storms cost half as much power.", status: .earth,
                       basis: "The 2018 global storm darkened the sky enough to end the Opportunity rover. Batteries and fuel cells can carry a town through."),
        .steel: Info(name: "Steel hulls", symbol: "circle.hexagongrid.fill", cost: 200, row: 0, needs: [.concrete],
                     effect: "Buildings can grow to district size.", status: .earth,
                     basis: "Carbon from the air turns iron into steel. Every wall here is a pressure vessel holding back tonnes on each square meter."),
        .fission: Info(name: "Fission power", symbol: "atom", cost: 90, row: 1, needs: [.concrete],
                       effect: "Build reactors.", status: .earth,
                       basis: "NASA's KRUSTY test ran a small space reactor in Nevada in 2018. Fission does not care about dust or night."),
        .nitrogen: Info(name: "Nitrogen harvest", symbol: "aqi.medium", cost: 110, row: 4, needs: [.oxygen, .soil],
                        effect: "Greenhouses make 50% more.", status: .earth,
                        basis: "Under 3% of the air is nitrogen. Compressed and fixed into ammonia, it becomes fertilizer."),
        .recycling: Info(name: "Closed loop", symbol: "arrow.3.trianglepath", cost: 160, row: 3, needs: [.propellant],
                         effect: "Wells and air plants supply 50% more.", status: .space,
                         basis: "The space station recovers about 98% of the water its crew uses, sweat and breath included."),
        .plastics: Info(name: "Plastics from air", symbol: "shippingbox.fill", cost: 180, row: 2, needs: [.propellant],
                        effect: "Build workshops.", status: .earth,
                        basis: "Carbon and hydrogen become ethylene, then seals, pipes and suit parts. The chemistry is routine in plants on Earth."),
        .medicine: Info(name: "Medicine synthesis", symbol: "cross.case.fill", cost: 220, row: 5, needs: [.nitrogen],
                        effect: "Build clinics.", status: .earth,
                        basis: "Drugs expire, and the next Starship may be two years away. Small reactors and engineered microbes can make many of them on demand."),
        .glass: Info(name: "Glass and silicon", symbol: "sun.max.fill", cost: 320, row: 1, needs: [.steel, .fission],
                     effect: "Solar fields make 50% more.", status: .earth,
                     basis: "Close to half of Martian soil is silica. Melted it is glass, and purified it is silicon."),
        .machines: Info(name: "Machine tools", symbol: "gearshape.2.fill", cost: 700, row: 2, needs: [.steel, .plastics],
                        effect: "Workshops make 50% more. Buildings can grow to city size.", status: .earth,
                        basis: "The turning point. A colony that can build its own lathes, bearings and motors can replace anything that breaks."),
        .childhood: Info(name: "Growing up in low gravity", symbol: "figure.and.child.holdinghands", cost: 260, row: 5, needs: [.medicine],
                         effect: "Children are born on Mars.", status: .unknown,
                         basis: "Mars has 38% of Earth's gravity. Nobody knows how a child's bones and heart develop there."),
        .chips: Info(name: "Chips", symbol: "cpu.fill", cost: 1_100, row: 1, needs: [.glass, .machines],
                     effect: "Build chip fabs.", status: .earth,
                     basis: "Silicon refined until impurities are counted in parts per billion, then hundreds of steps without an error. Among the hardest things people make."),
    ]
}
