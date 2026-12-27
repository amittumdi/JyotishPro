import SwiftUI

/// Circular natal and transit wheel. Turning the ring moves through time.
struct TransitWheel: View {
    let chart: ComputedChart
    let base: Rashi
    let transits: [PlanetPosition]
    let selected: Graha
    let aspected: [Int]
    @Binding var offset: Int
    @State private var lastAngle: Double?
    @State private var turned = 0.0

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let centre = CGPoint(x: side / 2, y: side / 2)
            Canvas { ctx, _ in draw(ctx, centre, side / 2 - 2) }
                .contentShape(Circle())
                .gesture(DragGesture()
                    .onChanged { v in
                        let angle = atan2(v.location.y - centre.y, v.location.x - centre.x) * 180 / .pi
                        if let last = lastAngle {
                            turned += (angle - last + 540).truncatingRemainder(dividingBy: 360) - 180
                            let steps = Int(turned / 6)
                            if steps != 0 { offset += steps; turned -= Double(steps) * 6 }
                        }
                        lastAngle = angle
                    }
                    .onEnded { _ in lastAngle = nil; turned = 0 })
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func draw(_ ctx: GraphicsContext, _ c: CGPoint, _ r: CGFloat) {
        // House 1 begins on the left; houses run anticlockwise
        let start = Double(base.rawValue - 1) * 30
        func point(_ longitude: Double, _ radius: CGFloat) -> CGPoint {
            let a = (180 + longitude - start) * .pi / 180
            return CGPoint(x: c.x + radius * cos(a), y: c.y - radius * sin(a))
        }
        for k in [1.0, 0.84, 0.62, 0.40] {
            let rr = r * k
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)), with: .color(ivory.opacity(0.25)))
        }
        for h in 0..<12 {
            let lon = start + Double(h) * 30
            var spoke = Path()
            spoke.move(to: point(lon, r * 0.40)); spoke.addLine(to: point(lon, r))
            ctx.stroke(spoke, with: .color(ivory.opacity(0.25)))
            if aspected.contains(h + 1) {
                var wedge = Path()
                for d in 0...30 { d == 0 ? wedge.move(to: point(lon, r)) : wedge.addLine(to: point(lon + Double(d), r)) }
                for d in (0...30).reversed() { wedge.addLine(to: point(lon + Double(d), r * 0.84)) }
                ctx.fill(wedge, with: .color(sindoor.opacity(0.45)))
            }
            let sign = VedicAstrologyEngine.rashiFromIndex((base.rawValue - 1 + h) % 12 + 1)
            ctx.draw(Text(String(sign.name.prefix(3))).font(.caption2.bold()).foregroundColor(ivory), at: point(lon + 15, r * 0.92))
            ctx.draw(Text("\(h + 1)").font(.caption2).foregroundColor(ivory.opacity(0.45)), at: point(lon + 15, r * 0.46))
        }
        // Planets close together are pushed to different depths so labels do not collide
        for (list, radius, color) in [(transits, 0.76, marigold), (chart.planets, 0.56, ivory)] {
            var previous = -100.0
            var depth = 0
            for p in list.sorted(by: { $0.siderealLongitude < $1.siderealLongitude }) {
                depth = p.siderealLongitude - previous < 9 ? (depth + 1) % 3 : 0
                previous = p.siderealLongitude
                let at = point(p.siderealLongitude, r * (radius - 0.065 * Double(depth)))
                let chosen = color == marigold && p.graha == selected
                if chosen {
                    var line = Path(); line.move(to: c); line.addLine(to: point(p.siderealLongitude, r * 0.84))
                    ctx.stroke(line, with: .color(sindoor), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                }
                ctx.draw(Text(String(p.graha.rawValue.prefix(2)) + (p.isRetrograde ? "℞" : ""))
                    .font(chosen ? .headline : .caption.bold()).foregroundColor(color), at: at)
            }
        }
    }
}

struct SignChange: Identifiable {
    let graha: Graha
    let rashi: Rashi
    let daysAhead: Int
    var id: String { graha.rawValue }

    /// The next sign change of each slower-moving planet within about 14 months.
    static func upcoming(for chart: ComputedChart) -> [SignChange] {
        let now = Date()
        var waiting: [Graha: Rashi] = [:]
        for p in VedicAstrologyEngine.todayTransits(for: chart, on: now) where [.sun, .mars, .jupiter, .saturn, .rahu].contains(p.graha) {
            waiting[p.graha] = p.rashi
        }
        var found: [SignChange] = []
        for day in 1...420 where !waiting.isEmpty {
            for p in VedicAstrologyEngine.todayTransits(for: chart, on: now.addingTimeInterval(Double(day) * 86400)) {
                if let old = waiting[p.graha], old != p.rashi {
                    found.append(SignChange(graha: p.graha, rashi: p.rashi, daysAhead: day))
                    waiting[p.graha] = nil
                }
            }
        }
        return found
    }
}
