import Foundation

enum Level: Int { case careful, mixed, good
    var word: String { ["Careful", "Mixed", "Good"][rawValue] }
    static func from(_ s: Double) -> Level { s >= 1 ? .good : (s <= -1 ? .careful : .mixed) }
}

enum LifeArea: CaseIterable {
    case career, money, relationships, travel, ease
    var info: (name: String, houses: [Int], good: String, mixed: String, careful: String) {
        switch self {
        case .career: return ("Career", [10, 6], "ask for responsibility or start important work", "finish what is open before adding more", "conflicts with seniors and sudden job moves")
        case .money: return ("Money", [2, 11], "review income and follow up on what you are owed", "check costs before committing", "lending, speculation and large impulse purchases")
        case .relationships: return ("Relationships", [7, 5], "have the conversation that matters", "listen before you answer", "arguments and ultimatums")
        case .travel: return ("Travel and learning", [9, 3, 12], "plan trips, courses or applications", "keep plans flexible", "tight connections and last-minute bookings")
        case .ease: return ("Ease of life", [1, 4], "use the energy for something new", "keep a steady routine", "overloading yourself")
        }
    }
}

struct Forecast {
    let areas: [(area: LifeArea, score: Double)]
    /// Measured against how the all-area average usually varies, so areas cancelling out does not force yellow.
    let total: Double
    var overall: Level { Level.from(total) }
}

/// Layered Parashari rules (dasha, gochar with vedha, aspects, Sade Sati, Ashtakavarga, double transit)
/// plus a simplified Nadi layer. Weights are this app's own and are not yet validated.
struct ForecastEngine {
    let chart: ComputedChart
    private let useNadi: Bool
    private let bindus: [Int]
    private let combust: Set<String>
    private let yogas: [ChartYoga]
    private let bhinna: [Graha: [Int]]

    init(chart: ComputedChart, useNadi: Bool = true) {
        self.chart = chart
        self.useNadi = useNadi
        yogas = Yogas.find(in: chart)
        let id = Self.key(chart)
        let saved: ([Int], Set<String>, [Graha: [Int]])
        if let cached = Self.reports[id] {
            saved = cached
        } else {
            let report = VedicAstrologyEngine.ashtakavargaPrecisionReport(for: chart)
            saved = (report.sarvashtakavargaBindus,
                     Set(report.grahaProfiles.filter { $0.isCombust }.map { $0.graha.rawValue }),
                     report.bhinnaBindus)
            Self.reports[id] = saved
        }
        bindus = saved.0
        combust = saved.1
        bhinna = saved.2
    }

    private func house(_ r: Rashi, from base: Rashi) -> Int { (r.rawValue - base.rawValue + 12) % 12 + 1 }
    private func natal(_ g: Graha) -> PlanetPosition? { chart.planets.first { $0.graha == g } }

    /// Parashari aspects; 1 means conjunction.
    private func aspects(_ g: Graha, from: Rashi, to: Rashi) -> Bool {
        let reach: [Int]
        switch g {
        case .mars: reach = [1, 4, 7, 8]
        case .jupiter, .rahu, .ketu: reach = [1, 5, 7, 9]
        case .saturn: reach = [1, 3, 7, 10]
        default: reach = [1, 7]
        }
        return reach.contains(house(to, from: from))
    }

    private func sign(_ houseNumber: Int, from base: Rashi) -> Rashi {
        VedicAstrologyEngine.rashiFromIndex((base.rawValue - 1 + houseNumber - 1) % 12 + 1)
    }

