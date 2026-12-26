import SwiftUI

@main
struct ColonyApp: App {
    @State private var game = Game()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            GameView(game: game)
                #if DEBUG
                .task {     // for automated pictures: -resume 0.5 opens the saved colony at midnight
                    let args = CommandLine.arguments
                    guard game.canResume, let k = args.firstIndex(of: "-resume"), k + 1 < args.count else { return }
                    game.speed = .paused
                    game.resume()
                    game.view.hour = Double(args[k + 1]) ?? 0
                    game.view.zoom = 8
                    game.sightseeing = args.contains("-scenic")
                }
                #endif
                .onChange(of: phase) { _, now in
                    game.isAwake = now == .active
                    if now != .active, game.canResume { game.save() }
                }
        }
    }
}
