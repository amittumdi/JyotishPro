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

/// Combines dasha, slow transits, Ashtakavarga and (for a day) the Moon. Weights are this app's own.
struct ForecastEngine {
    let chart: ComputedChart
    private let bindus: [Int]
    private let useNadi: Bool

    init(chart: ComputedChart, useNadi: Bool = true) {
        self.chart = chart
        self.useNadi = useNadi
        bindus = VedicAstrologyEngine.ashtakavargaPrecisionReport(for: chart).sarvashtakavargaBindus
    }

    private func house(_ r: Rashi, from base: Rashi) -> Int { (r.rawValue - base.rawValue + 12) % 12 + 1 }

    private func touches(_ g: Graha, at h: Int, _ target: Int) -> Bool {
        let reach: [Int] = g == .mars ? [1, 4, 7, 8] : g == .jupiter ? [1, 5, 7, 9] : g == .saturn ? [1, 3, 7, 10] : [1, 7]
        return reach.contains((target - h + 12) % 12 + 1)
    }

    private func dashaLords(_ date: Date) -> [(Graha, Double)] {
        guard let maha = chart.mahadashas.first(where: { $0.startDate <= date && date < $0.endDate }),
              let antar = VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")
                .first(where: { $0.startDate <= date && date < $0.endDate }) else { return [] }
        var lords = [(maha.lord, 0.7), (antar.lord, 1.0)]
        if let pratyantar = VedicAstrologyEngine.subPeriods(for: antar, childLevelName: "Pratyantar")
            .first(where: { $0.startDate <= date && date < $0.endDate }) {
            lords.append((pratyantar.lord, 0.9))
        }
        return lords
    }

    private func sample(_ date: Date, daily: Bool) -> [Double] {
        let sky = VedicAstrologyEngine.todayTransits(for: chart, on: date)
        let lords = dashaLords(date)
        let common = gochar(sky)
        return LifeArea.allCases.map { area in
            let houses = area.info.houses
            var score = 0.0
            for (lord, weight) in lords {
                guard let p = chart.planets.first(where: { $0.graha == lord }) else { continue }
                let h = house(p.rashi, from: chart.lagna)
                let linked = houses.contains { target in
                    touches(lord, at: h, target) || VedicAstrologyEngine.rashiFromIndex((chart.lagna.rawValue + target - 2) % 12 + 1).lord == lord
                }
                if linked { score += ([6, 8, 12].contains(h) || p.dignityStatus == .debilitated) ? -weight : weight }
            }
            for p in sky where p.graha == .jupiter || p.graha == .saturn {
                let h = house(p.rashi, from: chart.lagna)
                if houses.contains(where: { touches(p.graha, at: h, $0) }) {
                    score += p.graha == .jupiter ? 1 : -0.5
                    let points = bindus[p.rashi.rawValue - 1]
                    if points >= 30 { score += 0.5 } else if points <= 25 { score -= 0.5 }
                }
                if p.graha == .saturn && [12, 1, 2].contains(house(p.rashi, from: chart.moonRashi)) { score -= 0.5 }
            }
            if useNadi { score += nadi(area, sky) }
            score += common
            if daily, let moon = sky.first(where: { $0.graha == .moon }) {
                let h = house(moon.rashi, from: chart.moonRashi)
                score += [1, 3, 6, 7, 10, 11].contains(h) ? 0.7 : (h == 8 ? -2 : -0.3)
                if let birth = chart.planets.first(where: { $0.graha == .moon }) {
                    let count = (VedicAstrologyEngine.nakshatraIndex(for: moon.siderealLongitude)
                        - VedicAstrologyEngine.nakshatraIndex(for: birth.siderealLongitude) + 27) % 9 + 1
                    score += [3, 5, 7].contains(count) ? -0.8 : (count == 1 ? 0 : 0.5)
                }
            }
            return score
        }
    }

    /// Classical transit houses counted from the natal Moon. Sun and Mars move fast enough to separate months.
    private func gochar(_ sky: [PlanetPosition]) -> Double {
        sky.reduce(0) { total, p in
            let h = house(p.rashi, from: chart.moonRashi)
            switch p.graha {
            case .sun: return total + ([3, 6, 10, 11].contains(h) ? 0.4 : -0.3)
            case .mars: return total + ([3, 6, 11].contains(h) ? 0.5 : -0.3)
            case .jupiter: return total + ([2, 5, 7, 9, 11].contains(h) ? 0.6 : -0.3)
            case .saturn: return total + ([3, 6, 11].contains(h) ? 0.5 : -0.3)
            default: return total
            }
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
        let key = "\(chart.profile.birthDate.timeIntervalSince1970) \(chart.profile.latitude) \(chart.profile.longitude) \(chart.ayanamsa) \(chart.profile.houseSystemMode) \(useNadi) \(daily) \(thisYear)"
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
