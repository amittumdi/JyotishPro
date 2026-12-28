import Foundation
import MapKit
import Combine
import SwiftUI

// MARK: - Tripod Coupling (Dasha + Gochar + SAV/Vedha/Moon) & Life-Area Scoring

struct LifeAreaScore: Identifiable {
    let id = UUID()
    let area: String
    let confidencePercent: Int // 25...95
    let posture: String
    let drivers: [String]
}

struct TripodEvaluation {
    let area: String
    let dashaLord: Graha?
    let dashaConnected: Bool
    let gocharSupportDelta: Int
    let hasVedhaObstruction: Bool
    let moonTaraSupportDelta: Int
    let savAverage: Int
    let signalAlignmentLabel: String
    let drivers: [String]
}

extension VedicAstrologyEngine {
    
    static func targetHouses(forArea area: String) -> Set<Int> {
        let lower = area.lowercased()
        if lower.contains("wealth") { return [2, 5, 9, 11] }
        if lower.contains("partner") || lower.contains("harmony") { return [1, 4, 5, 7, 11] }
        if lower.contains("travel") || lower.contains("reloc") { return [3, 4, 9, 12] }
        return [1, 6, 10, 11] // Career & Leadership
    }
    
    static func grahaAspectsHouse(graha: Graha, fromHouse: Int, targetHouse: Int) -> Bool {
        if fromHouse == targetHouse { return true }
        var offsets = [7]
        switch graha {
        case .mars: offsets.append(contentsOf: [4, 8])
        case .jupiter: offsets.append(contentsOf: [5, 9])
        case .saturn: offsets.append(contentsOf: [3, 10])
        default: break
        }
        let targets = offsets.map { ((fromHouse + $0 - 2) % 12) + 1 }
        return targets.contains(targetHouse)
    }
    
    /// Checks classical Vedha (obstruction) when Jupiter or Saturn transits key houses
    static func hasTransitVedha(transitGraha: Graha, house: Int, transits: [PlanetPosition]) -> Bool {
        let vedhaMap: [Graha: [Int: Int]] = [
            .jupiter: [1: 5, 2: 12, 3: 11, 4: 10, 5: 1, 6: 8, 7: 7, 8: 6, 9: 9, 10: 4, 11: 3, 12: 2],
            .saturn: [3: 12, 6: 9, 11: 5]
        ]
        guard let obstructedByHouse = vedhaMap[transitGraha]?[house] else { return false }
        return transits.contains { $0.graha != transitGraha && $0.house == obstructedByHouse }
    }
    
    static func houseAspectStrength(graha: Graha, fromHouse: Int, targetHouse: Int) -> Double {
        if fromHouse == targetHouse { return 1.0 }
        if grahaAspectsHouse(graha: graha, fromHouse: fromHouse, targetHouse: targetHouse) {
            // Classical special aspects (Ju 5/9, Sa 3/10, Ma 4/8) vs 7th opposition
            let offset = ((targetHouse - fromHouse + 12) % 12) + 1
            if offset == 7 { return 0.75 }
            return 0.85
        }
        return 0.0
    }