    /// How well a planet can deliver in this birth chart.
    private func strength(_ g: Graha) -> Double {
        guard let p = natal(g) else { return 0 }
        var score = 0.0
        for h in 1...12 where sign(h, from: chart.lagna).lord == g {
            if [1, 5, 9].contains(h) { score += 0.6 }
            if [6, 8, 12].contains(h) { score -= 0.6 }
        }
        let h = house(p.rashi, from: chart.lagna)
        if [1, 4, 5, 7, 9, 10, 11].contains(h) { score += 0.4 }
        if [6, 8, 12].contains(h) { score -= 0.6 }
        switch p.dignityStatus {
        case .exalted, .moolatrikona, .ownSign: score += 0.6
        case .debilitated: score -= 0.8
        default: break
        }
        if combust.contains(g.rawValue) { score -= 0.4 }
        score += yogas.filter { $0.grahas.contains(g) }.reduce(0) { $0 + $1.weight }
        // Navamsha (D9) shows whether the birth-chart promise holds up
        let exaltation: [Graha: Int] = [.sun: 1, .moon: 2, .mars: 10, .mercury: 6, .jupiter: 4, .venus: 12, .saturn: 7]
        if let high = exaltation[g] {
            let ninth = VedicAstrologyEngine.navamshaRashi(for: p.siderealLongitude)
            if ninth.rawValue == high || ninth.lord == g { score += 0.3 }
            if ninth.rawValue == (high + 5) % 12 + 1 { score -= 0.4 }
        }
        return score
    }

