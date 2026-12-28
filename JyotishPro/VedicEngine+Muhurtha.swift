import Foundation
import MapKit
import Combine
import SwiftUI

// MARK: - Muhurtha / Electional Windows & Gochar Transit Scrubber

enum ChoghadiyaType: String, CaseIterable {
    case amrit = "Amrit (Nectar / Best)"
    case shubh = "Shubh (Auspicious)"
    case labh = "Labh (Gain / Growth)"
    case char = "Char (Movement / Travel)"
    case udveg = "Udveg (Caution / Stress)"
    case kaal = "Kaal (Delay / Caution)"
    case rog = "Rog (Friction / Health)"
    
    var isFavorable: Bool {
        switch self {
        case .amrit, .shubh, .labh, .char: return true
        case .udveg, .kaal, .rog: return false
        }
    }
    
    var shortLabel: String {
        rawValue.components(separatedBy: " ").first ?? rawValue
    }
}

struct MuhurthaWindow: Identifiable {
    let id = UUID()
    let startDate: Date
    let endDate: Date
    let isDaytime: Bool
    let type: ChoghadiyaType
    let qualityScore: Int // 0...100
    let ratingLabel: String
    let note: String
    var isRahuKalam: Bool = false
}

extension VedicAstrologyEngine {
    
    static func swissSunriseSunset(for date: Date, latitude: Double, longitude: Double, timeZoneIdentifier: String) -> (sunrise: Date, sunset: Date)? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .current
        let bridge = SwissEphemerisBridge.shared
        bridge.configureIfNeeded()
        var place = [longitude, latitude, 0.0]

