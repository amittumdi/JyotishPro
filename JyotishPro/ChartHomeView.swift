import SwiftUI

private let ink = Color(red: 0.055, green: 0.063, blue: 0.19)
private let panel = Color(red: 0.11, green: 0.12, blue: 0.29)
private let ivory = Color(red: 0.96, green: 0.94, blue: 0.88)
private let marigold = Color(red: 1.0, green: 0.70, blue: 0.24)
private let sindoor = Color(red: 0.95, green: 0.33, blue: 0.29)

/// Birth chart with live transits, a time dial and aspects in plain words.
struct ChartHomeView<Details: View>: View {
    let chart: ComputedChart
    @ViewBuilder var details: () -> Details

    private enum Step: String, CaseIterable { case day = "Days", month = "Months", year = "Years" }
    @State private var step = Step.day
    @State private var offset = 0
    @State private var dragStart: Int?
    @State private var selected: Graha = .saturn
    @State private var fromMoon = false
    @State private var showingDetails = false

    private var date: Date {
        let unit: Calendar.Component = step == .day ? .day : step == .month ? .month : .year
        return Calendar.current.date(byAdding: unit, value: offset, to: Date()) ?? Date()
    }
    private var base: Rashi { fromMoon ? chart.moonRashi : chart.lagna }
    private func house(_ r: Rashi) -> Int { (r.rawValue - base.rawValue + 12) % 12 + 1 }

    /// Whole-sign graha drishti, counted from the planet's own house.
    private func reach(_ g: Graha) -> [Int] {
        switch g {
        case .mars: return [4, 7, 8]
        case .jupiter: return [5, 7, 9]
        case .saturn: return [3, 7, 10]
        default: return [7]
        }
    }

