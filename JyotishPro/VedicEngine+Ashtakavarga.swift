import Foundation
import MapKit
import Combine
import SwiftUI

// MARK: - High-Precision Ashtakavarga, Shodhana, Tara Bala, Vargottama & Strength Engine

struct GrahaPrecisionProfile: Identifiable {
    let id = UUID()
    let graha: Graha
    let isVargottama: Bool
    let hasDigBala: Bool
    let isCombust: Bool
    let isYogakaraka: Bool
    let vargaBacking: Int // 0...100 across D1, D2, D4, D9, D10
    let strengthScore: Int // 0...100
    let strengthLabel: String
    let bhinnashtakavargaBindus: [Int] // 12 elements (Aries..Pisces)
    let trikonaShodhanaBindus: [Int] // 12 elements after Trikona Shodhana
}

struct AshtakavargaPrecisionReport {
    let sarvashtakavargaBindus: [Int] // 12 elements (Aries..Pisces)
    let shodhanaSarvaBindus: [Int] // After Trikona & Ekadhipatya Shodhana
    let grahaProfiles: [GrahaPrecisionProfile]
    let bhinnaBindus: [Graha: [Int]] // each planet's own points, Aries..Pisces
    let strongRashisSummary: String
    let cautionRashisSummary: String
}

struct DailyPrecisionTransit {
    let taraName: String
    let taraIndex1To9: Int
    let isAuspiciousTara: Bool
    let isChandrashtama: Bool
    let transitRashi: Rashi
    let sarvaBinduInTransitSign: Int
    let bavaBinduInTransitSign: Int
    let qualityRating: String
    let guidanceNote: String
}

extension VedicAstrologyEngine {
    
    static let bavaBeneficHouses: [Graha: [Graha: [Int]]] = [
        .sun: [
            .sun: [1, 2, 4, 7, 8, 9, 10, 11],
            .moon: [3, 6, 10, 11],
            .mars: [1, 2, 4, 7, 8, 9, 10, 11],
            .mercury: [3, 5, 6, 9, 10, 11, 12],
            .jupiter: [5, 6, 9, 11],
            .venus: [6, 7, 12],
            .saturn: [1, 2, 4, 7, 8, 9, 10, 11],
            .rahu: [3, 4, 6, 10, 11, 12]
        ],
        .moon: [
            .sun: [3, 6, 7, 8, 10, 11],
            .moon: [1, 3, 6, 7, 10, 11],
            .mars: [2, 3, 5, 6, 9, 10, 11],
            .mercury: [1, 3, 4, 5, 7, 8, 10, 11],
            .jupiter: [1, 4, 7, 8, 10, 11, 12],
            .venus: [3, 4, 5, 7, 9, 10, 11],
            .saturn: [3, 5, 6, 11],
            .rahu: [3, 6, 10, 11]
        ],
        .mars: [
            .sun: [3, 5, 6, 10, 11],
            .moon: [3, 6, 11],
            .mars: [1, 2, 4, 7, 8, 10, 11],
            .mercury: [3, 5, 6, 11],
            .jupiter: [6, 10, 11, 12],
            .venus: [6, 8, 11, 12],
            .saturn: [1, 4, 7, 8, 9, 10, 11],
            .rahu: [1, 3, 6, 10, 11]
        ],
        .mercury: [
            .sun: [5, 6, 9, 11, 12],
            .moon: [2, 4, 6, 8, 10, 11],
            .mars: [1, 2, 4, 7, 8, 9, 10, 11],
            .mercury: [1, 3, 5, 6, 9, 10, 11, 12],
            .jupiter: [6, 8, 11, 12],
            .venus: [1, 2, 3, 4, 5, 8, 9, 11],
            .saturn: [1, 2, 4, 7, 8, 9, 10, 11],
            .rahu: [1, 2, 4, 6, 8, 10, 11]
        ],
        .jupiter: [
            .sun: [1, 2, 3, 4, 7, 8, 9, 10, 11],
            .moon: [2, 5, 7, 9, 11],
            .mars: [1, 2, 4, 7, 8, 10, 11],
            .mercury: [1, 2, 4, 5, 6, 9, 10, 11],
            .jupiter: [1, 2, 3, 4, 7, 8, 10, 11],
            .venus: [2, 5, 6, 9, 10, 11],
            .saturn: [3, 5, 6, 12],
            .rahu: [1, 2, 4, 5, 6, 7, 9, 10, 11]
        ],
        .venus: [
            .sun: [8, 11, 12],
            .moon: [1, 2, 3, 4, 5, 8, 9, 11, 12],
            .mars: [3, 5, 6, 9, 11, 12],
            .mercury: [3, 5, 6, 9, 11],
            .jupiter: [5, 8, 9, 10, 11],
            .venus: [1, 2, 3, 4, 5, 8, 9, 10, 11],
            .saturn: [3, 4, 5, 8, 9, 10, 11],
            .rahu: [1, 2, 3, 4, 5, 8, 9, 11]
        ],
        .saturn: [
            .sun: [1, 2, 4, 7, 8, 10, 11],
            .moon: [3, 6, 11],
            .mars: [3, 5, 6, 10, 11, 12],
            .mercury: [6, 8, 9, 10, 11, 12],
            .jupiter: [5, 6, 11, 12],
            .venus: [6, 11, 12],
            .saturn: [3, 5, 6, 11],
            .rahu: [1, 3, 4, 6, 10, 11]
        ]
    ]
    
