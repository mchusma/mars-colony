// Draws the app icon. Args: output png.
struct Icon: View {
    var body: some View {
        LinearGradient(colors: [Ink.night, Color(rgb: 0x5A2E8C), Ink.coral, Ink.sun], startPoint: .top, endPoint: .bottom)
        .overlay { ZStack {
            Circle().fill(Ink.cream.opacity(0.10)).frame(width: 900).offset(y: 130)
            Circle().fill(Ink.sun).frame(width: 620).offset(y: 130)
            Circle().fill(Color(rgb: 0xD9485A)).frame(width: 1900, height: 1900).offset(y: 1190)
            Circle().fill(Color(rgb: 0x8C2F5C)).frame(width: 1900, height: 1900).offset(x: -80, y: 1290)
            dome(300, Ink.teal).offset(x: -285, y: 325)
            dome(230, Ink.sky).offset(x: 300, y: 352)
            Ellipse().fill(Ink.night).frame(width: 330, height: 60).offset(y: 372)
            ShipShape().fill(LinearGradient(colors: [.white, Ink.cream, Color(rgb: 0xB9B2D6)], startPoint: .leading, endPoint: .trailing)).frame(width: 290, height: 730).offset(y: -5)
            Capsule().fill(Ink.night).frame(width: 74, height: 26).offset(y: -190)
        } }
        .frame(width: 1024, height: 1024).clipped()
    }
    func dome(_ d: CGFloat, _ c: Color) -> some View {
        ZStack {
            Circle().fill(c)
            Circle().trim(from: 0.55, to: 0.72).stroke(.white.opacity(0.75), style: StrokeStyle(lineWidth: d * 0.06, lineCap: .round)).padding(d * 0.12)
        }
        .frame(width: d, height: d).mask(alignment: .top) { Rectangle().frame(height: d / 2) }
    }
}
struct CityMap: View { let game: Game; let world: CityScene; var body: some View { Color.clear } }
struct SceneBox: View { let scene: SCNScene; let camera: SCNNode; var body: some View { Color.clear } }
MainActor.assumeIsolated {
    let r = ImageRenderer(content: Icon())
    r.isOpaque = true
    let rep = NSBitmapImageRep(cgImage: r.cgImage!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    print("drew 1 icon", rep.pixelsWide, rep.hasAlpha)
}