    /// Mahadasha, Antardasha and Pratyantardasha lords with their weights.
    private func dashaLords(_ date: Date) -> [(Graha, Double)] {
        func running(_ list: [DashaSlot]) -> DashaSlot? { list.first { $0.startDate <= date && date < $0.endDate } }
        guard let maha = running(chart.mahadashas),
              let antar = running(VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")) else { return [] }
        var lords = [(maha.lord, 0.8), (antar.lord, 1.0)]
        if let pratyantar = running(VedicAstrologyEngine.subPeriods(for: antar, childLevelName: "Pratyantar")) {
            lords.append((pratyantar.lord, 0.6))
        }
        return lords
    }

    /// Favourable houses from the natal Moon, each with its vedha (obstruction) house.
    private func gocharTable(_ g: Graha) -> [Int: Int] {
        switch g {
        case .sun: return [3: 9, 6: 12, 10: 4, 11: 5]
        case .moon: return [1: 5, 3: 9, 6: 12, 7: 2, 10: 4, 11: 8]
        case .mars, .saturn, .rahu, .ketu: return [3: 12, 6: 9, 11: 5]
        case .mercury: return [2: 5, 4: 3, 6: 9, 8: 1, 10: 8, 11: 12]
        case .jupiter: return [2: 12, 5: 4, 7: 3, 9: 10, 11: 8]
        case .venus: return [1: 8, 2: 7, 3: 1, 4: 10, 5: 9, 8: 5, 9: 11, 11: 6, 12: 3]
        }
    }

    /// Effects that colour every area: gochar, Sade Sati and pressure on the Moon and Lagna.
    private func climate(_ sky: [PlanetPosition], daily: Bool) -> Double {
        var score = 0.0
        for p in sky where daily || p.graha != .moon {
            let h = house(p.rashi, from: chart.moonRashi)
            let weight: Double = p.graha == .saturn || p.graha == .jupiter ? 0.7 : (p.graha == .moon ? 0.8 : 0.25)
            let table = gocharTable(p.graha)
            if let vedha = table[h] {
                let blocked = sky.contains { $0.graha != p.graha && $0.graha != .moon && house($0.rashi, from: chart.moonRashi) == vedha }
                score += blocked ? 0 : weight
            } else {
                score -= weight * 0.6
            }
            // A transit gives more where the planet has its own Ashtakavarga points
            if let points = bhinna[p.graha] { score += Double(points[p.rashi.rawValue - 1] - 4) * weight * 0.25 }
            if p.graha == .saturn {
                if [12, 1, 2].contains(h) { score -= h == 1 ? 1.5 : 1.0 } // Sade Sati
                if h == 8 { score -= 1.2 } // Ashtama Shani
                if h == 4 { score -= 0.8 } // Kantaka Shani
            }
            for target in [chart.moonRashi, chart.lagna] where aspects(p.graha, from: p.rashi, to: target) {
                if p.graha == .jupiter { score += 0.5 }
                if p.graha == .saturn || p.graha == .rahu { score -= 0.5 }
                if p.graha == .mars || p.graha == .ketu { score -= 0.25 }
            }
        }
        return score
    }

    // Remember results so a screen redraw does not repeat the same calculations
    private static var samples: [String: [Double]] = [:]
    private static var reports: [String: ([Int], Set<String>, [Graha: [Int]])] = [:]

    private static func key(_ chart: ComputedChart) -> String {
        "\(chart.profile.birthDate.timeIntervalSince1970) \(chart.profile.latitude) \(chart.profile.longitude) \(chart.ayanamsa) \(chart.profile.houseSystemMode) \(UserDefaults.standard.bool(forKey: "trueNode"))"
    }

    private func sample(_ date: Date, daily: Bool) -> [Double] {
        let id = "\(Self.key(chart)) \(useNadi) \(daily) \(date.timeIntervalSince1970)"
        if let saved = Self.samples[id] { return saved }
        if Self.samples.count > 5000 { Self.samples.removeAll() }
        let result = calculate(date, daily: daily)
        Self.samples[id] = result
        return result
    }

    private func calculate(_ date: Date, daily: Bool) -> [Double] {
        let sky = VedicAstrologyEngine.todayTransits(for: chart, on: date)
        let lords = dashaLords(date)
        let common = climate(sky, daily: daily)
        let jupiter = sky.first { $0.graha == .jupiter }
        let saturn = sky.first { $0.graha == .saturn }

        return LifeArea.allCases.map { area in
            var score = common
            // Each area is judged from both the Lagna and the Moon chart
            let targets = area.info.houses.flatMap { [sign($0, from: chart.lagna), sign($0, from: chart.moonRashi)] }

            for (i, (lord, weight)) in lords.enumerated() {
                guard let p = natal(lord) else { continue }
                let linked = targets.contains { $0.lord == lord || aspects(lord, from: p.rashi, to: $0) }
                score += weight * strength(lord) * (linked ? 1.5 : 0.7)
                // A sub-period lord placed 6th, 8th or 12th from the one above it brings friction
                if i > 0, let above = natal(lords[i - 1].0), [6, 8, 12].contains(house(p.rashi, from: above.rashi)) {
                    score -= weight * 0.7
                }
                for t in sky where (t.graha == .saturn || t.graha == .jupiter || t.graha == .rahu)
                    && aspects(t.graha, from: t.rashi, to: p.rashi) {
                    score += (t.graha == .jupiter ? 0.4 : -0.4) * weight
                }
            }
            if let j = jupiter, let s = saturn {
                let both = targets.contains { aspects(.jupiter, from: j.rashi, to: $0) && aspects(.saturn, from: s.rashi, to: $0) }
                if both { score += 0.6 } // double transit activates the area
                for p in [j, s] where targets.contains(p.rashi) {
                    let points = bindus[p.rashi.rawValue - 1]
                    score += points >= 30 ? 0.5 : (points <= 25 ? -0.5 : 0)
                }
            }
            if useNadi { score += nadi(area, sky) }
            return score
        }
    }

    /// Simplified Bhrigu Nandi Nadi: slow planets in the 1st, 5th, 7th or 9th sign from the area's natal significator.
    private func nadi(_ area: LifeArea, _ sky: [PlanetPosition]) -> Double {
        let karaka: Graha
        switch area {
        case .career: karaka = .saturn
        case .money, .relationships: karaka = .venus
        case .travel: karaka = .rahu
        case .ease: karaka = .moon
        }
        guard let natal = chart.planets.first(where: { $0.graha == karaka }) else { return 0 }
        return sky.reduce(0) { total, p in
            guard [1, 5, 7, 9].contains(house(p.rashi, from: natal.rashi)) else { return total }
            switch p.graha {
            case .jupiter: return total + 0.8
            case .saturn, .rahu, .ketu: return total - 0.4
            default: return total
            }
        }
    }

    private typealias Usual = [(mean: Double, spread: Double)]
    private static var cache: [String: Usual] = [:]

    /// What is typical for this chart over 12 years, so colours show how a period differs from it.
    private func usual(daily: Bool) -> Usual {
        let thisYear = Calendar(identifier: .gregorian).component(.year, from: Date())
        let key = "\(chart.profile.birthDate.timeIntervalSince1970) \(chart.profile.latitude) \(chart.profile.longitude) \(chart.ayanamsa) \(chart.profile.houseSystemMode) v4 \(useNadi) \(daily) \(thisYear)"
        if let saved = Self.cache[key] { return saved }
        guard let start = Calendar(identifier: .gregorian).date(from: DateComponents(year: thisYear - 6, month: 1, day: 1, hour: 12)) else { return [] }
        // 31-day steps also move through different Moon positions
        let samples = (0..<141).map { sample(start.addingTimeInterval(Double($0) * 31 * 86400), daily: daily) }
        let columns = LifeArea.allCases.indices.map { i in samples.map { $0[i] } }
            + [samples.map { $0.reduce(0, +) / Double($0.count) }] // last column: all areas together
        let result: Usual = columns.map { values in
            let mean = values.reduce(0, +) / Double(values.count)
            let variance = values.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(values.count)
            return (mean, max(0.3, variance.squareRoot()))
        }
        Self.cache[key] = result
        return result
    }

    private func build(_ samples: [[Double]], daily: Bool = false) -> Forecast {
        let all = samples.map { $0.reduce(0, +) / Double($0.count) }.reduce(0, +) / Double(max(1, samples.count))
        let whole = usual(daily: daily)[LifeArea.allCases.count]
        return Forecast(areas: LifeArea.allCases.enumerated().map { i, a -> (area: LifeArea, score: Double) in
            let raw = samples.map { $0[i] }.reduce(0, +) / Double(max(1, samples.count))
            let base = usual(daily: daily)[i]
            return (a, (raw - base.mean) / (base.spread * 0.6))
        }, total: (all - whole.mean) / (whole.spread * 0.6))
    }

    func day(_ date: Date) -> Forecast { build([sample(date, daily: true)], daily: true) }

    /// Four points across the month, so a mid-month change is not missed.
    func month(_ date: Date) -> Forecast {
        let cal = Calendar(identifier: .gregorian)
        var c = cal.dateComponents([.year, .month], from: date)
        return build([3, 10, 17, 24].compactMap { d -> [Double]? in
            c.day = d
            return cal.date(from: c).map { sample($0, daily: false) }
        })
    }

    func year(_ year: Int) -> [(date: Date, forecast: Forecast)] {
        (1...12).compactMap { m in
            Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: m, day: 15))
                .map { ($0, month($0)) }
        }
    }
}

