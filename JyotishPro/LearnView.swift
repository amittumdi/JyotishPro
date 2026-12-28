import SwiftUI

extension Color {
    nonisolated static let cosmicViolet = Color(red: 0.29, green: 0.25, blue: 0.75)
    nonisolated static let cosmicPink = Color(red: 0.00, green: 0.58, blue: 0.62)
}

extension LinearGradient {
    static let cosmic = LinearGradient(colors: [.cosmicViolet, .cosmicPink],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
}

/// Plain-language reading of the active chart for new learners.
struct LearnGuideView: View {
    let chart: ComputedChart
    @Environment(\.dismiss) private var dismiss

    private let houses = ["self and body", "money and family", "courage and siblings", "home and mother",
                          "creativity and children", "work, debts and health", "partnership", "change and hidden matters",
                          "luck and teachers", "career and reputation", "gains and friends", "rest, loss and foreign lands"]

    @State private var tab = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Picker("Topic", selection: $tab) {
                        Text("Start here").tag(0)
                        Text("Planets").tag(1)
                        Text("Yogas").tag(2)
                    }.pickerStyle(.segmented)
                    if tab == 0 {
                        row("Lagna: \(chart.lagna.name)", "The sign rising at birth. It becomes your 1st house.")
                        row("Moon sign: \(chart.moonRashi.name)", "Your mind and feelings. Transits are often read from here.")
                        row("Nakshatra: \(chart.birthStar)", "The Moon's lunar mansion. It sets where your dasha periods begin.")
                    } else if tab == 1 {
                        ForEach(chart.planets) { p in
                            row("\(p.graha.rawValue) in house \(p.house)",
                                "\(p.rashi.name), \(p.dignityLabel). Acts on \(houses[max(0, min(11, p.house - 1))]).")
                        }
                    } else {
                        let yogas = Yogas.find(in: chart)
                        if yogas.isEmpty { row("None found", "None of the combinations this app checks are present.") }
                        ForEach(yogas) { y in row(y.name, "\(y.meaning) \(y.timing(in: chart).text)") }
                    }
                }.padding()
            }
            .nightScreen()
            .navigationTitle("Read your chart")
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private func row(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline).foregroundColor(marigold)
            Text(detail).font(.subheadline)
        }.nightCard()
    }
}
