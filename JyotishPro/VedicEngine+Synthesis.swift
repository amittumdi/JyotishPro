import Foundation
import MapKit
import Combine
import SwiftUI

// MARK: - Synthesis Bridge (SAV/BAV + Tara Bala + Double Transit + Retrograde)

struct DoubleTransitWindow {
    let year: Int
    let jupiterHouse: Int
    let saturnHouse: Int
    let activeAntardashaLord: Graha?
    let isPeakActivation: Bool
    let summary: String
}

extension VedicAstrologyEngine {
    
    static func doubleTransitWindowSummary(for chart: ComputedChart, on date: Date = Date()) -> DoubleTransitWindow {
        let year = Calendar(identifier: .gregorian).component(.year, from: date)
        let transits = todayTransits(for: chart, on: date)
        let avReport = ashtakavargaPrecisionReport(for: chart)
        
        let jupPos = transits.first(where: { $0.graha == .jupiter })
        let satPos = transits.first(where: { $0.graha == .saturn })
        
        let jupH = jupPos?.house ?? 9
        let satH = satPos?.house ?? 4
        
        var activeADLord: Graha? = nil
        if let maha = chart.mahadashas.first(where: { date >= $0.startDate && date <= $0.endDate }) {
            let antars = subPeriods(for: maha, childLevelName: "Antardasha")
            activeADLord = antars.first(where: { date >= $0.startDate && date <= $0.endDate })?.lord
        }
        
        let adNatalHouse = activeADLord.flatMap { lord in
            chart.planets.first(where: { $0.graha == lord })?.house
        }
        
        let jupAspects = [1, 5, 7, 9].map { ((jupH + $0 - 2) % 12 + 1) }
        let satAspects = [1, 3, 7, 10].map { ((satH + $0 - 2) % 12 + 1) }
        let sharedHouses = Set(jupAspects).intersection(Set(satAspects)).sorted()
        
        let peakHit = adNatalHouse.map { sharedHouses.contains($0) } ?? !sharedHouses.isEmpty
        
        let jupSav = jupPos.map { avReport.sarvashtakavargaBindus[max(0, min(11, $0.rashi.rawValue - 1))] } ?? 27
        let satSav = satPos.map { avReport.sarvashtakavargaBindus[max(0, min(11, $0.rashi.rawValue - 1))] } ?? 27
        
        let adText = activeADLord.map { "\($0.rawValue) AD (Natal H\(adNatalHouse ?? 0))" } ?? "Active Dasha"
        let sharedText = sharedHouses.isEmpty ? "distinct axes" : "Houses \(sharedHouses.map(String.init).joined(separator: ", "))"
        
        let summary = peakHit
            ? "Double Transit Peak (\(adText)): Jupiter (SAV \(jupSav)) & Saturn (SAV \(satSav)) converge on \(sharedText), amplifying decisive milestones."
            : "Double Transit Split: Jupiter in H\(jupH) (SAV \(jupSav)) and Saturn in H\(satH) (SAV \(satSav)) span \(sharedText); build steady groundwork."
        
        return DoubleTransitWindow(
            year: year,
            jupiterHouse: jupH,
            saturnHouse: satH,
            activeAntardashaLord: activeADLord,
            isPeakActivation: peakHit,
            summary: summary
        )
    }
    
    static func retrogradeTransits(for chart: ComputedChart, on date: Date = Date()) -> [Graha] {
        todayTransits(for: chart, on: date)
            .filter { $0.isRetrograde && $0.graha != .rahu && $0.graha != .ketu }
            .map { $0.graha }
    }
    
    static func precisionDailyDigest(
        for chart: ComputedChart,
        on date: Date = Date(),
        natalMoonNakshatraIndex0To26: Int,
        transitMoonNakshatraIndex0To26: Int,
        enableParashari: Bool = true,
        enableLaalKitaab: Bool = true,
        enableBNN: Bool = true,
        enableVedicNum: Bool = true,
        enableWesternNum: Bool = true
    ) -> DailyGuidanceDigest {
        let base = dailyGuidanceDigest(
            for: chart,
            on: date,
            enableParashari: enableParashari,
            enableLaalKitaab: enableLaalKitaab,
            enableBNN: enableBNN,
            enableVedicNum: enableVedicNum,
            enableWesternNum: enableWesternNum
        )
        
        let transits = todayTransits(for: chart, on: date)
        let moonRashi = transits.first(where: { $0.graha == .moon })?.rashi ?? chart.moonRashi
        let jupRashi = transits.first(where: { $0.graha == .jupiter })?.rashi
        let retro = retrogradeTransits(for: chart, on: date)
        
        let precision = dailyPrecisionTransit(
            for: chart,
            transitMoonRashi: moonRashi,
            transitMoonNakshatraIndex0To26: transitMoonNakshatraIndex0To26,
            natalMoonNakshatraIndex0To26: natalMoonNakshatraIndex0To26,
            transitGraha: .jupiter,
            transitGrahaRashi: jupRashi
        )
        
        let retroNote = retro.isEmpty ? "" : " Vakri active: \(retro.map { $0.rawValue }.joined(separator: ", "))."
        let enhancedMoonNote = "\(base.moonTransitNote) • \(precision.qualityRating) (\(precision.guidanceNote))\(retroNote)"
        
        let enhancedOfficeCaution = precision.isChandrashtama
            ? "\(base.officeCaution) Chandrashtama day: double-check technical sign-offs and avoid high-stakes confrontations."
            : base.officeCaution
        
        let enhancedWealthCaution = (!precision.isAuspiciousTara || precision.isChandrashtama)
            ? "\(base.wealthCaution) Tara \(precision.taraIndex1To9) advises measured pacing on irreversible financial moves."
            : base.wealthCaution
        
        return DailyGuidanceDigest(
            headline: base.headline,
            activeDashaLabel: base.activeDashaLabel,
            moonTransitNote: enhancedMoonNote,
            officeHighlight: base.officeHighlight,
            officeCaution: enhancedOfficeCaution,
            homeHighlight: base.homeHighlight,
            homeCaution: base.homeCaution,
            wealthHighlight: base.wealthHighlight,
            wealthCaution: enhancedWealthCaution
        )
    }
}

