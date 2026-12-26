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
              body: "The first Starship is on final approach. In the hold are power systems, excavators, a relay and one blue scarf knitted by a fourth-grade class in Ohio. The robots have instructions to put it somewhere with a view."),
        .init(id: "v4", isDue: year(2034), title: "Starship V4",
              body: "The new Starship is longer, with nine engines instead of six. It lands two hundred tonnes where the first one landed a hundred. The robots have started stacking crates outside."),
        .init(id: "crew", isDue: people(1), title: "First words",
              body: "The crew argued about what to say for the whole flight. Then the hatch opened and everyone spoke at once. Minutes later, Earth heard all of it and laughed."),
        .init(id: "spare", isDue: people(25), title: "The spare room",
              body: "Someone finally has a room of their own, and wakes to a queue outside it. People want ten minutes alone to sing, or cry, or talk to the dog back home.",
              choices: [.init(label: "Make it a lending library", morale: 10),
                        .init(label: "Turn it into storage", morale: -5, materials: 1)]),
        .init(id: "hundred", isDue: { $0.arrivals >= 100 }, title: "Number 100",
              body: "The hundredth person to land on Mars has prepared a speech. The neighbors are waiting with name tags, each with a blank for something they hope to be invited to do. She writes “badminton.” Everyone looks up at the ceiling."),
        .init(id: "council", isDue: people(60), title: "Two neighborhoods",
              body: "The two ends of town have elected a joint council. Its first motion is about noise."),
        .init(id: "valve", isDue: { $0.known.contains(.plastics) && $0.population > 0 }, title: "A valve, made here",
              body: "A broken valve used to mean opening the precious crate from Earth. Workshops can now make seals, pipes and tools."),
        .init(id: "drizzle", isDue: people(1_000), title: "The weather committee",
              body: "Residents have voted for their first indoor weather. Drizzle won. The dissenters are coming in extravagant raincoats.",
              choices: [.init(label: "Let it rain", morale: 12, materials: -0.5),
                        .init(label: "Save the water", morale: -6)]),
        .init(id: "born", isDue: { $0.births > 0 }, title: "Born here",
              body: "The first children of Mars have joined the neighborhood. They think the sky is supposed to be that color."),
        .init(id: "fab", isDue: { $0.known.contains(.chips) && $0.population > 0 }, title: "The last thing on the list",
              body: "Chips are the one crate nobody has learned to do without. A fab can change that. Once Mars makes its own electronics, there is nothing left it has to ask for."),
        .init(id: "wide", isDue: year(2060), title: "Twice as wide",
              body: "People argued about it for forty years, and here it is: a Starship eighteen meters across. One landing brings eight hundred tonnes. The whole town goes out to watch the first one, and nobody says anything until the dust settles."),
        .init(id: "town2", isDue: people(18_000), title: "A second town",
              body: "There is a rival theater now, a weekend league, and an argument about which end has better bread."),
        .init(id: "storm", isDue: { $0.population >= 40_000 }, title: "Head count",
              body: "The census taker insists on counting everyone in person, simply to know who is home. The tally ends in a maternity ward at dawn, just as the dust clears outside."),
        .init(id: "quarter", isDue: people(240_000), title: "Local time",
              body: "New arrivals learn the names of the neighborhoods before the names of the craters. A visiting conductor lengthens every bar of the waltz so the dancers can land."),
        .init(id: "million", isDue: people(1_000_000), title: "Citizen one million",
              body: "The brass band was waiting at the starport. Then a midwife called from across town. They ran the whole way and played a lullaby. If Mars can supply itself in every category, you can close the port and prove it."),
        .init(id: "won", isDue: { $0.wonYear != nil }, title: "The quiet window",
              body: "Twenty-six months. No Starship came, and nobody needed one. The next message to Earth is not a request. It is an invitation."),
    ]
}
