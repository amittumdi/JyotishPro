import Foundation

/// Lal Kitab: houses are counted from the Lagna and signs are ignored.
/// Rules are condensed from AstroSage's guide (Sun to Saturn in all houses, Rahu in houses 1 and 2).
/// Ketu and the rest of the Rahu chapter are not yet covered. Only safe, harmless practices are kept.
enum LalKitab {
    struct Practice: Identifiable {
        let graha: Graha
        let house: Int
        let score: Int
        let text: String
        var id: String { graha.rawValue }
    }

    private static let weak: [Graha: Set<Int>] = [
        .sun: [6, 7, 10], .moon: [6, 8, 10, 11, 12], .mars: [4, 8], .mercury: [3, 8, 9, 10, 11, 12],
        .jupiter: [6, 7, 10], .venus: [1, 6, 9], .saturn: [1, 4, 5, 6], .rahu: [8, 9, 11]
    ]
    private static let good: [Graha: Set<Int>] = [
        .sun: [1, 2, 3, 4, 5, 8, 9, 11, 12], .moon: [1, 2, 3, 4, 5, 7, 9], .mars: [1, 2, 3, 5, 6, 7, 9, 10, 11, 12],
        .mercury: [1, 2, 4, 5, 6, 7], .jupiter: [1, 5, 8, 9, 12], .venus: [2, 3, 4, 7, 12],
        .saturn: [2, 3, 7, 8, 9, 10, 11, 12], .rahu: [3, 4, 6]
    ]
    private static let exalted: [Graha: Set<Int>] = [.sun: [1], .moon: [2], .mars: [10], .mercury: [6], .jupiter: [4], .venus: [12], .saturn: [7], .rahu: [3, 6]]
    private static let debilitated: [Graha: Set<Int>] = [.sun: [7], .moon: [8], .mars: [4], .mercury: [12], .jupiter: [10], .venus: [6], .saturn: [1], .rahu: [8, 9, 11]]

    /// "When `graha` is in `house` and any of `others` sits in one of `houses`, add `effect`."
    private typealias Condition = (graha: Graha, house: Int, others: [Graha], houses: Set<Int>, effect: Int)
    private static let conditions: [Condition] = [
        (.sun, 1, [.mars], [5], -1), (.sun, 1, [.saturn], [8], -1), (.sun, 2, [.moon], [6], 1), (.sun, 2, [.ketu], [8, 9], 1),
        (.sun, 2, [.rahu, .mars], [9], 1), (.sun, 2, [.moon], [8], -1), (.sun, 4, [.mercury], [4, 10], 1), (.sun, 4, [.saturn], [7], -1),
        (.sun, 5, [.mars], [1, 8], 1), (.sun, 5, [.jupiter], [10], -1), (.sun, 5, [.saturn], [3], -1), (.sun, 6, [.ketu], [1, 7], 1),
        (.sun, 6, [.mars], [10], -1), (.sun, 7, [.jupiter, .mars, .moon], [2], 1), (.sun, 7, [.mars, .saturn], [2, 12], -1),
        (.sun, 8, [.mercury], [2], -1), (.sun, 9, [.mercury], [5], 1), (.sun, 10, [.saturn], [4], -1), (.sun, 11, [.moon], [5], -1),
        (.sun, 12, [.ketu], [2], 1), (.moon, 2, [.ketu], [12], -1), (.moon, 4, [.jupiter], [6], 1), (.moon, 6, [.mercury], [2, 12], -1),
        (.moon, 8, [.jupiter, .saturn], [2], 1), (.moon, 11, [.ketu], [4], -1), (.mars, 10, [.rahu, .ketu, .saturn, .venus, .moon], [2], -1),
        (.mars, 10, [.saturn], [3], 1), (.mercury, 7, [.saturn], [3], 1), (.jupiter, 1, [.saturn], [9], -1), (.jupiter, 1, [.rahu], [8], -1),
        (.jupiter, 3, [.saturn], [4], -1), (.jupiter, 7, [.mercury], [9], -1), (.jupiter, 10, [.sun], [4], 2),
        (.venus, 4, [.jupiter], [10, 1], -1), (.saturn, 1, [.mercury, .venus, .rahu, .ketu], [7], 2), (.saturn, 7, [.jupiter], [1], 1)
    ]

