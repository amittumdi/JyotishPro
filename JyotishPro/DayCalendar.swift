import SwiftUI

/// A month of coloured days, with a private diary of how each day really went.
struct DayCalendar: View {
    let chart: ComputedChart
    let month: Date
    let onOpen: (Date) -> Void
    @AppStorage("dayJournal") private var stored = Data()
    @AppStorage("blindRating") private var blind = false
    @State private var picked: Date?

    private struct Entry: Codable { var rating: Int; var forecast: Int; var note: String }
    private var journal: [String: Entry] { (try? JSONDecoder().decode([String: Entry].self, from: stored)) ?? [:] }
    private let calendar = Calendar(identifier: .gregorian)

    private func key(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%@|%04d-%02d-%02d", chart.profile.id.uuidString, c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private func color(_ raw: Int) -> Color { raw == 2 ? .green : (raw == 1 ? .yellow : sindoor) }

    var body: some View {
        let engine = ForecastEngine(chart: chart)
        let first = calendar.dateInterval(of: .month, for: month)?.start ?? month
        let count = calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        let lead = (calendar.component(.weekday, from: first) + 5) % 7 // Monday first
        let saved = journal

        VStack(alignment: .leading, spacing: 10) {
            Toggle("Hide forecast colours while I rate", isOn: $blind).font(.subheadline).tint(marigold)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                ForEach(Array(["M", "T", "W", "T", "F", "S", "S"].enumerated()), id: \.offset) { Text($0.element).font(.caption2).opacity(0.6) }
                ForEach(0..<(lead + count), id: \.self) { cell in
                    if cell < lead {
                        Color.clear.frame(height: 36)
                    } else if let day = calendar.date(byAdding: .hour, value: (cell - lead) * 24 + 12, to: first) {
                        let mine = saved[key(day)]
                        Button { picked = day } label: {
                            Text("\(cell - lead + 1)")
                                .font(.subheadline.bold())
                                .frame(width: 36, height: 36)
                                .background(blind ? panel : color(engine.day(day).overall.rawValue).opacity(0.35), in: Circle())
                                .overlay(Circle().stroke(mine.map { color($0.rating) } ?? .clear, lineWidth: 3))
                        }.foregroundColor(ivory)
                    }
                }
            }
            Text("Fill is the forecast. A ring is your own rating.").font(.caption).opacity(0.6)

            if let day = picked {
                editor(day, engine: engine)
            }
            summary(saved)
        }
        .nightCard()
    }

    @ViewBuilder private func editor(_ day: Date, engine: ForecastEngine) -> some View {
        let entry = journal[key(day)]
        Text(day.formatted(date: .complete, time: .omitted)).font(.headline).foregroundColor(marigold)
        if day <= Date() {
            HStack {
                ForEach([Level.good, .mixed, .careful], id: \.rawValue) { level in
                    Button(level == .careful ? "Hard" : level.word) {
                        save(day, Entry(rating: level.rawValue, forecast: engine.day(day).overall.rawValue, note: entry?.note ?? ""))
                    }
                    .buttonStyle(.bordered)
                    .tint(entry?.rating == level.rawValue ? color(level.rawValue) : .gray)
                }
            }
            if let entry {
                TextField("What happened?", text: Binding(
                    get: { journal[key(day)]?.note ?? "" },
                    set: { save(day, Entry(rating: entry.rating, forecast: entry.forecast, note: $0)) }))
                .textFieldStyle(.roundedBorder)
            }
        }
        Button("Open this day's reading") { onOpen(day) }.tint(marigold)
    }

    @ViewBuilder private func summary(_ saved: [String: Entry]) -> some View {
        let mine = saved.filter { $0.key.hasPrefix(chart.profile.id.uuidString) }
        if !mine.isEmpty {
            let matched = mine.values.filter { $0.rating == $0.forecast }.count
            Text("Days rated: \(mine.count). Forecast matched: \(matched).").font(.subheadline)
            ShareLink("Export my ratings", item: export(mine)).tint(marigold)
        }
    }

    /// Plain CSV without the profile identifier.
    private func export(_ entries: [String: Entry]) -> String {
        let words = ["Hard", "Mixed", "Good"]
        let rows = entries.sorted { $0.key < $1.key }.map {
            "\($0.key.suffix(10)),\(words[$0.value.rating]),\(words[$0.value.forecast]),\"\($0.value.note.replacingOccurrences(of: "\"", with: "'"))\""
        }
        return (["date,mine,forecast,note"] + rows).joined(separator: "\n")
    }

    private func save(_ day: Date, _ entry: Entry) {
        var all = journal
        all[key(day)] = entry
        stored = (try? JSONEncoder().encode(all)) ?? stored
    }
}
