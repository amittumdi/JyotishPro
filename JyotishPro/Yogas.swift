import Foundation

struct ChartYoga: Identifiable {
    let name: String
    let grahas: [Graha]
    let weight: Double // effect on those planets' dasha; this app's own estimate
    let meaning: String
    var id: String { name }
}

enum Yogas {
    static func find(in chart: ComputedChart) -> [ChartYoga] {
        func planet(_ g: Graha) -> PlanetPosition? { chart.planets.first { $0.graha == g } }
        func house(_ r: Rashi, from base: Rashi) -> Int { (r.rawValue - base.rawValue + 12) % 12 + 1 }
        func lord(_ h: Int) -> Graha { VedicAstrologyEngine.rashiFromIndex((chart.lagna.rawValue + h - 2) % 12 + 1).lord }
        func together(_ a: Graha, _ b: Graha) -> Bool {
            guard a != b, let x = planet(a), let y = planet(b) else { return false }
            return x.rashi == y.rashi
        }
        var found: [ChartYoga] = []
        let kendra = [1, 4, 7, 10]

        if let j = planet(.jupiter), kendra.contains(house(j.rashi, from: chart.moonRashi)) {
            let weak = j.dignityStatus == .debilitated
            found.append(ChartYoga(name: "Gajakesari", grahas: [.jupiter, .moon], weight: weak ? 0.15 : 0.3,
                                   meaning: weak ? "Support and good judgement, softened by a weak Jupiter." : "Support and good judgement."))
        }
        if together(.sun, .mercury) {
            found.append(ChartYoga(name: "Budha-Aditya", grahas: [.sun, .mercury], weight: 0.2, meaning: "A clear, capable mind."))
        }
        if together(.moon, .mars) {
            found.append(ChartYoga(name: "Chandra-Mangala", grahas: [.moon, .mars], weight: 0.2, meaning: "Drive to earn and act."))
        }
        let great: [(Graha, String)] = [(.mars, "Ruchaka"), (.mercury, "Bhadra"), (.jupiter, "Hamsa"), (.venus, "Malavya"), (.saturn, "Shasha")]
        for (g, name) in great {
            guard let p = planet(g), kendra.contains(house(p.rashi, from: chart.lagna)) else { continue }
            if [.exalted, .moolatrikona, .ownSign].contains(p.dignityStatus) {
                found.append(ChartYoga(name: name, grahas: [g], weight: 0.5, meaning: "\(g.rawValue) is unusually strong and central."))
            }
        }
        if together(lord(9), lord(10)) {
            found.append(ChartYoga(name: "Dharma-Karmadhipati", grahas: [lord(9), lord(10)], weight: 0.4, meaning: "Fortune and career work together."))
        }
        if together(lord(2), lord(11)) {
            found.append(ChartYoga(name: "Dhana", grahas: [lord(2), lord(11)], weight: 0.3, meaning: "Potential to build savings."))
        }
        for y in VedicAstrologyEngine.vipareetaRajYogas(for: chart) {
            found.append(ChartYoga(name: y.name, grahas: y.involvedGrahas, weight: 0.3, meaning: "Difficulties can turn into strength."))
        }
        // Kemadruma: nothing beside the Moon, unless a planet in a kendra cancels it
        let others = chart.planets.filter { ![.moon, .sun, .rahu, .ketu].contains($0.graha) }
        let alone = !others.contains { [12, 1, 2].contains(house($0.rashi, from: chart.moonRashi)) }
        let cancelled = others.contains { kendra.contains(house($0.rashi, from: chart.lagna)) || kendra.contains(house($0.rashi, from: chart.moonRashi)) }
        if alone && !cancelled {
            found.append(ChartYoga(name: "Kemadruma", grahas: [.moon], weight: -0.4, meaning: "Times of feeling unsupported. Build your circle."))
        }
        return found
    }
}

extension ChartYoga {
    /// A birth yoga is lifelong; it shows results mainly in the dasha of its planets.
    func timing(in chart: ComputedChart, on date: Date = Date()) -> (active: Bool, text: String) {
        // Sub-periods in which either the major or the sub-period lord forms this yoga
        let windows = chart.mahadashas.filter { $0.endDate > date }.flatMap { maha in
            VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")
                .filter { $0.endDate > date && (grahas.contains($0.lord) || grahas.contains(maha.lord)) }
        }
        guard let first = windows.first else { return (false, "No further dasha period for this yoga.") }
        let active = first.startDate <= date
        var end = first.endDate
        for next in windows.dropFirst() {
            if next.startDate.timeIntervalSince(end) > 86400 { break }
            end = next.endDate // join back-to-back periods
        }
        let f = Date.FormatStyle.dateTime.month(.abbreviated).year()
        var text = active ? "Active now, until \(end.formatted(f))"
            : "Next active \(first.startDate.formatted(f)) to \(end.formatted(f))"

        let jupiter = VedicAstrologyEngine.todayTransits(for: chart, on: date).first { $0.graha == .jupiter }
        let triggered = chart.planets.contains { natal in
            guard grahas.contains(natal.graha), let j = jupiter else { return false }
            return [1, 5, 7, 9].contains((natal.rashi.rawValue - j.rashi.rawValue + 12) % 12 + 1)
        }
        if triggered { text += ". Transit Jupiter is touching it now" }
        return (active, text + ".")
    }
}
