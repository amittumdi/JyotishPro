import SwiftUI

/// Three traditions judged separately, so each can be checked against real ratings.
/// The book rules are followed where stated; the weights and colour limits are this app's own.
enum RuleSet: String, CaseIterable {
    case parashara = "Parashara", nadi = "Nadi", lalKitab = "Lal Kitab"

    func level(for chart: ComputedChart, on date: Date) -> Level {
        func running(_ list: [DashaSlot]) -> DashaSlot? { list.first { $0.startDate <= date && date < $0.endDate } }
        let maha = running(chart.mahadashas)
        let antar = maha.flatMap { running(VedicAstrologyEngine.subPeriods(for: $0, childLevelName: "Antardasha")) }
        func house(_ r: Rashi, from base: Rashi) -> Int { (r.rawValue - base.rawValue + 12) % 12 + 1 }
        func natal(_ g: Graha) -> PlanetPosition? { chart.planets.first { $0.graha == g } }

        switch self {
        case .parashara: // Brihat Parashara Hora Shastra, chapter 48
            let pratyantar = antar.flatMap { running(VedicAstrologyEngine.subPeriods(for: $0, childLevelName: "Pratyantar")) }
            func owned(_ g: Graha) -> [Int] {
                (1...12).filter { VedicAstrologyEngine.rashiFromIndex((chart.lagna.rawValue + $0 - 2) % 12 + 1).lord == g }
            }
            func score(_ g: Graha) -> Double {
                guard let p = natal(g) else { return 0 }
                let value: [Int: Double] = [1: 1, 2: -1, 3: -1, 4: 1, 5: 1.5, 6: -1, 7: -1, 8: -1.5, 9: 2, 10: 1.5, 11: -1, 12: -1]
                var total = owned(g).reduce(0) { $0 + (value[$1] ?? 0) }
                let at = house(p.rashi, from: chart.lagna)
                let kendra = [1, 4, 7, 10], trine = [1, 5, 9]
                if owned(g).contains(where: { trine.contains($0) }) && kendra.contains(at) { total += 1 }
                if owned(g).contains(where: { kendra.contains($0) }) && trine.contains(at) { total += 1 }
                if at == 8 { total -= 1.5 }
                let joinsTrineLord = chart.planets.contains { other in
                    other.graha != g && other.rashi == p.rashi && owned(other.graha).contains { $0 == 5 || $0 == 9 }
                }
                if joinsTrineLord { total += 1 }
                return total
            }
            let total = [(maha, 0.5), (antar, 1.0), (pratyantar, 0.5)].reduce(0.0) { sum, item in
                sum + (item.0.map { score($0.lord) * item.1 } ?? 0)
            }
            return total >= 1 ? .good : (total <= -1 ? .careful : .mixed)

        case .nadi: // R. G. Rao: transits read from significators, in the same, 2nd, 7th and 12th signs
            let sky = VedicAstrologyEngine.todayTransits(for: chart, on: date)
            var total = 0.0
            for significator in [Graha.saturn, .jupiter, .venus, .mercury] {
                guard let base = natal(significator) else { continue }
                for t in sky where [1, 2, 7, 12].contains(house(t.rashi, from: base.rashi)) {
                    if t.graha == .jupiter { total += 1 }
                    if [.saturn, .rahu, .ketu].contains(t.graha) { total -= 0.5 }
                }
            }
            return total >= 1 ? .good : (total <= -1 ? .careful : .mixed)

        case .lalKitab: // weakly placed running dasha lords (our simplification)
            let weak = Set(LalKitab.practices(for: chart, on: date).map(\.graha))
            if let lord = antar?.lord, weak.contains(lord) { return .careful }
            if let lord = maha?.lord, weak.contains(lord) { return .mixed }
            return .good
        }
    }
}

struct RuleComparison: View {
    let chart: ComputedChart
    let date: Date
    @AppStorage("dayJournal") private var stored = Data()

    /// Rated days for this chart as (noon of the day, rating).
    private var rated: [(Date, Int)] {
        let format = DateFormatter()
        format.calendar = Calendar(identifier: .gregorian)
        format.dateFormat = "yyyy-MM-dd HH"
        return DayJournal.decode(stored)
            .filter { $0.key.hasPrefix(chart.profile.id.uuidString) }
            .compactMap { item in format.date(from: "\(item.key.suffix(10)) 12").map { ($0, item.value.rating) } }
    }

    var body: some View {
        let rated = self.rated
        let results = RuleSet.allCases.map { rules in
            (rules: rules, now: rules.level(for: chart, on: date),
             matched: rated.filter { rules.level(for: chart, on: $0.0).rawValue == $0.1 }.count)
        }
        let agree = Set(results.map(\.now.rawValue)).count == 1

        VStack(alignment: .leading, spacing: 8) {
            Text("Compare traditions").font(.headline).foregroundColor(marigold)
            ForEach(results, id: \.rules) { r in
                HStack {
                    Circle().fill(r.now == .good ? .green : (r.now == .mixed ? .yellow : sindoor)).frame(width: 12, height: 12)
                    Text(r.rules.rawValue)
                    Spacer()
                    Text(rated.isEmpty ? "No ratings yet" : "\(r.matched) of \(rated.count) days matched").opacity(0.7)
                }
            }
            Text(agree ? "All three agree on this date." : "They differ on this date.").font(.caption)
        }
        .font(.subheadline)
        .nightCard()
    }
}