    // One harmless practice per house, 1 to 12.
    private static let remedies: [Graha: [String]] = [
        .sun: ["Arrange clean water for your household.", "Give something to a place of worship and avoid money disputes.",
               "Keep your mother happy and serve others food.", "Share food with people in need.",
               "Do not put off family duties.", "Keep family customs and feed animals kindly.",
               "Eat less salt and share food before eating.", "Start new work after something sweet and water.",
               "Keep a balance between anger and softness.", "Skip alcohol and avoid wearing black or blue.",
               "Keep a vegetarian, alcohol-free routine.", "Forgive those who have wronged you."],
        .moon: ["Seek your mother's blessing and offer water to others.", "Honour your mother and elderly women.",
                "Offer guests water or milk freely.", "Stay faithful and use money carefully.",
                "Speak gently and serve the public.", "Look after your father's wellbeing.",
                "Keep your mother happy.", "Avoid gambling and remember your ancestors.",
                "Help workers with food or drink.", "Avoid alcohol and late-night heavy meals.",
                "Give generously to others.", "Visit a place of worship and protect your sleep."],
        .mars: ["Accept nothing you have not earned, and stay truthful.", "Help make drinking water available to others.",
                "Be gentle with brothers and avoid arrogance.", "Cool your temper before you answer.",
                "Keep good conduct and plant a tree.", "Share generously with brothers.",
                "Offer sweets to sisters and daughters.", "Seek the blessing of widowed or elderly women.",
                "Respect elder siblings and family customs.", "Keep ancestral property and help childless or disabled people.",
                "Think carefully before selling family property.", "Share something sweet with others."],
        .mercury: ["Skip alcohol and prefer steady work.", "Avoid alcohol and keep family boundaries.",
                   "Keep your teeth and mouth clean and feed birds.", "Help animals with food.",
                   "Care for cows or other animals.", "Begin important work after family blessings.",
                   "Avoid speculation and risky partnerships.", "Keep water for birds on your roof.",
                   "Accept no charms or quick fixes from strangers.", "Keep food simple and give rice to a place of worship.",
                   "Stay away from get-rich schemes.", "Ask advice before starting anything new."],
        .jupiter: ["Serve animals and help people who are excluded.", "Give to charity and repair something in your street.",
                   "Avoid flatterers.", "Serve elders.", "Offer help without expecting gifts.",
                   "Offer something to a place of worship.", "Do not be taken in by showy holy men.",
                   "Plant a peepal tree.", "Visit a place of worship and avoid alcohol.",
                   "Keep promises and give a little daily.", "Water a peepal tree.", "Never give false evidence."],
        .venus: ["Take good advice before acting on attraction.", "Stay faithful and give food to cows.",
                 "Respect your partner.", "Look after mother figures and keep your home clean.",
                 "Stay faithful and respect mother figures.", "Keep your partner comfortable and finish what you start.",
                 "Give grain to charity.", "Do not stand surety for others.",
                 "Work patiently and avoid intoxicants.", "Avoid alcohol and heavy food.",
                 "Give a little on Saturdays.", "Show your partner love and honour."],
        .saturn: ["Avoid alcohol and be kind to animals.", "Visit a place of worship regularly.",
                  "Help dogs or people with eye care.", "Feed birds or cattle.",
                  "Share food at family celebrations.", "Feed a stray dog.",
                  "Stay loyal and care for cattle.", "Keep a calm daily bathing routine.",
                  "Help others without expecting return.", "Offer food to blind people.",
                  "Avoid alcohol and keep good character.", "Live simply and avoid alcohol."],
        .rahu: ["Stay honest with in-laws and give grain to charity.", "Keep cordial relations with your mother."]
    ]

    /// Positive is supportive, negative is weak. Nil where the chapter is not covered.
    static func score(of g: Graha, in chart: ComputedChart) -> (house: Int, score: Int)? {
        func house(_ x: Graha) -> Int? {
            // Whole signs from the Lagna, whatever house system the profile uses
            chart.planets.first { $0.graha == x }.map { ($0.rashi.rawValue - chart.lagna.rawValue + 12) % 12 + 1 }
        }
        guard g != .ketu, let h = house(g) else { return nil }
        var total = (good[g]?.contains(h) == true ? 1 : 0) - (weak[g]?.contains(h) == true ? 1 : 0)
        total += (exalted[g]?.contains(h) == true ? 1 : 0) - (debilitated[g]?.contains(h) == true ? 1 : 0)
        for c in conditions where c.graha == g && c.house == h {
            if c.others.contains(where: { house($0).map(c.houses.contains) == true }) { total += c.effect }
        }
        return (h, total)
    }

    /// Practices for weak planets, with the running dasha lords first.
    static func practices(for chart: ComputedChart, on date: Date = Date()) -> [Practice] {
        let maha = chart.mahadashas.first { $0.startDate <= date && date < $0.endDate }
        let antar = maha.flatMap { m in
            VedicAstrologyEngine.subPeriods(for: m, childLevelName: "Antardasha")
                .first { $0.startDate <= date && date < $0.endDate }
        }
        let running = [antar?.lord, maha?.lord].compactMap { $0 }
        let found = chart.planets.compactMap { p -> Practice? in
            guard let r = score(of: p.graha, in: chart), r.score < 0,
                  let list = remedies[p.graha], r.house <= list.count else { return nil }
            return Practice(graha: p.graha, house: r.house, score: r.score, text: list[r.house - 1])
        }
        return found.sorted {
            (running.firstIndex(of: $0.graha) ?? 9, $0.score) < (running.firstIndex(of: $1.graha) ?? 9, $1.score)
        }
    }
}
