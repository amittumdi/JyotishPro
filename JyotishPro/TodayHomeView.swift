import SwiftUI

private let ink = Color(red: 0.055, green: 0.063, blue: 0.19)
private let panel = Color(red: 0.11, green: 0.12, blue: 0.29)
private let ivory = Color(red: 0.96, green: 0.94, blue: 0.88)
private let marigold = Color(red: 1.0, green: 0.70, blue: 0.24)
private let sindoor = Color(red: 0.95, green: 0.33, blue: 0.29)

/// What matters today, at a glance.
struct TodayHomeView<Details: View>: View {
    let chart: ComputedChart
    let priorityArea: String
    @ViewBuilder var details: () -> Details
    @State private var showingDetails = false

    var body: some View {
        let now = Date()
        let brief = VedicAstrologyEngine.actionDecisionBrief(for: chart, on: now, priorityArea: priorityArea)
        let areas = VedicAstrologyEngine.lifeAreaScores(for: chart, on: now).sorted { $0.confidencePercent > $1.confidencePercent }
        let windows = VedicAstrologyEngine.muhurthaWindows(for: chart, on: now)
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
                    Text("Times are calculated for \(chart.profile.city).").font(.caption).opacity(0.6)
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
        f.timeZone = TimeZone(identifier: chart.profile.timeZoneIdentifier) ?? .current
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
