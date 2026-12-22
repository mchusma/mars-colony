import SceneKit
import SwiftUI

/// The touch surface. One finger builds while a tool is held and moves the map otherwise;
/// two fingers always move, pinch and turn it.
struct CityMap: UIViewRepresentable {
    let game: Game
    let world: CityScene

    func makeCoordinator() -> Coordinator { Coordinator(game) }

    func makeUIView(context: Context) -> SCNView {
        let v = SCNView()
        v.antialiasingMode = .multisampling4X
        v.preferredFramesPerSecond = 60
        let c = context.coordinator
        let one = UIPanGestureRecognizer(target: c, action: #selector(Coordinator.one))
        one.maximumNumberOfTouches = 1
        let two = UIPanGestureRecognizer(target: c, action: #selector(Coordinator.two))
        two.minimumNumberOfTouches = 2
        let all = [one, two,
                   UITapGestureRecognizer(target: c, action: #selector(Coordinator.tap)),
                   UIPinchGestureRecognizer(target: c, action: #selector(Coordinator.pinch)),
                   UIRotationGestureRecognizer(target: c, action: #selector(Coordinator.turn))]
        for g in all { g.delegate = c; v.addGestureRecognizer(g) }
        return v
    }

    func updateUIView(_ v: SCNView, context: Context) {
        if v.scene !== world.scene {
            v.scene = world.scene
            v.pointOfView = world.camera
        }
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        private let game: Game
        private var last: Int?

        init(_ game: Game) { self.game = game }

        private func tile(_ g: UIGestureRecognizer) -> Int? {
            guard let v = g.view as? SCNView else { return nil }
            let p = g.location(in: v)
            return game.view.tile(from: v.unprojectPoint(SCNVector3(Float(p.x), Float(p.y), 0)),
                                  to: v.unprojectPoint(SCNVector3(Float(p.x), Float(p.y), 1)))
        }

        private func move(_ g: UIPanGestureRecognizer) {
            guard let v = g.view else { return }
            let d = g.translation(in: v)
            g.setTranslation(.zero, in: v)
            game.view.pan(dx: Float(d.x), dy: Float(d.y), perPoint: Float(game.view.zoom * 2 / v.bounds.height))
        }

        @objc func tap(_ g: UITapGestureRecognizer) { if let i = tile(g) { game.touch(i) } }

        @objc func one(_ g: UIPanGestureRecognizer) {
            if game.tool == .look { return move(g) }
            if g.state == .began { last = nil }
            guard g.state == .began || g.state == .changed, let i = tile(g), i != last else { return }
            last = i
            game.touch(i, dragging: true)
        }

        @objc func two(_ g: UIPanGestureRecognizer) { move(g) }

        @objc func pinch(_ g: UIPinchGestureRecognizer) {
            game.view.zoom /= g.scale
            g.scale = 1
        }

        @objc func turn(_ g: UIRotationGestureRecognizer) {
            game.view.yaw += Float(g.rotation)
            g.rotation = 0
        }

        func gestureRecognizer(_ a: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith b: UIGestureRecognizer) -> Bool {
            !(a is UITapGestureRecognizer) && !(b is UITapGestureRecognizer)
        }
    }
}

/// A picture of a scene with nothing to touch.
struct SceneBox: UIViewRepresentable {
    let scene: SCNScene
    let camera: SCNNode

    func makeUIView(context: Context) -> SCNView {
        let v = SCNView()
        v.scene = scene
        v.pointOfView = camera
        v.backgroundColor = .clear
        v.antialiasingMode = .multisampling4X
        v.isUserInteractionEnabled = false
        return v
    }

    func updateUIView(_ v: SCNView, context: Context) {}
}