    static let combustionThresholdDegrees: [Graha: Double] = [
        .moon: 12.0,
        .mars: 17.0,
        .mercury: 14.0,
        .jupiter: 11.0,
        .venus: 10.0,
        .saturn: 15.0
    ]
    
    static let taraNames: [String] = [
        "Janma (Birth / Effort)",
        "Sampat (Wealth & Gain)",
        "Vipat (Obstacles / Caution)",
        "Kshema (Well-being & Safety)",
        "Pratyak (Resistance / Delay)",
        "Sadhana (Achievement & Execution)",
        "Naidhana (Strain / Culmination)",
        "Mitra (Support & Harmony)",
        "Parama Mitra (High Favor)"
    ]
    
    /// Applies classical Trikona Shodhana (Fire 0/4/8, Earth 1/5/9, Air 2/6/10, Water 3/7/11)
    static func applyTrikonaShodhana(bindus: [Int]) -> [Int] {
        var out = bindus
        let groups = [[0, 4, 8], [1, 5, 9], [2, 6, 10], [3, 7, 11]]
        for g in groups {
            let minVal = g.map { out[$0] }.min() ?? 0
            for idx in g {
                out[idx] = max(0, out[idx] - minVal)
            }
        }
        return out
    }
    
    /// Applies Ekadhipatya Shodhana (shared sign lords: Mars, Venus, Mercury, Jupiter, Saturn)
    static func applyEkadhipatyaShodhana(trikonaBindus: [Int], planets: [PlanetPosition]) -> [Int] {
        var out = trikonaBindus
        let pairs: [(Int, Int)] = [
            (0, 7),  // Aries & Scorpio (Mars)
            (1, 6),  // Taurus & Libra (Venus)
            (2, 5),  // Gemini & Virgo (Mercury)
            (8, 11), // Sagittarius & Pisces (Jupiter)
            (9, 10)  // Capricorn & Aquarius (Saturn)
        ]
        for (a, b) in pairs {
            let rA = Rashi(rawValue: a + 1)!
            let rB = Rashi(rawValue: b + 1)!
            let hasA = planets.contains { $0.rashi == rA }
            let hasB = planets.contains { $0.rashi == rB }
            if !hasA && !hasB {
                let smaller = min(out[a], out[b])
                out[a] -= smaller
                out[b] -= smaller
            } else {
                // If one is occupied and the other unoccupied, no reduction per classical rule;
                // if both occupied, reduce by minimum of both
                if hasA && hasB {
                    let smaller = min(out[a], out[b])
                    out[a] -= smaller
                    out[b] -= smaller
                }
            }
        }
        return out
    }
    
