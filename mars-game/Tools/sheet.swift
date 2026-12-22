
func shoot(_ scene: SCNScene, _ camera: SCNNode, _ w: Int, _ h: Int, _ path: String) {
    let r = SCNRenderer(device: MTLCreateSystemDefaultDevice()!, options: nil)
    r.scene = scene; r.pointOfView = camera
    let img = r.snapshot(atTime: 1, with: CGSize(width: w, height: h), antialiasingMode: .multisampling4X)
    let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
// Every building in every size, on real ground. Args: out.png [first kind] [count] [yaw]

let out = CommandLine.arguments[1]
let from = CommandLine.arguments.count > 2 ? Int(CommandLine.arguments[2])! : 0
let many = CommandLine.arguments.count > 3 ? Int(CommandLine.arguments[3])! : 13
let blank = City(site: Site.all[0], seed: 5)
let cs = CityScene(city: blank)
cs.scene.rootNode.childNodes.filter { $0.childNodes.contains { $0.geometry != nil } && $0.simdPosition == .zero && $0.childNode(withName: "land", recursively: true) == nil }.forEach { $0.removeFromParentNode() }
let kinds = Array(Kind.allCases.filter { $0 != .corridor }.dropFirst(from).prefix(many))
// Rows run across the screen: right is (1,0,-1), toward the viewer is (1,0,1).
let R = SIMD3<Float>(0.7071, 0, -0.7071), T = SIMD3<Float>(0.7071, 0, 0.7071)
for (k, kind) in kinds.enumerated() {
    let col = Float(k % 2), row = Float(k / 2)
    for t in 0..<4 {
        let n = Models.building(kind, t, variant: t)
        n.simdPosition = R * ((Float(t) - 1.5) * 1.5 + (col - 0.5) * 6.4) + T * (row - Float((kinds.count + 1) / 2 - 1) / 2) * 2.7
        cs.scene.rootNode.addChildNode(n)
        print(kind.rawValue, t, n.geometry!.elements.reduce(0) { $0 + $1.primitiveCount })
    }
}
if CommandLine.arguments.count > 4 { cs.hour = Double(CommandLine.arguments[4])! }
let rows = Double((kinds.count + 1) / 2)
cs.zoom = rows * 0.82 + 0.25
let hgt = Int(rows * 330 + 100)
shoot(cs.scene, cs.camera, Int(Double(hgt) * 6.35 / cs.zoom), hgt, out)
