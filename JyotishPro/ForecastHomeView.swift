import SwiftUI

private extension Level {
    var color: Color { self == .good ? .green : (self == .mixed ? .yellow : sindoor) }
}

struct ForecastHomeView: View {
    let chart: ComputedChart
    private enum Range: String, CaseIterable { case day = "Day", month = "Month", year = "Year" }
    @State private var range = Range.day
    @State private var date = Date()
    @AppStorage("useHere") private var useHere = false
    @StateObject private var place = CurrentPlace()

    /// Same birth chart, but with today's location for sunrise-based times.
    private var localChart: ComputedChart {
        guard useHere, let c = place.coordinate else { return chart }
        var p = chart.profile
        p.latitude = c.latitude
        p.longitude = c.longitude
        p.timeZoneIdentifier = TimeZone.current.identifier
        return ComputedChart(profile: p, ayanamsa: chart.ayanamsa, ascendantLongitude: chart.ascendantLongitude,
                             lagna: chart.lagna, lagnaDegree: chart.lagnaDegree, lagnaNakshatra: chart.lagnaNakshatra,
                             lagnaPada: chart.lagnaPada, moonRashi: chart.moonRashi, birthStar: chart.birthStar,
                             birthStarPada: chart.birthStarPada, planets: chart.planets, mahadashas: chart.mahadashas)
    }