    static func ashtakavargaPrecisionReport(for chart: ComputedChart) -> AshtakavargaPrecisionReport {
        let varga = multiVargaSnapshot(for: chart)
        let sevenGrahas: [Graha] = [.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn]
        let sunPos = chart.planets.first(where: { $0.graha == .sun })
        
        let kendraLords: Set<Graha> = [1, 4, 7, 10].map { houseLord(house: $0, ascendant: chart.lagna) }.reduce(into: []) { $0.insert($1) }
        let trikonaLords: Set<Graha> = [1, 5, 9].map { houseLord(house: $0, ascendant: chart.lagna) }.reduce(into: []) { $0.insert($1) }
        
        var sarvaTotals = Array(repeating: 0, count: 12)
        var shodhanaSarvaTotals = Array(repeating: 0, count: 12)
        var profiles: [GrahaPrecisionProfile] = []
        var bhinna: [Graha: [Int]] = [:]
        
        for target in sevenGrahas {
            var bavaCounts = Array(repeating: 0, count: 12)
            let tableForTarget = bavaBeneficHouses[target] ?? [:]
            
            for contributor in sevenGrahas {
                guard let cPos = chart.planets.first(where: { $0.graha == contributor }),
                      let houses = tableForTarget[contributor] else { continue }
                for h in houses {
                    let signIdx = ((cPos.rashi.rawValue + h - 2) % 12)
                    bavaCounts[signIdx] += 1
                }
            }
            
            if let lagnaHouses = tableForTarget[.rahu] {
                for h in lagnaHouses {
                    let signIdx = ((chart.lagna.rawValue + h - 2) % 12)
                    bavaCounts[signIdx] += 1
                }
            }
            
            let trikonaCounts = applyTrikonaShodhana(bindus: bavaCounts)
            let ekadhipatyaCounts = applyEkadhipatyaShodhana(trikonaBindus: trikonaCounts, planets: chart.planets)
            
            for i in 0..<12 {
                sarvaTotals[i] += bavaCounts[i]
                shodhanaSarvaTotals[i] += ekadhipatyaCounts[i]
            }
            
            let vp = varga.placements.first(where: { $0.graha == target })
            let d1Pos = chart.planets.first(where: { $0.graha == target })
            let isVargottama = (vp?.d1Rashi == vp?.d9Rashi)
            let isYK = kendraLords.contains(target) && trikonaLords.contains(target)
            let vBacking = vargaBackingScore(for: target, in: varga)
            
            let hasDigBala: Bool = {
                guard let h = d1Pos?.house else { return false }
                switch target {
                case .sun, .mars: return h == 10
                case .moon, .venus: return h == 4
                case .mercury, .jupiter: return h == 1
                case .saturn: return h == 7
                default: return false
                }
            }()
            
            let isCombust = d1Pos?.isCombust ?? checkCombustion(
                graha: target,
                planetLon: d1Pos?.siderealLongitude ?? 0,
                sunLon: sunPos?.siderealLongitude,
                isRetrograde: d1Pos?.isRetrograde ?? false
            )
            
            var score = 46
            if d1Pos?.dignityStatus == .exalted { score += 20 }
            else if d1Pos?.dignityStatus == .moolatrikona { score += 17 }
            else if d1Pos?.dignityStatus == .ownSign { score += 14 }
            else if d1Pos?.dignityStatus == .debilitated { score -= 18 }
            if isYK { score += 10 }
            if isVargottama { score += 10 }
            if hasDigBala { score += 8 }
            if d1Pos?.isRetrograde == true { score += 5 }
            if isCombust { score -= 16 }
            
            // Lagna lord Maitri influence
            let maitriWithLagna = panchadhaMaitriScore(from: chart.lagna.lord, to: target, in: chart.planets)
            score += maitriWithLagna * 3
            
            let d1Idx = max(0, min(11, (d1Pos?.rashi.rawValue ?? 1) - 1))
            if bavaCounts[d1Idx] >= 5 { score += 7 }
            else if bavaCounts[d1Idx] <= 2 { score -= 6 }
            
            let clamped = max(10, min(100, score))
            let label: String
            if clamped >= 75 { label = "Strong / High Yield" }
            else if clamped >= 50 { label = "Balanced / Functional" }
            else { label = "Challenged / Needs Timing" }
            
            bhinna[target] = bavaCounts
            profiles.append(GrahaPrecisionProfile(
                graha: target,
                isVargottama: isVargottama,
                hasDigBala: hasDigBala,
                isCombust: isCombust,
                isYogakaraka: isYK,
                vargaBacking: vBacking,
                strengthScore: clamped,
                strengthLabel: label,
                bhinnashtakavargaBindus: bavaCounts,
                trikonaShodhanaBindus: trikonaCounts
            ))
        }
        
        let strongSigns = sarvaTotals.enumerated()
            .filter { $0.element >= 30 }
            .compactMap { offset, bindu in
                Rashi(rawValue: offset + 1).map { "\($0.name) (\(bindu))" }
            }
        let cautionSigns = sarvaTotals.enumerated()
            .filter { $0.element <= 24 }
            .compactMap { offset, bindu in
                Rashi(rawValue: offset + 1).map { "\($0.name) (\(bindu))" }
            }
        
        return AshtakavargaPrecisionReport(
            sarvashtakavargaBindus: sarvaTotals,
            shodhanaSarvaBindus: shodhanaSarvaTotals,
            grahaProfiles: profiles,
            bhinnaBindus: bhinna,
            strongRashisSummary: strongSigns.isEmpty ? "Balanced 25–29 SAV across signs" : strongSigns.joined(separator: ", "),
            cautionRashisSummary: cautionSigns.isEmpty ? "No low-SAV bottleneck signs" : cautionSigns.joined(separator: ", ")
        )
    }
    