    var body: some View {
        let transits = VedicAstrologyEngine.todayTransits(for: chart, on: date)
        let moving = transits.first { $0.graha == selected }
        let aspected = moving.map { p in reach(selected).map { (house(p.rashi) + $0 - 2) % 12 + 1 } } ?? []

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(chart.profile.name).font(.system(.largeTitle, design: .serif).bold())
                Text("\(chart.lagna.name) rising, Moon in \(chart.moonRashi.name), \(chart.birthStar)")
                    .font(.subheadline).opacity(0.7)

                Picker("Count houses from", selection: $fromMoon) {
                    Text("Lagna").tag(false)
                    Text("Moon").tag(true)
                }.pickerStyle(.segmented)

                Canvas { ctx, size in wheel(ctx, size.width, transits, moving, aspected) }
                    .aspectRatio(1, contentMode: .fit)
                HStack {
                    Label("Birth", systemImage: "circle.fill").foregroundColor(ivory)
                    Label("Transit", systemImage: "circle.fill").foregroundColor(marigold)
                    Spacer()
                    Text(date.formatted(date: .abbreviated, time: .omitted)).font(.headline)
                }.font(.caption)

                dial
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(Graha.allCases) { g in
                            Button(g.rawValue) { selected = g }
                                .font(.subheadline.bold())
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(g == selected ? marigold : panel, in: Capsule())
                                .foregroundColor(g == selected ? ink : ivory)
                        }
                    }
                }

                if let p = moving {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(selected.rawValue) is moving through your house \(house(p.rashi)), \(p.rashi.name)\(p.isRetrograde ? " (retrograde)" : "")").font(.headline)
                        ForEach(aspected, id: \.self) { h in
                            let hit = chart.planets.filter { house($0.rashi) == h }.map(\.graha.rawValue)
                            Text("Looks at house \(h)" + (hit.isEmpty ? "" : ", where your birth \(hit.joined(separator: " and ")) sits"))
                                .font(.subheadline)
                        }
                        Text("Running period: \(VedicAstrologyEngine.activeDashaSummary(for: chart, on: date))")
                            .font(.caption).opacity(0.7)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(panel, in: RoundedRectangle(cornerRadius: 20))
                }

                Button("Ashtakavarga, numerology and PDF") { showingDetails = true }
                    .frame(maxWidth: .infinity)
                    .tint(marigold)
            }
            .padding()
        }
        .foregroundColor(ivory)
        .background(ink.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $showingDetails) {
            VStack(spacing: 0) {
                Button("Done") { showingDetails = false }.padding()
                details()
            }
        }
    }

    private var dial: some View {
        VStack(spacing: 10) {
            Canvas { ctx, size in
                for i in -20...20 {
                    let major = (offset + i) % 5 == 0
                    let x = size.width / 2 + CGFloat(i) * 10
                    var tick = Path()
                    tick.move(to: CGPoint(x: x, y: size.height))
                    tick.addLine(to: CGPoint(x: x, y: size.height - (major ? 24 : 12)))
                    ctx.stroke(tick, with: .color(ivory.opacity(major ? 0.8 : 0.35)), lineWidth: 1.5)
                }
                ctx.fill(Path(CGRect(x: size.width / 2 - 2, y: 0, width: 4, height: size.height)), with: .color(marigold))
            }
            .frame(height: 40)
            .contentShape(Rectangle())
            .gesture(DragGesture()
                .onChanged { v in
                    let start = dragStart ?? offset
                    dragStart = start
                    offset = start - Int(v.translation.width / 10)
                }
                .onEnded { _ in dragStart = nil })
            HStack {
                Picker("Step", selection: $step) {
                    ForEach(Step.allCases, id: \.self) { Text($0.rawValue) }
                }.pickerStyle(.segmented)
                Button("Today") { offset = 0 }.tint(marigold)
            }
        }
        .onChange(of: step) { offset = 0 }
    }

    private func wheel(_ ctx: GraphicsContext, _ w: CGFloat, _ transits: [PlanetPosition], _ moving: PlanetPosition?, _ aspected: [Int]) {
        func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * w, y: y * w) }
        let centres = [pt(0.5, 0.24), pt(0.25, 0.1), pt(0.1, 0.25), pt(0.25, 0.5), pt(0.1, 0.75), pt(0.25, 0.9),
                       pt(0.5, 0.76), pt(0.75, 0.9), pt(0.9, 0.75), pt(0.75, 0.5), pt(0.9, 0.25), pt(0.75, 0.1)]
        var lines = Path()
        lines.addRect(CGRect(x: 1, y: 1, width: w - 2, height: w - 2))
        lines.move(to: pt(0, 0)); lines.addLine(to: pt(1, 1))
        lines.move(to: pt(1, 0)); lines.addLine(to: pt(0, 1))
        lines.addLines([pt(0.5, 0), pt(1, 0.5), pt(0.5, 1), pt(0, 0.5), pt(0.5, 0)])
        ctx.stroke(lines, with: .color(ivory.opacity(0.3)), lineWidth: 1)

        if let m = moving {
            for h in aspected {
                var ray = Path()
                ray.move(to: centres[house(m.rashi) - 1]); ray.addLine(to: centres[h - 1])
                ctx.stroke(ray, with: .color(sindoor), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
            }
        }
        for h in 1...12 {
            let c = centres[h - 1]
            let sign = (base.rawValue - 1 + h - 1) % 12 + 1
            ctx.draw(Text("\(sign)").font(.caption2).foregroundColor(ivory.opacity(0.45)), at: CGPoint(x: c.x, y: c.y - 16))
            for (row, list) in [chart.planets, transits].enumerated() {
                let names = list.filter { house($0.rashi) == h }.map { String($0.graha.rawValue.prefix(2)) }
                ctx.draw(Text(names.joined(separator: " ")).font(.caption.bold()).foregroundColor(row == 0 ? ivory : marigold),
                         at: CGPoint(x: c.x, y: c.y + CGFloat(row) * 15))
            }
        }
    }
}
