import Foundation

// Run both construction orders and every first flight through the real engine.
// A small tree of snapshots makes the opening playable offline in one HTML file.
struct Turn: Encodable {
    let label, detail, title, story, date: String
    let materials, supplies, knowledge, month: Int
    let solar, corridor, deck: Bool
    let choices: [Turn]

    init(_ city: City, _ label: String, _ detail: String, _ title: String, _ story: String, choices: [Turn] = []) {
        self.label = label
        self.detail = detail
        self.title = title
        self.story = story
        let months = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
        date = "\(months[city.monthOfYear]) \(city.year)"
        month = city.month
        materials = Int(city.materials)
        supplies = Int(city.supplies)
        knowledge = Int(city.knowledge)
        solar = city.tiles[pad + 1]?.kind == .solar
        corridor = city.tiles[road]?.kind == .corridor
        deck = city.location(of: .lookout) != nil
        self.choices = choices
    }
}

let pad = City.size / 2 * (City.size + 1)
let road = pad + City.size

func flight(_ start: City, share: Double) -> Turn {
    var city = start
    city.manifest = Manifest(settlers: 0, materials: share)
    for _ in 0..<city.monthsToLaunch { city.tick() }
    precondition(city.launchOpen && city.offers.count == 3)
    let landings = city.offers.map { load -> Turn in
        var end = city
        end.launch(special: load)
        for _ in 0..<City.transit { end.tick() }
        precondition(end.fleet == nil && end.landed?.special == load && end.population == 0)
        let cargo = "\(Int(end.materials - city.materials)) materials and \(Int(end.supplies - city.supplies)) supplies"
        return Turn(end, load.name, load.effect, "Another ship on the plain",
                    "Six months later, the rovers unload \(cargo). The first crew can fly in \(City.firstCrewYear).")
    }
    let percent = Int(share * 100)
    return Turn(city, "\(percent)% materials", "\(100 - percent)% supplies", "One more crate",
                "The fleet is ready on Earth. Choose a special load and launch.", choices: landings)
}

func build(_ start: City, _ kind: Kind) throws -> Turn {
    var city = start
    let spot = kind == .solar ? pad + 1 : road
    let price = "\(city.price(kind, at: spot)) materials"
    try city.build(kind, at: spot)
    if !city.supports(.lookout, at: road) {
        let other: Kind = kind == .solar ? .corridor : .solar
        return Turn(city, kind.name, price, "A place to watch",
                    "The arrival deck needs a corridor beside the solar field and landing pad.",
                    choices: [try build(city, other)])
    }
    var opened = city
    try opened.open(.lookout, at: road)
    precondition(opened.report.landmarks == 1)
    let deck = Turn(opened, "Open the arrival deck", "\(Landmark.lookout.plan.cost) materials",
                    "Plan the next flight", Landmark.lookout.plan.memory,
                    choices: [0.25, 0.5, 0.75].map { flight(opened, share: $0) })
    return Turn(city, kind.name, price, "The junction is ready",
                "Build seats above the corridor. Rovers can still pass underneath.", choices: [deck])
}

let sites = try Site.all.map { site in
    let city = City(site: site, seed: 1)
    return Turn(city, site.name, site.tradeoff, "The first two builds",
                "The pad is down. Send the rovers out to start a solar field and a corridor.",
                choices: try [Kind.solar, .corridor].map { try build(city, $0) })
}
let data = try JSONEncoder().encode(sites)
let json = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "<", with: "\\u003c")
var template = try String(contentsOfFile: "Web/preview.html", encoding: .utf8)
for chapter in ["landfall", "million"] {
    let art = try Data(contentsOf: URL(fileURLWithPath: "Colony/\(chapter).jpg"))
    template = template.replacingOccurrences(of: "/*\(chapter)*/", with: art.base64EncodedString())
}
print(template.replacingOccurrences(of: "/*TURNS*/", with: json))
