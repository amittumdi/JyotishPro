import SwiftUI

struct CareerMonth: Identifiable {
    let date: Date
    let score: Int
    let reasons: [String]
    var id: Date { date }
}

/// Parashari career signals. Weights are this app's own choice, not a classical standard.
enum CareerEngine {
    private static func reach(_ g: Graha) -> [Int] {
        switch g {
        case .mars: return [1, 4, 7, 8]
        case .jupiter: return [1, 5, 7, 9]
        case .saturn: return [1, 3, 7, 10]
        default: return [1, 7] // 1 = sits there
        }
    }
    private static func touches(_ g: Graha, from: Int, house: Int) -> Bool {
        reach(g).contains((house - from + 12) % 12 + 1)
    }

    static func months(for chart: ComputedChart, year: Int) -> [CareerMonth] {
        func house(_ r: Rashi) -> Int { (r.rawValue - chart.lagna.rawValue + 12) % 12 + 1 }
        let tenth = VedicAstrologyEngine.rashiFromIndex((chart.lagna.rawValue + 8) % 12 + 1)
        let d10Lagna = VedicAstrologyEngine.dashamshaRashi(for: chart.ascendantLongitude)
        let bindus = VedicAstrologyEngine.ashtakavargaPrecisionReport(for: chart).sarvashtakavargaBindus

        return (1...12).compactMap { month -> CareerMonth? in
            guard let date = Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: 15, hour: 12)) else { return nil }
            var score = 50.0
            var why: [String] = []

            if let maha = chart.mahadashas.first(where: { $0.startDate <= date && date < $0.endDate }) {
                let antar = VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")
                    .first { $0.startDate <= date && date < $0.endDate }
                for (slot, weight, label) in [(Optional(maha), 10.0, "Major period"), (antar, 12.0, "Sub-period")] {
                    guard let lord = slot?.lord, let p = chart.planets.first(where: { $0.graha == lord }) else { continue }
                    if lord == tenth.lord || touches(lord, from: house(p.rashi), house: 10) {
                        score += weight
                        why.append("\(label) lord \(lord.rawValue) is linked to your 10th house")
                    }
                    if label == "Sub-period" {
                        let sign = VedicAstrologyEngine.dashamshaRashi(for: p.siderealLongitude)
                        let h = (sign.rawValue - d10Lagna.rawValue + 12) % 12 + 1
                        if [1, 4, 5, 7, 9, 10].contains(h) { score += 6; why.append("\(lord.rawValue) is well placed in D10 (house \(h))") }
                        if [6, 8, 12].contains(h) { score -= 6; why.append("\(lord.rawValue) is in a hard D10 house (\(h))") }
                    }
                }
            }
            let sky = VedicAstrologyEngine.todayTransits(for: chart, on: date)
            var points: [Int] = []
            for p in sky where p.graha == .jupiter || p.graha == .saturn {
                points.append(bindus[max(0, min(11, p.rashi.rawValue - 1))])
                if touches(p.graha, from: house(p.rashi), house: 10) {
                    score += p.graha == .jupiter ? 12 : 6
                    why.append(p.graha == .jupiter ? "Jupiter supports the 10th house" : "Saturn brings duty and workload to the 10th")
                }
            }
            if !points.isEmpty {
                let average = Double(points.reduce(0, +)) / Double(points.count)
                score += (average - 28) * 1.5
                why.append("Ashtakavarga where Jupiter and Saturn move: \(Int(average)) (28 is average)")
            }
            return CareerMonth(date: date, score: Int(min(95, max(5, score))), reasons: why)
        }
    }
}

struct CareerOutlookView: View {
    let chart: ComputedChart
    @State private var year = Calendar(identifier: .gregorian).component(.year, from: Date())

    @State private var averages: [(year: Int, score: Int)] = []

    var body: some View {
        let birthYear = Calendar(identifier: .gregorian).component(.year, from: chart.profile.birthDate)
        let thisYear = Calendar(identifier: .gregorian).component(.year, from: Date())
        List {
            Section {
                Picker("Year", selection: $year) {
                    ForEach(Array((min(birthYear + 18, thisYear)...(thisYear + 1)).reversed()), id: \.self) {
                        Text(String($0)).tag($0)
                    }
                }.pickerStyle(.menu)
                Text("Parashari signals for career. The score compares months in your chart. It is not a probability.").font(.caption)
            }
            DisclosureGroup("Compare the last 10 years") {
                if averages.isEmpty {
                    Button("Calculate") {
                        let first = max(birthYear + 18, thisYear - 9)
                        guard first <= thisYear else { return }
                        averages = (first...thisYear).map { y in
                            let months = CareerEngine.months(for: chart, year: y)
                            return (year: y, score: months.map(\.score).reduce(0, +) / max(1, months.count))
                        }
                    }
                }
                ForEach(averages, id: \.year) { item in
                    Button { year = item.year } label: {
                        HStack { Text(String(item.year)); ProgressView(value: Double(item.score), total: 100).tint(marigold); Text("\(item.score)") }
                    }
                }
            }
            ForEach(CareerEngine.months(for: chart, year: year)) { m in
                DisclosureGroup {
                    ForEach(m.reasons, id: \.self) { Text($0).font(.caption) }
                } label: {
                    VStack(alignment: .leading) {
                        HStack { Text(m.date.formatted(.dateTime.month(.wide))); Spacer(); Text("\(m.score)").bold() }
                        ProgressView(value: Double(m.score), total: 100).tint(marigold)
                    }
                }
            }
        }
        .environment(\.colorScheme, .dark)
    }
}
