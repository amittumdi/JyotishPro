import SwiftUI

/// Earth-centred view of the 12 rashis, tilted for depth. Houses stay those of the birth chart.
struct CosmicMapView: View {
    let chart: ComputedChart
    @State private var days = 0.0
    @State private var selected: Graha = .moon
    @Environment(\.dismiss) private var dismiss

    private var date: Date { chart.profile.birthDate.addingTimeInterval(days * 86400) }

    var body: some View {
        let planets = VedicAstrologyEngine.todayTransits(for: chart, on: date)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Canvas { ctx, size in draw(ctx, size, planets) }
                        .frame(height: 320)
                        .background(Color(red: 0.05, green: 0.06, blue: 0.17), in: RoundedRectangle(cornerRadius: 24))
                    Text(date.formatted(date: .abbreviated, time: .omitted)).font(.headline)
                    Slider(value: $days, in: -365...36500, step: 1)
                    HStack {
                        Button("−1 day") { days -= 1 }
                        Button("Birth") { days = 0 }
                        Button("Today") { days = Date().timeIntervalSince(chart.profile.birthDate) / 86400 }
                        Button("+1 day") { days += 1 }
                    }.buttonStyle(.bordered)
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
    }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize, _ planets: [PlanetPosition]) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = size.width / 2 - 22
        // Ascendant sits on the left (east); longitude increases anticlockwise.
        func point(_ lon: Double, _ r: Double) -> CGPoint {
            let a = (180 + lon - chart.ascendantLongitude) * .pi / 180
            return CGPoint(x: center.x + r * cos(a), y: center.y - r * sin(a) * 0.62)
        }
        func text(_ s: String, _ at: CGPoint, _ color: Color, _ font: Font = .caption2) {
            ctx.draw(Text(s).font(font).foregroundColor(color), at: at)
        }
        for ring in [1.0, 0.72] {
            var path = Path()
            for d in 0...360 {
                let p = point(Double(d), radius * ring)
                if d == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            ctx.stroke(path, with: .color(.white.opacity(0.3)))
        }
        for (i, sign) in Rashi.allCases.enumerated() {
            let start = Double(i) * 30
            var line = Path()
            line.move(to: point(start, radius * 0.72)); line.addLine(to: point(start, radius))
            ctx.stroke(line, with: .color(.white.opacity(0.3)))
            let house = (sign.rawValue - chart.lagna.rawValue + 12) % 12 + 1
            text(String(sign.name.prefix(3)), point(start + 15, radius * 0.9), .white)
            text("H\(house)", point(start + 15, radius * 0.78), .cyan)
        }
        text("🌍", center, .white, .title)
        text("Rising", point(chart.ascendantLongitude, radius + 6), .orange)
        for (i, p) in planets.enumerated() {
            let at = point(p.siderealLongitude, radius * (0.24 + 0.05 * Double(i)))
            var sight = Path(); sight.move(to: center); sight.addLine(to: at)
            if p.graha == selected { ctx.stroke(sight, with: .color(.orange), lineWidth: 1.5) }
            text(String(p.graha.rawValue.prefix(2)), at, p.graha == selected ? .orange : .yellow, .caption.bold())
        }
    }
}