    var body: some View {
        let engine = ForecastEngine(chart: chart)
        let cal = Calendar(identifier: .gregorian)
        let months = engine.year(cal.component(.year, from: date))
        let forecast: Forecast = range == .day ? engine.day(date) : range == .month ? engine.month(date)
            : yearly(months)
        let ranked = forecast.areas.sorted { $0.score > $1.score }
        let best = ranked.filter { Level.from($0.score) == .good }
        let care = ranked.filter { Level.from($0.score) == .mixed }
        let avoid = ranked.filter { Level.from($0.score) == .careful }

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Range", selection: $range) { ForEach(Range.allCases, id: \.self) { Text($0.rawValue) } }.pickerStyle(.segmented)
                HStack {
                    Button { move(-1) } label: { Image(systemName: "chevron.left").padding(8) }
                    Spacer()
                    Text(title).font(.system(.title2, design: .serif).bold())
                    Spacer()
                    Button { move(1) } label: { Image(systemName: "chevron.right").padding(8) }
                }
                HStack(spacing: 12) {
                    Circle().fill(forecast.overall.color).frame(width: 34, height: 34)
                    Text(forecast.overall == .good ? "A supportive time" : forecast.overall == .mixed ? "A mixed time, choose carefully" : "Go gently").font(.title3.bold())
                }
                Text("Colours compare this period with your own usual pattern.").font(.caption).opacity(0.6)
                if !best.isEmpty { card("Make the most of", .green, best.map { "\($0.area.info.name): \($0.area.info.good)." }) }
                if !care.isEmpty { card("Take care with", .yellow, care.map { "\($0.area.info.name): \($0.area.info.mixed)." }) }
                if !avoid.isEmpty { card("Avoid", sindoor, avoid.map { "\($0.area.info.name): \($0.area.info.careful)." }) }

                if range == .year, let s = SolarReturn.chart(for: chart, year: cal.component(.year, from: date)) {
                    let end = SolarReturn.moment(for: chart, year: cal.component(.year, from: date) + 1)
                    card("From birthday to birthday", marigold, [
                        "\(s.date.formatted(date: .abbreviated, time: .omitted)) to \(end.formatted(date: .abbreviated, time: .omitted))",
                        s.summary])
                }
                if range == .month {
                    days(engine)
                    if date < Date() { MonthCheck(chart: chart, month: date) }
                }
                let needsCare = (avoid + care).prefix(2).map { "\($0.area.info.name): \($0.area.remedy)" }
                if !needsCare.isEmpty { card("Simple remedies", marigold, needsCare + ["These are traditional practices for reflection, not guaranteed fixes."]) }

                Text("The year at a glance").font(.headline)
                LazyVGrid(columns: Array(repeating: GridItem(), count: 6), spacing: 12) {
                    ForEach(months, id: \.date) { m in
                        Button { date = m.date; range = .month } label: {
                            VStack(spacing: 4) {
                                Circle().fill(m.forecast.overall.color).frame(width: 22, height: 22)
                                Text(m.date.formatted(.dateTime.month(.abbreviated))).font(.caption)
                                Text(m.forecast.overall.word).font(.caption2).opacity(0.7)
                            }
                        }.foregroundColor(ivory)
                    }
                }
                if range == .day { times }
            }
            .padding()
        }
        .foregroundColor(ivory)
        .background(ink.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .onAppear { if useHere { place.request() } }
        .onChange(of: useHere) { if useHere { place.request() } }
    }

    /// Averaging twelve months flattens differences, so the yearly spread is widened.
    private func yearly(_ months: [(date: Date, forecast: Forecast)]) -> Forecast {
        var areas: [(area: LifeArea, score: Double)] = []
        for (i, area) in LifeArea.allCases.enumerated() {
            let sum = months.reduce(0.0) { $0 + $1.forecast.areas[i].score }
            areas.append((area, sum / 6))
        }
        let total = months.reduce(0.0) { $0 + $1.forecast.total } / 6
        return Forecast(areas: areas, total: total)
    }

    private var title: String {
        switch range {
        case .day: return date.formatted(.dateTime.day().month().year())
        case .month: return date.formatted(.dateTime.month(.wide).year())
        case .year: return date.formatted(.dateTime.year())
        }
    }

    private func move(_ n: Int) {
        let unit: Calendar.Component = range == .day ? .day : range == .month ? .month : .year
        date = Calendar.current.date(byAdding: unit, value: n, to: date) ?? date
    }

    /// Daily levels for the shown month; tap a date to open that day.
    private func days(_ engine: ForecastEngine) -> some View {
        let cal = Calendar.current
        let start = cal.dateInterval(of: .month, for: date)?.start ?? date
        let count = cal.range(of: .day, in: .month, for: date)?.count ?? 30
        let all: [(date: Date, level: Level)] = (0..<count).compactMap { n in
            cal.date(byAdding: .day, value: n, to: start)
                .flatMap { cal.date(byAdding: .hour, value: 12, to: $0) }
                .map { ($0, engine.day($0).overall) }
        }
        return VStack(alignment: .leading, spacing: 10) {
            ForEach([Level.good, Level.careful], id: \.self) { level in
                Text(level == .good ? "Better days" : "Harder days").font(.headline).foregroundColor(level.color)
                let picked = all.filter { $0.level == level }
                if picked.isEmpty { Text("None stand out this month.").font(.subheadline) }
                LazyVGrid(columns: Array(repeating: GridItem(), count: 7), spacing: 8) {
                    ForEach(picked, id: \.date) { item in
                        Button { date = item.date; range = .day } label: {
                            Text(item.date.formatted(.dateTime.day()))
                                .font(.subheadline.bold())
                                .frame(width: 36, height: 36)
                                .background(level.color.opacity(0.3), in: Circle())
                        }.foregroundColor(ivory)
                    }
                }
            }
        }
    }

    private var times: some View {
        let windows = VedicAstrologyEngine.muhurthaWindows(for: localChart, on: date)
        let good = windows.filter { !$0.isRahuKalam && $0.isDaytime && $0.qualityScore >= 70 }.prefix(2)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Good times").font(.headline)
            ForEach(Array(good)) { Text(span($0)) }
            if let r = windows.first(where: { $0.isRahuKalam && $0.isDaytime }) { Text("Avoid starting things \(span(r))").foregroundColor(sindoor) }
            Toggle("Use where I am now", isOn: $useHere).tint(marigold)
        }.font(.subheadline)
    }

    private func span(_ w: MuhurthaWindow) -> String {
        let f = DateFormatter()
        f.timeStyle = .short
        f.timeZone = TimeZone(identifier: localChart.profile.timeZoneIdentifier) ?? .current
        return "\(f.string(from: w.startDate)) to \(f.string(from: w.endDate))"
    }

    private func card(_ title: String, _ color: Color, _ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).foregroundColor(color)
            ForEach(lines, id: \.self) { Text($0).font(.subheadline) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(panel, in: RoundedRectangle(cornerRadius: 20))
    }
}

extension LifeArea {
    /// Free or low-cost practices, loosely tied to the area's traditional significator.
    var remedy: String {
        switch self {
        case .career: return "On Saturdays, help someone who does hard manual work, and clear one overdue task."
        case .money: return "On Fridays, review your spending and give a small amount you can easily afford."
        case .relationships: return "Do one kind thing without being asked, and pause before replying in anger."
        case .travel: return "Check documents and bookings twice, and leave extra time."
        case .ease: return "Spend ten quiet minutes each morning, and keep a regular sleep time."
        }
    }
}
