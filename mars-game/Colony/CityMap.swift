import SceneKit
import SwiftUI

/// One sampler per render loop. UI work is queued only when the budget changes.
private final class FrameSampler: NSObject, SCNSceneRendererDelegate {
    private var pacing: FramePacing
    let target: Int
    private let change: @MainActor (FrameSampler, Int) -> Void

    init(target: Int, change: @escaping @MainActor (FrameSampler, Int) -> Void) {
        self.target = target
        self.pacing = FramePacing(target: target)
        self.change = change
    }

    func renderer(_ renderer: SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval) {
        guard !scene.isPaused, let pixels = pacing.record(at: CACurrentMediaTime()) else { return }
        DispatchQueue.main.async { [weak self] in
            if let self { change(self, pixels) }
        }
    }
}

/// Keep the HUD at native resolution. Limit only the 3D surface when memory,
/// battery or thermal headroom is low, including on large iPad screens.
private final class MapSurface: SCNView {
    private var sampler: FrameSampler?
    private var pixels = 0
    weak var world: CityScene? {
        didSet { if let sampler { world?.setEconomyMode(sampler.target == 30) } }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        let center = NotificationCenter.default
        center.removeObserver(self, name: ProcessInfo.thermalStateDidChangeNotification, object: nil)
        center.removeObserver(self, name: .NSProcessInfoPowerStateDidChange, object: nil)
        guard window != nil else { return }
        for name in [ProcessInfo.thermalStateDidChangeNotification, .NSProcessInfoPowerStateDidChange] {
            center.addObserver(self, selector: #selector(powerChanged), name: name, object: nil)
        }
        setNeedsLayout()
    }

    @objc private nonisolated func powerChanged() {
        DispatchQueue.main.async { [weak self] in self?.setNeedsLayout() }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let area = bounds.width * bounds.height
        guard area > 0, window != nil else { return }
        let info = ProcessInfo.processInfo
        let constrained = Mesh.compact || info.isLowPowerModeEnabled || info.thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue
        let fps = constrained ? 30 : 60
        if sampler?.target != fps {
            preferredFramesPerSecond = fps
            antialiasingMode = constrained ? .none : .multisampling2X
            world?.setEconomyMode(constrained)
            pixels = FramePacing(target: fps).pixelBudget
            sampler = FrameSampler(target: fps) { [weak self] source, budget in
                guard let self, sampler === source else { return }
                pixels = budget
                setNeedsLayout()
            }
            delegate = sampler
        }
        let scale = min(traitCollection.displayScale, sqrt(CGFloat(pixels) / area))
        if abs(contentScaleFactor - scale) > 0.01 { contentScaleFactor = scale }
    }
}

/// The touch surface. One finger builds while a tool is held and moves the map otherwise;
/// two fingers always move, pinch and turn it.
struct CityMap: UIViewRepresentable {
    let game: Game
    let world: CityScene

    func makeCoordinator() -> Coordinator { Coordinator(game) }

    func makeUIView(context: Context) -> SCNView {
        let v = MapSurface(frame: .zero)
        #if DEBUG
        v.showsStatistics = CommandLine.arguments.contains("-stats")
        #endif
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
            (v as? MapSurface)?.world = world
            v.scene = world.scene
            v.pointOfView = world.camera
        }
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        private let game: Game
        private var last: Int?
        private var panOrigin: CGPoint?

        // UIKit can deliver the entire swipe in the first pan callback under load.
        // Remember touch-down before the recognizer crosses its movement threshold.
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            if let pan = gestureRecognizer as? UIPanGestureRecognizer, pan.maximumNumberOfTouches == 1 {
                panOrigin = touch.location(in: pan.view)
            }
            return true
        }

        init(_ game: Game) { self.game = game }

        private func tile(_ g: UIGestureRecognizer, at point: CGPoint? = nil) -> Int? {
            guard let v = g.view as? SCNView else { return nil }
            let p = point ?? g.location(in: v)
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
            if case .project = game.tool { return move(g) }
            if g.state == .began {
                last = nil
                if game.tool == .build(.corridor), let panOrigin, let first = tile(g, at: panOrigin) {
                    game.touch(first, dragging: true)
                    last = first
                }
            }
            guard g.state == .began || g.state == .changed || g.state == .ended,
                  let i = tile(g), i != last else { return }
            if let last, game.tool == .build(.corridor) {
                game.pave(from: last, to: i)
            } else {
                game.touch(i, dragging: true)
            }
            last = i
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
        v.antialiasingMode = .multisampling2X
        v.isUserInteractionEnabled = false
        return v
    }

    func updateUIView(_ v: SCNView, context: Context) {}
}