// MARK: - Graha Yuddha (Planetary War) & Gochar Station Detection

struct GrahaWarResult: Identifiable {
    let id = UUID()
    let winner: Graha
    let loser: Graha
    let orbDegrees: Double
    let note: String
}

struct TransitStationAlert: Identifiable {
    let id = UUID()
    let graha: Graha
    let rashi: Rashi
    let house: Int
    let isRetrograde: Bool
    let note: String
}

extension VedicAstrologyEngine {
    
    static func grahaYuddhaOutcomes(for chart: ComputedChart) -> [GrahaWarResult] {
        let taraGrahas: [Graha] = [.mars, .mercury, .jupiter, .venus, .saturn]
        let positions = chart.planets.filter { taraGrahas.contains($0.graha) }
        var results: [GrahaWarResult] = []
        
        for i in 0..<positions.count {
            for j in (i + 1)..<positions.count {
                let a = positions[i]
                let b = positions[j]
                let rawDiff = abs(a.siderealLongitude - b.siderealLongitude)
                let orb = min(rawDiff, 360.0 - rawDiff)
                if orb <= 1.0 {
                    let aScore = a.siderealLongitude + (a.graha == .venus ? 1000 : 0) + (a.dignityStatus == .exalted || a.dignityStatus == .ownSign || a.dignityStatus == .moolatrikona ? 500 : 0)
                    let bScore = b.siderealLongitude + (b.graha == .venus ? 1000 : 0) + (b.dignityStatus == .exalted || b.dignityStatus == .ownSign || b.dignityStatus == .moolatrikona ? 500 : 0)
                    let winner = aScore >= bScore ? a : b
                    let loser = aScore >= bScore ? b : a
                    results.append(GrahaWarResult(
                        winner: winner.graha,
                        loser: loser.graha,
                        orbDegrees: orb,
                        note: "\(winner.graha.rawValue) prevails over \(loser.graha.rawValue) within \(String(format: "%.2f°", orb)) in \(a.rashi.name); prioritize \(winner.graha.rawValue) significations."
                    ))
                }
            }
        }
        return results
    }
    
    static func transitStationAlerts(for chart: ComputedChart, on date: Date = Date()) -> [TransitStationAlert] {
        todayTransits(for: chart, on: date)
            .filter { p in
                guard p.graha != .sun && p.graha != .moon && p.graha != .rahu && p.graha != .ketu else { return false }
                let nearSignBoundary = p.degreeInSign <= 1.2 || p.degreeInSign >= 28.8
                return p.isRetrograde || nearSignBoundary
            }
            .map { p in
                let nearBoundary = p.degreeInSign <= 1.2 || p.degreeInSign >= 28.8
                let status = p.isRetrograde && nearBoundary
                    ? "Retrograde near sign edge (\(p.compactDegree))"
                    : (p.isRetrograde ? "Retrograde (Vakri)" : "Sign-edge / Station zone (\(p.compactDegree))")
                return TransitStationAlert(
                    graha: p.graha,
                    rashi: p.rashi,
                    house: p.house,
                    isRetrograde: p.isRetrograde,
                    note: "\(p.graha.rawValue) in \(p.rashi.name) (H\(p.house)): \(status)—expect recalibration rather than rushed lock-in."
                )
            }
    }
}

// MARK: - Vipareeta Raj Yoga Detection

extension VedicAstrologyEngine {
    
    static func vipareetaRajYogas(for chart: ComputedChart) -> [YogaAnalysisItem] {
        let dusthanas: Set<Int> = [6, 8, 12]
        let rules: [(house: Int, name: String, sanskrit: String)] = [
            (6, "Harsha Vipareeta Raj Yoga", "हर्ष विपरीत राज योग"),
            (8, "Sarala Vipareeta Raj Yoga", "सरला विपरीत राज योग"),
            (12, "Vimala Vipareeta Raj Yoga", "विमला विपरीत राज योग")
        ]
        
        var found: [YogaAnalysisItem] = []
        for rule in rules {
            let lord = houseLord(house: rule.house, ascendant: chart.lagna)
            if let pos = chart.planets.first(where: { $0.graha == lord }), dusthanas.contains(pos.house) {
                found.append(YogaAnalysisItem(
                    name: rule.name,
                    sanskritName: rule.sanskrit,
                    involvedGrahas: [lord],
                    statusLabel: "Present (H\(rule.house) Lord \(lord.rawValue) in D1 H\(pos.house))",
                    description: "\(rule.house)th-lord \(lord.rawValue) occupies dusthana H\(pos.house) (\(pos.rashi.name)), turning crisis/friction management and resilience into strength over time.",
                    activePeriods: dashaWindows(for: [lord], in: chart)
                ))
            }
        }
        return found
    }
}