    static func dailyPrecisionTransit(
        for chart: ComputedChart,
        transitMoonRashi: Rashi,
        transitMoonNakshatraIndex0To26: Int,
        natalMoonNakshatraIndex0To26: Int,
        transitGraha: Graha = .jupiter,
        transitGrahaRashi: Rashi? = nil
    ) -> DailyPrecisionTransit {
        let avReport = ashtakavargaPrecisionReport(for: chart)
        
        let nakDiff = ((transitMoonNakshatraIndex0To26 - natalMoonNakshatraIndex0To26) % 27 + 27) % 27
        let taraIdx = (nakDiff % 9) + 1
        let taraTitle = taraNames[taraIdx - 1]
        let auspiciousTaras: Set<Int> = [2, 4, 6, 8, 9]
        let isAuspicious = auspiciousTaras.contains(taraIdx)
        
        let moonHouseFromNatal = houseNumber(rashi: transitMoonRashi, ascendant: chart.moonRashi)
        let isChandrashtama = (moonHouseFromNatal == 8)
        
        let targetSign = transitGrahaRashi ?? transitMoonRashi
        let signIdx = max(0, min(11, targetSign.rawValue - 1))
        let savBindu = avReport.sarvashtakavargaBindus[signIdx]
        let bavaBindu = avReport.grahaProfiles.first(where: { $0.graha == transitGraha })?.bhinnashtakavargaBindus[signIdx] ?? 3
        
        let qualityRating: String
        if isChandrashtama || taraIdx == 3 || taraIdx == 7 {
            qualityRating = "High-Caution Window"
        } else if isAuspicious && savBindu >= 28 && bavaBindu >= 4 {
            qualityRating = "High-Yield / Favorable Window"
        } else {
            qualityRating = "Steady / Measured Window"
        }
        
        let chandraNote = isChandrashtama ? "Chandrashtama active (Moon in 8th from natal Moon)—avoid hasty commitments. " : ""
        let guidanceNote = "\(chandraNote)Tara \(taraIdx): \(taraTitle). \(transitGraha.rawValue) sign \(targetSign.name) holds \(savBindu) SAV & \(bavaBindu) BAV bindus."
        
        return DailyPrecisionTransit(
            taraName: taraTitle,
            taraIndex1To9: taraIdx,
            isAuspiciousTara: isAuspicious,
            isChandrashtama: isChandrashtama,
            transitRashi: targetSign,
            sarvaBinduInTransitSign: savBindu,
            bavaBinduInTransitSign: bavaBindu,
            qualityRating: qualityRating,
            guidanceNote: guidanceNote
        )
    }
}