    static func tripodEvaluation(
        for chart: ComputedChart,
        area: String,
        on date: Date = Date()
    ) -> TripodEvaluation {
        let av = ashtakavargaPrecisionReport(for: chart)
        let transits = todayTransits(for: chart, on: date)
        let keyHouses = targetHouses(forArea: area)
        
        func savForHouse(_ h: Int) -> Int {
            let r = rashiFromIndex(chart.lagna.rawValue + h - 1)
            return av.sarvashtakavargaBindus[max(0, min(11, r.rawValue - 1))]
        }
        
        // 1. Active Mahadasha / Antardasha / Pratyantardasha link & natal strength
        let activeMaha = chart.mahadashas.first(where: { date >= $0.startDate && date <= $0.endDate })
        let activeAntar = activeMaha.flatMap { m in
            subPeriods(for: m, childLevelName: "Antardasha").first(where: { date >= $0.startDate && date <= $0.endDate })
        }
        let activePrat = activeAntar.flatMap { a in
            subPeriods(for: a, childLevelName: "Pratyantardasha").first(where: { date >= $0.startDate && date <= $0.endDate })
        }
        let dashaLord = activeAntar?.lord ?? activeMaha?.lord
        let pratLord = activePrat?.lord
        
        let lordProfile = dashaLord.flatMap { g in av.grahaProfiles.first(where: { $0.graha == g }) }
        let lordStrengthFactor = Double(lordProfile?.strengthScore ?? 55) / 100.0
        
        let dashaConnected: Bool = {
            guard let lord = dashaLord else { return false }
            let ownsTarget = keyHouses.contains { houseLord(house: $0, ascendant: chart.lagna) == lord }
            let natalPos = chart.planets.first(where: { $0.graha == lord })
            let placedOrAspects = natalPos.map { pos in
                keyHouses.contains(pos.house) || keyHouses.contains { grahaAspectsHouse(graha: lord, fromHouse: pos.house, targetHouse: $0) }
            } ?? false
            let pratSupports = pratLord.map { pLord in
                keyHouses.contains { houseLord(house: $0, ascendant: chart.lagna) == pLord }
            } ?? false
            return ownsTarget || placedOrAspects || pratSupports
        }()
        
        let rawDashaDelta: Double = dashaConnected
            ? (5.0 + (lordStrengthFactor * 5.0))
            : (-4.5 + ((lordStrengthFactor - 0.5) * 3.0))
        let dashaDelta = Int(rawDashaDelta.rounded())
        
        // 2. Gochar Jupiter, Saturn, Rahu/Ketu aspects + Vedha + Retrograde/Station modifier
        let jupT = transits.first(where: { $0.graha == .jupiter })
        let satT = transits.first(where: { $0.graha == .saturn })
        let rahuT = transits.first(where: { $0.graha == .rahu })
        let ketuT = transits.first(where: { $0.graha == .ketu })
        let jupH = jupT?.house ?? 9
        let satH = satT?.house ?? 4
        let rahuH = rahuT?.house ?? 3
        let ketuH = ketuT?.house ?? 9
        
        let jupAspectPeak = keyHouses.map { houseAspectStrength(graha: .jupiter, fromHouse: jupH, targetHouse: $0) }.max() ?? 0.0
        let satAspectPeak = keyHouses.map { houseAspectStrength(graha: .saturn, fromHouse: satH, targetHouse: $0) }.max() ?? 0.0
        let nodalHit = keyHouses.contains(rahuH) || keyHouses.contains(ketuH)
        
        let jupVedha = hasTransitVedha(transitGraha: .jupiter, house: jupH, transits: transits)
        let satVedha = hasTransitVedha(transitGraha: .saturn, house: satH, transits: transits)
        let vedhaHit = jupVedha || satVedha
        
        var gocharFloat = 0.0
        if jupAspectPeak > 0 {
            let vedhaFactor = jupVedha ? 0.45 : 1.0
            let retroFactor = (jupT?.isRetrograde == true) ? 0.85 : 1.0
            gocharFloat += 8.5 * jupAspectPeak * vedhaFactor * retroFactor
        }
        if satAspectPeak > 0 {
            let isCareerOrWealth = keyHouses.contains(10) || keyHouses.contains(11) || keyHouses.contains(2)
            let satBase = isCareerOrWealth ? 3.5 : -4.5
            let vedhaAdj = satVedha ? 0.6 : 1.0
            gocharFloat += satBase * satAspectPeak * vedhaAdj
        }
        if nodalHit {
            gocharFloat += area.lowercased().contains("travel") ? 5.0 : -2.5
        }
        if vedhaHit {
            gocharFloat -= 2.0
        }
        let gocharDelta = Int(gocharFloat.rounded())
        
        // 3. Gochar Moon (Tara Bala + Chandrashtama)
        let moonT = transits.first(where: { $0.graha == .moon })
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
        var moonDelta = 0
        if precision.isChandrashtama { moonDelta -= 10 }
        else if precision.isAuspiciousTara { moonDelta += 5 }
        else if precision.taraIndex1To9 == 3 || precision.taraIndex1To9 == 7 { moonDelta -= 5 }
        
        // 4. Continuous SAV capacity across target houses (baseline 27.5 bindus)
        let savVals = keyHouses.map { Double(savForHouse($0)) }
        let savMean = savVals.isEmpty ? 27.5 : (savVals.reduce(0.0, +) / Double(savVals.count))
        let savAvg = Int(savMean.rounded())
        let savDelta = Int(((savMean - 27.5) * 2.8).rounded())
        
        let positiveCount = [dashaDelta > 0, gocharDelta > 0, savDelta >= 0, moonDelta >= 0].filter { $0 }.count
        let alignmentLabel: String
        if positiveCount >= 3 {
            alignmentLabel = "Multi-Method Confluence"
        } else if positiveCount == 2 {
            alignmentLabel = "Mixed / Selective Alignment"
        } else {
            alignmentLabel = "Conflicting / Caution Signals"
        }
        
        let pratSuffix = pratLord.map { "/\($0.shortCode)P" } ?? ""
        let mdAdLabel = dashaLord.map { "\($0.rawValue)\(pratSuffix) (\(dashaConnected ? "Linked" : "Indirect"))" } ?? "Dasha"
        let gocharTag = "Tr Ju H\(jupH)/Sa H\(satH)\(vedhaHit ? " (Vedha)" : "")"
        let moonTag = precision.isChandrashtama ? "Chandrashtama" : "Tara \(precision.taraIndex1To9)"
        
        let drivers = [
            "Dasha: \(mdAdLabel) (\(dashaDelta >= 0 ? "+\(dashaDelta)" : "\(dashaDelta)"))",
            "Gochar: \(gocharTag) (\(gocharDelta >= 0 ? "+\(gocharDelta)" : "\(gocharDelta)"))",
            "SAV \(String(format: "%.1f", savMean)) (\(savDelta >= 0 ? "+\(savDelta)" : "\(savDelta)"))",
            "\(moonTag) (\(moonDelta >= 0 ? "+\(moonDelta)" : "\(moonDelta)"))"
        ]
        
        return TripodEvaluation(
            area: area,
            dashaLord: dashaLord,
            dashaConnected: dashaConnected,
            gocharSupportDelta: gocharDelta,
            hasVedhaObstruction: vedhaHit,
            moonTaraSupportDelta: moonDelta,
            savAverage: savAvg,
            signalAlignmentLabel: alignmentLabel,
            drivers: drivers
        )
    }
    
    static func lifeAreaScores(for chart: ComputedChart, on date: Date = Date()) -> [LifeAreaScore] {
        let areas = ["Career & Leadership", "Wealth & Capital", "Partnership & Harmony", "Travel & Relocation"]
        return areas.map { area in
            let tripod = tripodEvaluation(for: chart, area: area, on: date)
            let dashaWeight = tripod.dashaConnected ? 7 : -3
            let totalDelta = dashaWeight + tripod.gocharSupportDelta + tripod.moonTaraSupportDelta + ((tripod.savAverage - 27) * 2)
            let score = max(25, min(92, 55 + totalDelta))
            
            let posture: String
            if score >= 72 {
                posture = "High Momentum • \(tripod.signalAlignmentLabel)"
            } else if score >= 52 {
                posture = "Measured • \(tripod.signalAlignmentLabel)"
            } else {
                posture = "Cautious • \(tripod.signalAlignmentLabel)"
            }
            
            return LifeAreaScore(
                area: area,
                confidencePercent: score,
                posture: posture,
                drivers: tripod.drivers
            )
        }
    }
}

// MARK: - Two-Chart Synastry & Compatibility Lens

extension VedicAstrologyEngine {
    
}
