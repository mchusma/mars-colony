// Writes a saved game played by the bot. Args: out.json, then site,year.
do {
    let p = CommandLine.arguments[2].split(separator: ",").map(String.init)
    var bot = Bot(seed: 3, site: .named(p[0]))
    bot.play(until: Int(p[1])!)
    bot.city.inbox = []
    try! JSONEncoder().encode(bot.city).write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    print("saved 1", p, bot.city.population)
}
