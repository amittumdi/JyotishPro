import SwiftUI
import SceneKit
import Combine

#if canImport(UIKit)
private typealias PColor = UIColor
private typealias PFont = UIFont
#else
private typealias PColor = NSColor
private typealias PFont = NSFont
#endif

/// Earth-centred 3D sky: drag to rotate, pinch to zoom, tap a planet. Houses stay those of the birth chart.
struct CosmicMapView: View {
    let chart: ComputedChart
    @State private var days = 0.0
    @State private var speed = 1.0
    @State private var playing = false
    @State private var selected: Graha = .moon
    @State private var sky: SkyScene?
    @Environment(\.dismiss) private var dismiss
    private let clock = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    private var date: Date { chart.profile.birthDate.addingTimeInterval(days * 86400) }

    var body: some View {
        let planets = VedicAstrologyEngine.todayTransits(for: chart, on: date)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Group {
                        if let sky { SkyView(scene: sky.scene) { selected = $0 } } else { Color.black }
                    }
                    .frame(height: 380)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    Text("Drag to turn, pinch to zoom, tap a planet").font(.caption).opacity(0.6)
                    Text(date.formatted(date: .abbreviated, time: .omitted)).font(.headline)
                    Slider(value: $days, in: -365...36500, step: 1)
                    HStack {
                        Button(playing ? "Pause" : "Play") { playing.toggle() }
                        Button("Birth") { playing = false; days = 0 }
                        Button("Today") { playing = false; days = Date().timeIntervalSince(chart.profile.birthDate) / 86400 }
                    }.buttonStyle(.bordered)
                    Picker("Speed", selection: $speed) {
                        Text("Day").tag(1.0)
                        Text("Week").tag(7.0)
                        Text("Month").tag(30.0)
                    }.pickerStyle(.segmented)
                    Picker("Planet", selection: $selected) {
                        ForEach(Graha.allCases) { Text($0.rawValue).tag($0) }
                    }
                    if let p = planets.first(where: { $0.graha == selected }) {
                        Text("\(p.graha.rawValue) is \(Int(p.degreeInSign))° into \(p.rashi.name). Your rising sign, \(chart.lagna.name), is house 1. Counting signs from there to \(p.rashi.name) gives house \(p.house)\(p.isRetrograde ? ". It is retrograde, appearing to move backwards" : "").")
                        if chart.profile.houseSystemMode == .bhavaChalit {
                            Text("Bhava Chalit is on, so houses are measured from the ascendant degree rather than by whole signs.").font(.caption)
                        }
                    }
                }.padding()
            }
            .navigationTitle("Sky map")
            .toolbar { Button("Done") { dismiss() } }
        }
        .onAppear {
            sky = SkyScene(chart: chart)
            sky?.update(planets, selected: selected)
        }
        .onChange(of: days) { sky?.update(VedicAstrologyEngine.todayTransits(for: chart, on: date), selected: selected) }
        .onChange(of: selected) { sky?.update(planets, selected: selected) }
        .onReceive(clock) { _ in
            if playing { days = min(36500, days + speed) }
        }
    }
}

private final class SkyScene {
    let scene = SCNScene()
    private let ascendant: Double
    private var bodies: [Graha: SCNNode] = [:]

    // Radius (distance order as seen from Earth), size and colour
    private static let look: [Graha: (r: Double, size: Double, color: PColor)] = [
        .moon: (1.4, 0.22, .white), .mercury: (2.1, 0.17, .green), .venus: (2.8, 0.24, .systemPink),
        .sun: (3.5, 0.42, .yellow), .mars: (4.2, 0.22, .red), .jupiter: (4.9, 0.36, .orange),
        .saturn: (5.6, 0.32, .systemTeal), .rahu: (6.3, 0.18, .gray), .ketu: (6.3, 0.18, .brown)
    ]

