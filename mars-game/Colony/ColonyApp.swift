import SwiftUI

@main
struct ColonyApp: App {
    @State private var game = Game()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            GameView(game: game)
                #if DEBUG
                .task {     // for automated runs: -site EM-16 lands there, -skip closes story cards and hurries
                    let args = CommandLine.arguments
                    guard let k = args.firstIndex(of: "-site"), k + 1 < args.count else { return }
                    game.begin(.named(args[k + 1]))
                    guard args.contains("-skip") else { return }
                    game.speed = .fast
                    while !Task.isCancelled, !game.city.launchOpen {
                        if !game.city.inbox.isEmpty { game.dismissStory(nil) }
                        try? await Task.sleep(for: .milliseconds(300))
                    }
                }
                #endif
                .onChange(of: phase) { _, now in
                    game.isAwake = now == .active
                    if now != .active, game.canResume { game.save() }
                }
        }
    }
}