        func event(_ kind: Int32, after start: Date) -> Date? {
            var result = 0.0
            var error = [CChar](repeating: 0, count: 256)
            let code = swe_rise_trans(bridge.julianDayUT(date: start), SE_SUN, nil, SEFLG_SWIEPH, kind,
                                      &place, 0, 0, &result, &error)
            return code == 0 ? Date(timeIntervalSince1970: (result - 2440587.5) * 86400) : nil
        }
        guard let rise = event(SE_CALC_RISE, after: cal.startOfDay(for: date)),
              let set = event(SE_CALC_SET, after: rise) else { return nil }
        return (rise, set)
    }

    /// Sunrise and sunset from Swiss Ephemeris; the formula below is only a fallback for polar days.
    static func approximateSunriseSunset(for date: Date, latitude: Double, longitude: Double, timeZoneIdentifier: String) -> (sunrise: Date, sunset: Date) {
        if let exact = swissSunriseSunset(for: date, latitude: latitude, longitude: longitude, timeZoneIdentifier: timeZoneIdentifier) {
            return exact
        }
        var cal = Calendar(identifier: .gregorian)
        let tz = TimeZone(identifier: timeZoneIdentifier) ?? .current
        cal.timeZone = tz
        
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        let dayOfYear = Double(cal.ordinality(of: .day, in: .year, for: date) ?? 1)
        
        let gamma = (2.0 * .pi / 365.0) * (dayOfYear - 1.0)
        let eqTime = 229.18 * (0.000075 + 0.001868 * cos(gamma) - 0.032077 * sin(gamma)
            - 0.014615 * cos(2.0 * gamma) - 0.040849 * sin(2.0 * gamma))
        let decl = 0.006918 - 0.399912 * cos(gamma) + 0.070257 * sin(gamma)
            - 0.006758 * cos(2.0 * gamma) + 0.000907 * sin(2.0 * gamma)
            - 0.002697 * cos(3.0 * gamma) + 0.00148 * sin(3.0 * gamma)
        
        let latRad = toRad(latitude)
        let zenithRad = toRad(90.833)
        let cosHA = (cos(zenithRad) / (cos(latRad) * cos(decl))) - tan(latRad) * tan(decl)
        let clampedCosHA = max(-1.0, min(1.0, cosHA))
        let haDeg = toDeg(acos(clampedCosHA))
        
        let tzOffsetMinutes = Double(tz.secondsFromGMT(for: date)) / 60.0
        let sunriseMinutesFromMidnight = 720.0 - 4.0 * (longitude + haDeg) - eqTime + tzOffsetMinutes
        let sunsetMinutesFromMidnight = 720.0 - 4.0 * (longitude - haDeg) - eqTime + tzOffsetMinutes
        
        var startOfDay = DateComponents()
        startOfDay.year = comps.year
        startOfDay.month = comps.month
        startOfDay.day = comps.day
        startOfDay.hour = 0
        startOfDay.minute = 0
        startOfDay.second = 0
        let midnight = cal.date(from: startOfDay) ?? date
        
        let sunrise = midnight.addingTimeInterval(max(0, sunriseMinutesFromMidnight) * 60.0)
        let sunset = midnight.addingTimeInterval(max(sunriseMinutesFromMidnight + 60.0, sunsetMinutesFromMidnight) * 60.0)
        return (sunrise, sunset)
    }
    
    /// Classical 1/8th daytime Rahu Kalam slot index (0..7) by weekday (1=Sun..7=Sat)
    static func rahuKalamSlotIndex(forWeekday1To7 weekday: Int) -> Int {
        switch weekday {
        case 1: return 7 // Sunday: 8th eighth (late afternoon)
        case 2: return 1 // Monday: 2nd eighth
        case 3: return 6 // Tuesday: 7th eighth
        case 4: return 4 // Wednesday: 5th eighth
        case 5: return 5 // Thursday: 6th eighth
        case 6: return 3 // Friday: 4th eighth
        default: return 2 // Saturday: 3rd eighth
        }
    }
    
    static func dayChoghadiyaOrder(for weekday1To7: Int) -> [ChoghadiyaType] {
        switch weekday1To7 {
        case 1: return [.udveg, .char, .labh, .amrit, .kaal, .shubh, .rog, .udveg]
        case 2: return [.amrit, .kaal, .shubh, .rog, .udveg, .char, .labh, .amrit]
        case 3: return [.rog, .udveg, .char, .labh, .amrit, .kaal, .shubh, .rog]
        case 4: return [.labh, .amrit, .kaal, .shubh, .rog, .udveg, .char, .labh]
        case 5: return [.shubh, .rog, .udveg, .char, .labh, .amrit, .kaal, .shubh]
        case 6: return [.char, .labh, .amrit, .kaal, .shubh, .rog, .udveg, .char]
        default: return [.kaal, .shubh, .rog, .udveg, .char, .labh, .amrit, .kaal]
        }
    }
    
    static func nightChoghadiyaOrder(for weekday1To7: Int) -> [ChoghadiyaType] {
        let daySeq = dayChoghadiyaOrder(for: weekday1To7)
        return (0..<8).map { offset in daySeq[(offset + 4) % 8] }
    }
    
    static func muhurthaWindows(for chart: ComputedChart, on date: Date = Date()) -> [MuhurthaWindow] {
        var cal = Calendar(identifier: .gregorian)
        let tz = TimeZone(identifier: chart.profile.timeZoneIdentifier) ?? .current
        cal.timeZone = tz
        
        let weekday = cal.component(.weekday, from: date)
        let rkSlot = rahuKalamSlotIndex(forWeekday1To7: weekday)
        
        let (sunrise, sunset) = approximateSunriseSunset(
            for: date,
            latitude: chart.profile.latitude,
            longitude: chart.profile.longitude,
            timeZoneIdentifier: chart.profile.timeZoneIdentifier
        )
        let nextSunrise = approximateSunriseSunset(
            for: date.addingTimeInterval(86400),
            latitude: chart.profile.latitude,
            longitude: chart.profile.longitude,
            timeZoneIdentifier: chart.profile.timeZoneIdentifier
        ).sunrise
        
        let daySpan = max(3600.0, sunset.timeIntervalSince(sunrise)) / 8.0
        let nightSpan = max(3600.0, nextSunrise.timeIntervalSince(sunset)) / 8.0
        
        let transits = todayTransits(for: chart, on: date)
        let moonT = transits.first(where: { $0.graha == .moon })
        let jupT = transits.first(where: { $0.graha == .jupiter })
        let natalMoonLon = chart.planets.first(where: { $0.graha == .moon })?.siderealLongitude ?? 0
        let transitMoonLon = moonT?.siderealLongitude ?? natalMoonLon
        
        let precision = dailyPrecisionTransit(
            for: chart,
            transitMoonRashi: moonT?.rashi ?? chart.moonRashi,
            transitMoonNakshatraIndex0To26: nakshatraIndex(for: transitMoonLon),
            natalMoonNakshatraIndex0To26: nakshatraIndex(for: natalMoonLon),
            transitGraha: .jupiter,
            transitGrahaRashi: jupT?.rashi
        )
        let stations = transitStationAlerts(for: chart, on: date)
        
        var basePenalty = 0
        if precision.isChandrashtama { basePenalty += 28 }
        if !precision.isAuspiciousTara { basePenalty += 16 }
        if !stations.isEmpty { basePenalty += 10 }
        
        var windows: [MuhurthaWindow] = []
        let dayTypes = dayChoghadiyaOrder(for: weekday)
        for i in 0..<8 {
            let t = dayTypes[i]
            let isRK = (i == rkSlot)
            let s = sunrise.addingTimeInterval(Double(i) * daySpan)
            let e = s.addingTimeInterval(daySpan)
            let rkPenalty = isRK ? 24 : 0
            let rawScore = (t.isFavorable ? 84 : 42) - basePenalty - rkPenalty
            let score = max(15, min(96, rawScore))
            let rating = isRK ? "Rahu Kalam Caution" : (score >= 75 ? "Prime Window" : (score >= 55 ? "Usable Window" : "Low / Caution"))
            let note = isRK
                ? "Rahu Kalam slot—avoid launching new agreements or major financial lock-ins."
                : (t.isFavorable
                   ? "\(t.shortLabel) slot aligned with Tara \(precision.taraIndex1To9)\(precision.isChandrashtama ? " (watch Chandrashtama)" : "")."
                   : "\(t.shortLabel) slot—better for routine tasks or review than major lock-ins.")
            windows.append(MuhurthaWindow(startDate: s, endDate: e, isDaytime: true, type: t, qualityScore: score, ratingLabel: rating, note: note, isRahuKalam: isRK))
        }
        
        let nightTypes = nightChoghadiyaOrder(for: weekday)
        for i in 0..<8 {
            let t = nightTypes[i]
            let s = sunset.addingTimeInterval(Double(i) * nightSpan)
            let e = s.addingTimeInterval(nightSpan)
            let rawScore = (t.isFavorable ? 78 : 38) - basePenalty
            let score = max(15, min(92, rawScore))
            let rating = score >= 72 ? "Good Evening/Night" : (score >= 52 ? "Moderate" : "Low / Caution")
            let note = t.isFavorable
                ? "\(t.shortLabel) evening/night window—suited to planning, writing, or personal time."
                : "\(t.shortLabel) evening/night window—favor rest and low-friction routines."
            windows.append(MuhurthaWindow(startDate: s, endDate: e, isDaytime: false, type: t, qualityScore: score, ratingLabel: rating, note: note))
        }
        
        return windows
    }
    
    
}

// MARK: - Actionable Decision Briefs & Tripod Overlaps

extension VedicAstrologyEngine {
    
}

// MARK: - Historical Backtesting Harness

extension VedicAstrologyEngine {
    
}