    init(chart: ComputedChart) {
        ascendant = chart.ascendantLongitude
        scene.background.contents = PColor(red: 0.03, green: 0.04, blue: 0.12, alpha: 1)
        add(sphere(0.55, .systemBlue), at: SCNVector3(0, 0, 0))
        add(label("Earth", .white, 0.35), at: SCNVector3(0, -0.9, 0))

        for (g, look) in Self.look where g != .ketu {
            add(ring(look.r, PColor.white.withAlphaComponent(0.18)), at: SCNVector3(0, 0, 0))
        }
        add(ring(7.2, PColor.systemIndigo), at: SCNVector3(0, 0, 0))
        add(ring(9.0, PColor.systemIndigo), at: SCNVector3(0, 0, 0))

        for (i, sign) in Rashi.allCases.enumerated() {
            let start = Double(i) * 30
            for step in 0...6 {
                add(sphere(0.04, .systemIndigo), at: point(start, 7.2 + Double(step) * 0.3))
            }
            let house = (sign.rawValue - chart.lagna.rawValue + 12) % 12 + 1
            add(label(sign.name, .white, 0.42), at: point(start + 15, 8.4))
            add(label("House \(house)", .cyan, 0.3), at: point(start + 15, 7.6))
        }
        add(label("Rising", .orange, 0.4), at: point(ascendant, 9.6))

        for _ in 0..<250 {
            let a = Double.random(in: 0..<360), r = Double.random(in: 12...22)
            var p = point(a, r)
            p.y = .init(Double.random(in: -8...8))
            add(sphere(0.03, .white), at: p)
        }

        for (g, look) in Self.look {
            let body = sphere(look.size, look.color)
            body.name = g.rawValue
            let name = label(g.rawValue, look.color, 0.32)
            name.position = SCNVector3(0, look.size + 0.3, 0)
            body.addChildNode(name)
            if g == .saturn { body.addChildNode(ring(look.size * 1.7, .systemTeal)) }
            scene.rootNode.addChildNode(body)
            bodies[g] = body
        }

        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 58
        camera.position = SCNVector3(0, 14, 15)
        camera.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(camera)
    }

    func update(_ planets: [PlanetPosition], selected: Graha) {
        for p in planets {
            guard let node = bodies[p.graha], let look = Self.look[p.graha] else { continue }
            node.position = point(p.siderealLongitude, look.r)
            node.scale = p.graha == selected ? SCNVector3(1.5, 1.5, 1.5) : SCNVector3(1, 1, 1)
        }
    }

    /// Ascendant on the left; longitude increases anticlockwise seen from above.
    private func point(_ longitude: Double, _ radius: Double) -> SCNVector3 {
        let a = (180 + longitude - ascendant) * .pi / 180
        return SCNVector3(radius * cos(a), 0, -radius * sin(a))
    }

    private func add(_ node: SCNNode, at position: SCNVector3) {
        node.position = position
        scene.rootNode.addChildNode(node)
    }

    private func flat(_ geometry: SCNGeometry, _ color: PColor) -> SCNNode {
        geometry.firstMaterial?.diffuse.contents = color
        geometry.firstMaterial?.lightingModel = .constant
        return SCNNode(geometry: geometry)
    }

    private func sphere(_ radius: Double, _ color: PColor) -> SCNNode {
        flat(SCNSphere(radius: radius), color)
    }

    private func ring(_ radius: Double, _ color: PColor) -> SCNNode {
        flat(SCNTorus(ringRadius: radius, pipeRadius: 0.015), color)
    }

    private func label(_ text: String, _ color: PColor, _ size: Double) -> SCNNode {
        let shape = SCNText(string: text, extrusionDepth: 0)
        shape.font = PFont.boldSystemFont(ofSize: 10)
        shape.flatness = 0.2
        let glyphs = flat(shape, color)
        let (low, high) = glyphs.boundingBox
        glyphs.pivot = SCNMatrix4MakeTranslation((low.x + high.x) / 2, (low.y + high.y) / 2, 0)
        glyphs.scale = SCNVector3(size / 10, size / 10, size / 10)
        let holder = SCNNode()
        holder.addChildNode(glyphs)
        holder.constraints = [SCNBillboardConstraint()] // always face the viewer
        return holder
    }
}

private struct SkyView {
    let scene: SCNScene
    let onTap: (Graha) -> Void

    final class Coordinator: NSObject {
        var onTap: (Graha) -> Void = { _ in }
        weak var view: SCNView?

        func pick(_ point: CGPoint) {
            guard let hit = view?.hitTest(point, options: nil).first else { return }
            var node: SCNNode? = hit.node
            while let current = node {
                if let name = current.name, let g = Graha(rawValue: name) { onTap(g); return }
                node = current.parent
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    private func makeSceneView(_ coordinator: Coordinator) -> SCNView {
        let view = SCNView()
        view.scene = scene
        view.allowsCameraControl = true
        view.antialiasingMode = .multisampling4X
        coordinator.view = view
        coordinator.onTap = onTap
        return view
    }
}

#if canImport(UIKit)
extension SkyView: UIViewRepresentable {
    func makeUIView(context: Context) -> SCNView {
        let view = makeSceneView(context.coordinator)
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped)))
        return view
    }
    func updateUIView(_ view: SCNView, context: Context) {}
}

extension SkyView.Coordinator {
    @objc func tapped(_ gesture: UITapGestureRecognizer) { pick(gesture.location(in: view)) }
}
#else
extension SkyView: NSViewRepresentable {
    func makeNSView(context: Context) -> SCNView {
        let view = makeSceneView(context.coordinator)
        view.addGestureRecognizer(NSClickGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped)))
        return view
    }
    func updateNSView(_ view: SCNView, context: Context) {}
}

extension SkyView.Coordinator {
    @objc func tapped(_ gesture: NSClickGestureRecognizer) { pick(gesture.location(in: view)) }
}
#endif
