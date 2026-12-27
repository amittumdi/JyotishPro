import SwiftUI

/// Partial Shadbala in virupas (60 = 1 rupa). Not included: Saptavargaja, Cheshta, Drik,
/// and the time-based parts of Kala bala other than Paksha.
struct BalaRow: Identifiable {
    let graha: Graha
    let uccha, positional, dig, paksha, natural, time: Double
    var id: String { graha.rawValue }
    var total: Double { uccha + positional + dig + paksha + natural + time }
}

enum Shadbala {
    static func rows(for chart: ComputedChart) -> [BalaRow] {
        let bridge = SwissEphemerisBridge.shared
        let houses = try? bridge.siderealHouses(jdUT: bridge.julianDayUT(date: chart.profile.birthDate),
                                                latitude: chart.profile.latitude, longitude: chart.profile.longitude)
        let asc = chart.ascendantLongitude
        // Taking the MC relative to the ascendant keeps it independent of the ayanamsa last set.
        let mc = houses.map { asc + $0.siderealMC - $0.siderealAscendant } ?? asc + 270

        func arc(_ a: Double, _ b: Double) -> Double {
            let d = abs(a - b).truncatingRemainder(dividingBy: 360)
            return min(d, 360 - d)
        }
        func lon(_ g: Graha) -> Double { chart.planets.first { $0.graha == g }?.siderealLongitude ?? 0 }
        let phase = arc(lon(.moon), lon(.sun)) / 3
        let waxing = (lon(.moon) - lon(.sun) + 360).truncatingRemainder(dividingBy: 360) < 180
        // Mercury takes on a malefic nature when it shares a sign with a malefic
        let mercurySign = chart.planets.first { $0.graha == .mercury }?.rashi
        let mercuryAfflicted = chart.planets.contains {
            $0.rashi == mercurySign && [.sun, .mars, .saturn, .rahu, .ketu].contains($0.graha)
        }

        // Time strength: day or night (Nathonnata), third of the day (Tribhaga) and weekday (Vara)
        let birth = chart.profile.birthDate
        func sun(_ date: Date) -> (sunrise: Date, sunset: Date) {
            VedicAstrologyEngine.approximateSunriseSunset(for: date, latitude: chart.profile.latitude,
                longitude: chart.profile.longitude, timeZoneIdentifier: chart.profile.timeZoneIdentifier)
        }
        let today = sun(birth)
        let beforeDawn = birth < today.sunrise
        let noon = today.sunrise.addingTimeInterval(today.sunset.timeIntervalSince(today.sunrise) / 2)
        let dayStrength = 60 * max(0, 1 - abs(birth.timeIntervalSince(noon)) / 43200)
        let isDay = birth >= today.sunrise && birth < today.sunset
        let start = isDay ? today.sunrise : (beforeDawn ? sun(birth.addingTimeInterval(-86400)).sunset : today.sunset)
        let end = isDay ? today.sunset : (beforeDawn ? today.sunrise : sun(birth.addingTimeInterval(86400)).sunrise)
        let part = max(0, min(2, Int(birth.timeIntervalSince(start) / (end.timeIntervalSince(start) / 3))))
        let partLord: Graha = (isDay ? [.mercury, .sun, .saturn] : [.moon, .venus, .mars])[part]
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: chart.profile.timeZoneIdentifier) ?? .current
        let weekday = calendar.component(.weekday, from: beforeDawn ? birth.addingTimeInterval(-86400) : birth)
        let weekdayLord: Graha = [.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn][weekday - 1]
        func timeStrength(_ g: Graha) -> Double {
            var value = [.sun, .jupiter, .venus].contains(g) ? dayStrength : (g == .mercury ? 60 : 60 - dayStrength)
            if g == .jupiter || g == partLord { value += 60 }
            if g == weekdayLord { value += 45 }
            return value
        }

        // exaltation point, natural strength
        let table: [(Graha, Double, Double)] = [(.sun, 10, 60), (.moon, 33, 51.43), (.mars, 298, 17.14),
            (.mercury, 165, 25.71), (.jupiter, 95, 34.29), (.venus, 357, 42.86), (.saturn, 200, 8.57)]

        return table.compactMap { g, exalt, natural in
            guard let p = chart.planets.first(where: { $0.graha == g }) else { return nil }
            let female = g == .moon || g == .venus
            var positional = 0.0
            for sign in [p.rashi, VedicAstrologyEngine.navamshaRashi(for: p.siderealLongitude)] {
                if (sign.rawValue % 2 == 0) == female { positional += 15 }
            }
            let fromLagna = (p.rashi.rawValue - chart.lagna.rawValue + 12) % 12
            positional += [60.0, 30, 15][fromLagna % 3] // Kendra, Panaphara, Apoklima
            let third = Int(p.degreeInSign / 10)
            let wanted = female ? 2 : (g == .mercury || g == .saturn ? 1 : 0)
            if third == wanted { positional += 15 }

            let strongest: Double
            switch g {
            case .jupiter, .mercury: strongest = asc
            case .sun, .mars: strongest = mc
            case .saturn: strongest = asc + 180
            default: strongest = mc + 180
            }
            let malefic = g == .sun || g == .mars || g == .saturn
                || (g == .moon && !waxing) || (g == .mercury && mercuryAfflicted)
            let paksha = malefic ? 60 - phase : phase

            return BalaRow(graha: g, uccha: arc(p.siderealLongitude, exalt + 180) / 3, positional: positional,
                           dig: arc(p.siderealLongitude, strongest + 180) / 3, paksha: paksha, natural: natural, time: timeStrength(g))
        }
    }
}
