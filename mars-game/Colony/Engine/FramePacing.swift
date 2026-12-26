/// Track actual frame intervals without retaining a trace or allocating per frame.
/// Two late windows reduce resolution. Recover more slowly to avoid flickering
/// between two settings near the limit of a device.
struct FramePacing {
    let target: Int
    private(set) var level = 0
    private var last: Double?
    private var elapsed = 0.0
    private var samples = 0
    private var late = 0
    private var streak = 0

    init(target: Int) { self.target = target }

    var pixelBudget: Int {
        let limit = target == 30 ? 950_000 : 2_500_000
        return [limit, limit * 3 / 4, limit / 2][level]
    }

    /// Called at frame completion. A suspension breaks the observation window.
    mutating func record(at time: Double) -> Int? {
        defer { last = time }
        guard let last else { return nil }
        let interval = time - last
        guard interval > 0, interval < 0.5 else {
            elapsed = 0
            samples = 0
            late = 0
            streak = 0
            return nil
        }
        samples += 1
        elapsed += interval
        if interval * Double(target) > 1.4 { late += 1 }
        guard elapsed >= 1 else { return nil }

        if late * 10 >= samples { streak = max(0, streak) + 1 }
        else if late == 0 { streak = min(0, streak) - 1 }
        else { streak = 0 }
        samples = 0
        elapsed = 0
        late = 0
        let before = level
        if streak >= 2 { level = min(2, level + 1); streak = 0 }
        if streak <= -20 { level = max(0, level - 1); streak = 0 }
        return level == before ? nil : pixelBudget
    }
}