// MARK: - Dasha traffic lights

extension ForecastEngine {
    /// Birth-chart rating of a period. `lords` runs from the major period downwards.
    func periodRating(_ lords: [Graha]) -> (level: Level, advice: String) {
        guard let last = lords.last, let p = natal(last) else { return (.mixed, "") }
        var score = 0.0
        for (i, lord) in lords.enumerated() {
            let weight = i == lords.count - 1 ? 1.0 : 0.5
            score += weight * strength(lord)
            if i > 0, let own = natal(lord), let above = natal(lords[i - 1]),
               [6, 8, 12].contains(house(own.rashi, from: above.rashi)) { score -= 0.5 }
        }
        let topics = ["health and self", "savings and family", "effort and siblings", "home and mother",
                      "study and children", "work load, debts and health", "partnership", "sudden change",
                      "learning and guidance", "career", "income and friends", "expenses and rest"]
        let topic = topics[house(p.rashi, from: chart.lagna) - 1]
        let level: Level = score >= 0.6 ? .good : (score <= -0.6 ? .careful : .mixed)
        switch level {
        case .good: return (level, "Do: take initiative in \(topic). Avoid: letting the chance drift.")
        case .mixed: return (level, "Do: plan around \(topic). Avoid: big promises before checking.")
        case .careful: return (level, "Do: protect \(topic) and keep routines. Avoid: avoidable risks and rushed decisions.")
        }
    }
}
