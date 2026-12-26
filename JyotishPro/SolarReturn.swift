import Foundation

/// Varsha Pravesh: the moment the Sun returns to its birth position.
struct SolarReturn {
    let date: Date
    let lagna: Rashi
    let muntha: Rashi
    let munthaHouse: Int

    var summary: String {
        [1, 2, 3, 5, 9, 10, 11].contains(munthaHouse)
            ? "Muntha falls in a supportive house, so this birthday year favours moving forward."
            : "Muntha falls in a testing house, so plan patiently in this birthday year."
    }

    static func moment(for chart: ComputedChart, year: Int) -> Date {
        let cal = Calendar(identifier: .gregorian)
        let age = year - cal.component(.year, from: chart.profile.birthDate)
        var date = chart.profile.birthDate.addingTimeInterval(Double(age) * 365.2564 * 86400)
        guard let natal = chart.planets.first(where: { $0.graha == .sun })?.siderealLongitude else { return date }
        for _ in 0..<5 {
            guard let now = VedicAstrologyEngine.todayTransits(for: chart, on: date)
                .first(where: { $0.graha == .sun })?.siderealLongitude else { break }
            let gap = (natal - now + 540).truncatingRemainder(dividingBy: 360) - 180
            date = date.addingTimeInterval(gap / 0.9856 * 86400)
        }
        return date
    }

    /// nil for years before birth.
    static func chart(for chart: ComputedChart, year: Int) -> SolarReturn? {
        let age = year - Calendar(identifier: .gregorian).component(.year, from: chart.profile.birthDate)
        guard age >= 0 else { return nil }
        var profile = chart.profile
        profile.birthDate = moment(for: chart, year: year)
        let annual = VedicAstrologyEngine.calculateChart(for: profile)
        let muntha = VedicAstrologyEngine.rashiFromIndex((chart.lagna.rawValue - 1 + age) % 12 + 1)
        return SolarReturn(date: profile.birthDate, lagna: annual.lagna, muntha: muntha,
                           munthaHouse: (muntha.rawValue - annual.lagna.rawValue + 12) % 12 + 1)
    }
}
