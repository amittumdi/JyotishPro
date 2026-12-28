import Foundation

/// Lal Kitab placement check: houses are counted from the Lagna, signs are ignored.
/// House ratings follow AstroSage's Lal Kitab guide. Practices are reworded and limited to safe, simple ones.
enum LalKitab {
    struct Practice: Identifiable {
        let graha: Graha
        let house: Int
        let text: String
        var id: String { graha.rawValue }
    }

    // Houses the guide calls weak for each planet. Ketu is not rated yet.
    private static let weakHouses: [Graha: Set<Int>] = [
        .sun: [6, 7, 10], .moon: [6, 8, 10, 11, 12], .mars: [4, 8], .mercury: [3, 8, 9, 10, 11, 12],
        .jupiter: [6, 7, 10], .venus: [1, 6, 9], .saturn: [1, 4, 5, 6], .rahu: [8, 9, 11]
    ]

    private static let practice: [Graha: String] = [
        .sun: "Speak truthfully, keep anger in check and skip alcohol.",
        .moon: "Look after your mother or an elder, and offer others water freely.",
        .mars: "Be gentle with brothers and close friends, and share something sweet.",
        .mercury: "Avoid speculation, and ask a second opinion before starting something important.",
        .jupiter: "Respect elders and teachers, and water a tree.",
        .venus: "Treat your partner with respect and keep your surroundings clean.",
        .saturn: "Help someone who does hard manual work, and feed a stray dog.",
        .rahu: "Keep dealings honest and stay on good terms with your mother."
    ]

    /// Practices for weakly placed planets, with the running dasha lords first.
    static func practices(for chart: ComputedChart, on date: Date = Date()) -> [Practice] {
        let maha = chart.mahadashas.first { $0.startDate <= date && date < $0.endDate }
        let antar = maha.flatMap { m in
            VedicAstrologyEngine.subPeriods(for: m, childLevelName: "Antardasha")
                .first { $0.startDate <= date && date < $0.endDate }
        }
        let running = [antar?.lord, maha?.lord].compactMap { $0 }
        let found = chart.planets.compactMap { p -> Practice? in
            // Always count whole signs from the Lagna, whatever house system the profile uses
            let house = (p.rashi.rawValue - chart.lagna.rawValue + 12) % 12 + 1
            guard weakHouses[p.graha]?.contains(house) == true, let text = practice[p.graha] else { return nil }
            return Practice(graha: p.graha, house: house, text: text)
        }
        return found.sorted { (running.firstIndex(of: $0.graha) ?? 9) < (running.firstIndex(of: $1.graha) ?? 9) }
    }
}
