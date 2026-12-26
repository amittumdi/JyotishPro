import SwiftUI


/// What matters today, at a glance.
struct TodayHomeView<Details: View>: View {
    let chart: ComputedChart
    let priorityArea: String
    @ViewBuilder var details: () -> Details
    @State private var showingDetails = false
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
        let now = Date()
        let brief = VedicAstrologyEngine.actionDecisionBrief(for: chart, on: now, priorityArea: priorityArea)
        let areas = VedicAstrologyEngine.lifeAreaScores(for: chart, on: now).sorted { $0.confidencePercent > $1.confidencePercent }
        let windows = VedicAstrologyEngine.muhurthaWindows(for: localChart, on: now)
        let good = windows.filter { $0.endDate > now && !$0.isRahuKalam && $0.qualityScore >= 70 }.prefix(2)
        let rahu = windows.first { $0.isRahuKalam && $0.isDaytime }

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(now.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.subheadline).opacity(0.7)
                Text(brief.headline).font(.system(.title2, design: .serif).bold())

                card("Good times") {
                    if good.isEmpty { Text("No strong window is left today.") }
                    ForEach(Array(good)) { w in row(span(w), w.ratingLabel, ivory) }
                    if let r = rahu { row(span(r), "Rahu Kalam, avoid new starts", sindoor) }
                    Toggle("Use where I am now", isOn: $useHere).tint(marigold)
                    Text(useHere && place.coordinate != nil ? "Times are for your current location." : "Times are for \(chart.profile.city).").font(.caption).opacity(0.6)
                }
                card("Do more of") { ForEach(brief.doMoreOf, id: \.self) { Text($0) } }
                card("Go slowly with") { ForEach(brief.paceYourselfOn, id: \.self) { Text($0) } }
                card("Life areas, chart score out of 100") {
                    ForEach(areas) { a in
                        VStack(alignment: .leading, spacing: 4) {
                            row(a.area, "\(a.confidencePercent)", ivory)
                            ProgressView(value: Double(a.confidencePercent), total: 100).tint(marigold)
                        }
                    }
                }
                Button("All daily details") { showingDetails = true }.frame(maxWidth: .infinity).tint(marigold)
            }
            .padding()
        }
        .foregroundColor(ivory)
        .background(ink.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .onAppear { if useHere { place.request() } }
        .onChange(of: useHere) { if useHere { place.request() } }
        .sheet(isPresented: $showingDetails) {
            VStack(spacing: 0) {
                Button("Done") { showingDetails = false }.padding()
                details()
            }
        }
    }

    private func span(_ w: MuhurthaWindow) -> String {
        let f = DateFormatter()
        f.timeStyle = .short
        f.timeZone = TimeZone(identifier: localChart.profile.timeZoneIdentifier) ?? .current
        return "\(f.string(from: w.startDate)) to \(f.string(from: w.endDate))"
    }

    private func row(_ left: String, _ right: String, _ color: Color) -> some View {
        HStack { Text(left); Spacer(); Text(right).multilineTextAlignment(.trailing) }
            .font(.subheadline).foregroundColor(color)
    }

    private func card<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline).foregroundColor(marigold)
            content()
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(panel, in: RoundedRectangle(cornerRadius: 20))
    }
}
