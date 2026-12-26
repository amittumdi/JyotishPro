import SwiftUI

/// Records how past months really went and counts how often the forecast agreed.
struct MonthCheck: View {
    let chart: ComputedChart
    let month: Date
    @AppStorage("monthJournal") private var stored = Data()
    @State private var result = ""

    private var journal: [String: Int] { (try? JSONDecoder().decode([String: Int].self, from: stored)) ?? [:] }

    private func key(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: date)
        return "\(chart.profile.id.uuidString)|\(c.year ?? 0)|\(c.month ?? 0)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How did this month really go?").font(.headline)
            HStack {
                ForEach([Level.good, .mixed, .careful], id: \.rawValue) { level in
                    Button(level == .careful ? "Hard" : level.word) { save(level) }
                        .buttonStyle(.borderedProminent)
                        .tint(journal[key(month)] == level.rawValue ? marigold : panel)
                }
            }
            Button("Check the forecast against my answers", action: compare).tint(marigold)
            if !result.isEmpty { Text(result).font(.subheadline) }
        }
    }

    private func save(_ level: Level) {
        var j = journal
        j[key(month)] = level.rawValue
        stored = (try? JSONEncoder().encode(j)) ?? stored
        result = ""
    }

    private func compare() {
        let mine = journal.filter { $0.key.hasPrefix(chart.profile.id.uuidString) }
        let full = ForecastEngine(chart: chart), plain = ForecastEngine(chart: chart, useNadi: false)
        var a = 0, b = 0
        for (k, real) in mine {
            let parts = k.split(separator: "|")
            guard parts.count == 3, let y = Int(parts[1]), let m = Int(parts[2]),
                  let date = Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: 15)) else { continue }
            if full.month(date).overall.rawValue == real { a += 1 }
            if plain.month(date).overall.rawValue == real { b += 1 }
        }
        result = "Months answered: \(mine.count). Matched with BNN: \(a). Matched without BNN: \(b)."
    }
}
