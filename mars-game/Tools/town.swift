
func shoot(_ scene: SCNScene, _ camera: SCNNode, _ w: Int, _ h: Int, _ path: String, at t: Double = 1) {
    let r = SCNRenderer(device: MTLCreateSystemDefaultDevice()!, options: nil)
    r.scene = scene; r.pointOfView = camera
    let img = r.snapshot(atTime: t, with: CGSize(width: w, height: h), antialiasingMode: .multisampling4X)
    try! NSBitmapImageRep(data: img.tiffRepresentation!)!.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
// A colony played by the bot. Args: out prefix, then site,year,hour,zoom,yaw groups.
for (k, a) in CommandLine.arguments.dropFirst(2).enumerated() {
    let p = a.split(separator: ",").map(String.init)
    var bot = Bot(seed: 3, site: .named(p[0]))
    bot.play(until: Int(p[1])!)
    let cs = CityScene(city: bot.city)
    cs.zoom = Double(p[3])!; cs.hour = Double(p[2])!; cs.yaw = Float(p[4])!
    shoot(cs.scene, cs.camera, 900, 900, "\(CommandLine.arguments[1])\(k).png")
    print("tris", cs.scene.rootNode.childNodes(passingTest: { n, _ in n.geometry != nil }).reduce(0) { $0 + $1.geometry!.elements.reduce(0) { $0 + $1.primitiveCount } })
}
