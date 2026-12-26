import Foundation

struct Story: Codable, Identifiable, Equatable {
    struct Choice: Codable, Equatable {
        var label: String
        var morale = 0.0
        var materials = 0.0     // per resident, so it matters at every size
    }

    var id: String
    var title: String
    var body: String
    var choices: [Choice] = []

    static let portReopened = Story(
        id: "reopened", title: "The port reopens",
        body: "The night shift called Earth for help. A freighter is back on the schedule. Check the supply bars and try another 26 months when the town is ready.")

    struct Trigger {
        var id: String
        var isDue: (City) -> Bool
        var title: String
        var body: String
        var choices: [Choice] = []
        var story: Story { Story(id: id, title: title, body: body, choices: choices) }
    }

    private static func year(_ y: Int) -> (City) -> Bool { { $0.year >= y } }
    private static func people(_ n: Int) -> (City) -> Bool { { $0.population >= n } }

    /// Drawn from the After the Singularity chronology. Town moments follow population, not the calendar,
    /// so a colony that runs ahead of the timeline or behind it still gets them at the right time.
    static let timeline: [Trigger] = [
        .init(id: "landfall", isDue: year(2031), title: "Landfall",
              body: "The robots unpack a blue scarf knitted by a fourth-grade class in Ohio. Their orders? Find it a view."),
        .init(id: "v4", isDue: year(2034), title: "Starship V4",
              body: "Twice the cargo. The robots have started stacking crates outside."),
        .init(id: "crew", isDue: people(1), title: "First words",
              body: "They rehearsed for months. When the hatch opened, everyone spoke at once."),
        .init(id: "spare", isDue: people(25), title: "The spare room",
              body: "The first spare room has a queue. Ten minutes to sing, cry or call the dog back home.",
              choices: [.init(label: "Make it a lending library", morale: 10),
                        .init(label: "Turn it into storage", morale: -5, materials: 1)]),
        .init(id: "hundred", isDue: { $0.arrivals >= 100 }, title: "Number 100",
              body: "Resident 100 writes “badminton” on her name tag. Everyone checks the ceiling."),
        .init(id: "council", isDue: people(60), title: "Two neighborhoods",
              body: "The two neighborhoods elected a council. First up, noise."),
        .init(id: "valve", isDue: { $0.known.contains(.plastics) && $0.population > 0 }, title: "A valve, made here",
              body: "A valve broke. This time, the workshop made another."),
        .init(id: "drizzle", isDue: people(1_000), title: "The weather committee",
              body: "Drizzle won the vote. The opposition wore extravagant raincoats.",
              choices: [.init(label: "Let it rain", morale: 12, materials: -0.5),
                        .init(label: "Save the water", morale: -6)]),
        .init(id: "born", isDue: { $0.births > 0 }, title: "Born here",
              body: "The first children born here think the sky is supposed to be that color."),
        .init(id: "fab", isDue: { $0.known.contains(.chips) && $0.population > 0 }, title: "The last thing on the list",
              body: "One last crate from Earth. Build a fab to make chips here."),
        .init(id: "wide", isDue: year(2060), title: "Twice as wide",
              body: "Eighteen meters across. Eight hundred tonnes. The whole town falls silent at touchdown."),
        .init(id: "town2", isDue: people(18_000), title: "A second town",
              body: "Two theaters, a weekend league, and a feud over bread."),
        .init(id: "storm", isDue: { $0.population >= 40_000 }, title: "Head count",
              body: "The census ended at dawn in a maternity ward."),
        .init(id: "quarter", isDue: people(240_000), title: "Local time",
              body: "A visiting conductor stretches each waltz so the dancers can land."),
        .init(id: "million", isDue: people(1_000_000), title: "Citizen one million",
              body: "The band waited at the starport. Then a midwife called. They ran across town and played a lullaby."),
        .init(id: "won", isDue: { $0.wonYear != nil }, title: "The quiet window",
              body: "Twenty-six months without a delivery. Mars sends Earth an invitation."),
    ]
}
