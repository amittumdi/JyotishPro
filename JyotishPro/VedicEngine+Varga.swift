import Foundation
import MapKit
import Combine
import SwiftUI

// MARK: - Classical Multi-Varga (D1, D2, D4, D9, D10), Manglik & Yoga Engine

struct VargaPlacement {
    let graha: Graha
    let d1Rashi: Rashi
    let d1House: Int
    let moonHouse: Int
    let d2Rashi: Rashi
    let d2House: Int
    let d4Rashi: Rashi
    let d4House: Int
    let d9Rashi: Rashi
    let d9House: Int
    let d10Rashi: Rashi
    let d10House: Int
    let siderealLongitude: Double
    let degreeInSign: Double
    let dignityStatus: DignityStatus
}

struct MultiVargaSnapshot {
    let lagnaD1: Rashi
    let moonD1: Rashi
    let lagnaD2: Rashi
    let lagnaD4: Rashi
    let lagnaD9: Rashi
    let lagnaD10: Rashi
    let placements: [VargaPlacement]
}

extension VedicAstrologyEngine {
    
    static func rashiFromIndex(_ index1To12: Int) -> Rashi {
        let wrapped = ((index1To12 - 1) % 12 + 12) % 12 + 1
        return Rashi(rawValue: wrapped) ?? .aries
    }
    
    static func houseNumber(rashi: Rashi, ascendant: Rashi) -> Int {
        ((rashi.rawValue - ascendant.rawValue + 12) % 12) + 1
    }
    
    /// Classical D9 Navamsha from sidereal longitude (3°20' per pada)
    static func navamshaRashi(for siderealLongitude: Double) -> Rashi {
        let normLon = normalize360(siderealLongitude)
        let baseIdx = Int(floor(normLon / 30.0)) + 1
        let degInSign = normLon.truncatingRemainder(dividingBy: 30.0)
        let padaWidth = 30.0 / 9.0
        let pada = min(8, max(0, Int(floor(degInSign / padaWidth))))
        
        let startOffset: Int
        switch baseIdx {
        case 1, 4, 7, 10: startOffset = 0
        case 2, 5, 8, 11: startOffset = 8
        default: startOffset = 4
        }
        return rashiFromIndex(baseIdx + startOffset + pada)
    }
    
    /// Classical D10 Dashamsha from sidereal longitude (3° per part)
    static func dashamshaRashi(for siderealLongitude: Double) -> Rashi {
        let normLon = normalize360(siderealLongitude)
        let baseIdx = Int(floor(normLon / 30.0)) + 1
        let degInSign = normLon.truncatingRemainder(dividingBy: 30.0)
        let part = min(9, max(0, Int(floor(degInSign / 3.0))))
        let isOdd = (baseIdx % 2 == 1)
        let startIdx = isOdd ? baseIdx : (baseIdx + 8)
        return rashiFromIndex(startIdx + part)
    }
    
    /// Classical D4 Chaturthamsha from sidereal longitude (7°30' per quarter)
    static func chaturthamshaRashi(for siderealLongitude: Double) -> Rashi {
        let normLon = normalize360(siderealLongitude)
        let baseIdx = Int(floor(normLon / 30.0)) + 1
        let degInSign = normLon.truncatingRemainder(dividingBy: 30.0)
        let quarter = min(3, max(0, Int(floor(degInSign / 7.5))))
        let offsets = [0, 3, 6, 9]
        return rashiFromIndex(baseIdx + offsets[quarter])
    }
    
    /// Classical D2 Hora (Parashari rule: Leo = Sun, Cancer = Moon)
    static func horaRashi(for siderealLongitude: Double) -> Rashi {
        let normLon = normalize360(siderealLongitude)
        let baseIdx = Int(floor(normLon / 30.0)) + 1
        let degInSign = normLon.truncatingRemainder(dividingBy: 30.0)
        let isFirstHalf = degInSign < 15.0
        let isOdd = (baseIdx % 2 == 1)
        if isOdd {
            return isFirstHalf ? .leo : .cancer
        } else {
            return isFirstHalf ? .cancer : .leo
        }
    }
    
    static func lagnaLongitude(for chart: ComputedChart) -> Double {
        normalize360(chart.ascendantLongitude)
    }
    
    static func multiVargaSnapshot(for chart: ComputedChart) -> MultiVargaSnapshot {
        let approxLagnaLon = lagnaLongitude(for: chart)
        
        let lagnaD1 = chart.lagna
        let moonD1 = chart.moonRashi
        let lagnaD2 = horaRashi(for: approxLagnaLon)
        let lagnaD4 = chaturthamshaRashi(for: approxLagnaLon)
        let lagnaD9 = navamshaRashi(for: approxLagnaLon)
        let lagnaD10 = dashamshaRashi(for: approxLagnaLon)
        
        let placements: [VargaPlacement] = chart.planets.map { p in
            let d2R = horaRashi(for: p.siderealLongitude)
            let d4R = chaturthamshaRashi(for: p.siderealLongitude)
            let d9R = navamshaRashi(for: p.siderealLongitude)
            let d10R = dashamshaRashi(for: p.siderealLongitude)
            return VargaPlacement(
                graha: p.graha,
                d1Rashi: p.rashi,
                d1House: p.house,
                moonHouse: houseNumber(rashi: p.rashi, ascendant: moonD1),
                d2Rashi: d2R,
                d2House: houseNumber(rashi: d2R, ascendant: lagnaD2),
                d4Rashi: d4R,
                d4House: houseNumber(rashi: d4R, ascendant: lagnaD4),
                d9Rashi: d9R,
                d9House: houseNumber(rashi: d9R, ascendant: lagnaD9),
                d10Rashi: d10R,
                d10House: houseNumber(rashi: d10R, ascendant: lagnaD10),
                siderealLongitude: p.siderealLongitude,
                degreeInSign: p.degreeInSign,
                dignityStatus: p.dignityStatus
            )
        }
        
        return MultiVargaSnapshot(
            lagnaD1: lagnaD1,
            moonD1: moonD1,
            lagnaD2: lagnaD2,
            lagnaD4: lagnaD4,
            lagnaD9: lagnaD9,
            lagnaD10: lagnaD10,
            placements: placements
        )
    }
    
    /// Evaluates how strongly a Graha's natal promise is backed across D1, D2, D4, D9, and D10 (0...100)
    static func vargaBackingScore(for graha: Graha, in varga: MultiVargaSnapshot) -> Int {
        guard let vp = varga.placements.first(where: { $0.graha == graha }) else { return 50 }
        var backing = 40
        if [1, 4, 5, 7, 9, 10, 11].contains(vp.d1House) { backing += 12 }
        if [1, 2, 4, 5, 7, 9, 10, 11].contains(vp.d9House) { backing += 14 }
        if [1, 2, 6, 10, 11].contains(vp.d10House) { backing += 12 }
        if [1, 2, 4, 9, 11].contains(vp.d2House) { backing += 10 }
        if [1, 4, 9, 12].contains(vp.d4House) { backing += 10 }
        if vp.d1Rashi == vp.d9Rashi { backing += 10 }
        return max(15, min(100, backing))
    }
    
    static func moonChartPositions(for chart: ComputedChart) -> [PlanetPosition] {
        let moonRashiIdx = chart.moonRashi.rawValue
        return chart.planets.map { p in
            let moonHouse = ((p.rashi.rawValue - moonRashiIdx + 12) % 12) + 1
            return PlanetPosition(
                graha: p.graha,
                siderealLongitude: p.siderealLongitude,
                rashi: p.rashi,
                degreeInSign: p.degreeInSign,
                house: moonHouse,
                nakshatra: p.nakshatra,
                pada: p.pada,
                dignityLabel: p.dignityLabel,
                dignityStatus: p.dignityStatus,
                isRetrograde: p.isRetrograde,
                isCombust: p.isCombust
            )
        }
    }
    
    static func dashaWindows(for grahas: [Graha], in chart: ComputedChart) -> [String] {
        let df = DateFormatter()
        df.dateFormat = "MMM yyyy"
        let matching = chart.mahadashas.filter { grahas.contains($0.lord) }
        if matching.isEmpty {
            return ["Active across life cycle"]
        }
        return matching.map { slot in
            "\(slot.lord.rawValue) MD (\(df.string(from: slot.startDate)) – \(df.string(from: slot.endDate)))"
        }
    }
    
    static func exaltationSign(for graha: Graha) -> Rashi? {
        switch graha {
        case .sun: return .aries
        case .moon: return .taurus
        case .mars: return .capricorn
        case .mercury: return .virgo
        case .jupiter: return .cancer
        case .venus: return .pisces
        case .saturn: return .libra
        case .rahu, .ketu: return nil
        }
    }
    
    static func isKendra(_ house: Int) -> Bool {
        [1, 4, 7, 10].contains(house)
    }
    
    
    static func houseLord(house: Int, ascendant: Rashi) -> Graha {
        rashiFromIndex(ascendant.rawValue + house - 1).lord
    }
    
    // MARK: - Panchadha Maitri (Naisargika + Tatkalika Friendship) & Hemmed (Kartari) Helpers
    
    /// Natural (Naisargika) relationship: +1 Friend, 0 Neutral, -1 Enemy
    static func naisargikaRelation(from a: Graha, to b: Graha) -> Int {
        if a == b { return 1 }
        let friends: [Graha: Set<Graha>] = [
            .sun: [.moon, .mars, .jupiter],
            .moon: [.sun, .mercury],
            .mars: [.sun, .moon, .jupiter],
            .mercury: [.sun, .venus],
            .jupiter: [.sun, .moon, .mars],
            .venus: [.mercury, .saturn],
            .saturn: [.mercury, .venus]
        ]
        let enemies: [Graha: Set<Graha>] = [
            .sun: [.venus, .saturn],
            .moon: [],
            .mars: [.mercury],
            .mercury: [.moon],
            .jupiter: [.mercury, .venus],
            .venus: [.sun, .moon],
            .saturn: [.sun, .moon, .mars]
        ]
        if friends[a]?.contains(b) == true { return 1 }
        if enemies[a]?.contains(b) == true { return -1 }
        return 0
    }
    
    /// Temporary (Tatkalika) friendship: true if b is in 2, 3, 4, 10, 11, or 12 signs from a
    static func tatkalikaFriend(from a: Graha, to b: Graha, in planets: [PlanetPosition]) -> Bool {
        guard let posA = planets.first(where: { $0.graha == a }),
              let posB = planets.first(where: { $0.graha == b }) else { return false }
        let dist = ((posB.rashi.rawValue - posA.rashi.rawValue + 12) % 12) + 1
        return [2, 3, 4, 10, 11, 12].contains(dist)
    }
    
    /// Compound Panchadha Maitri score (-2 Adhi Shatru to +2 Adhi Mitra)
    static func panchadhaMaitriScore(from a: Graha, to b: Graha, in planets: [PlanetPosition]) -> Int {
        let nat = naisargikaRelation(from: a, to: b)
        let temp = tatkalikaFriend(from: a, to: b, in: planets) ? 1 : -1
        return nat + temp
    }
    
    /// Checks whether a house is hemmed by natural benefics (Shubhakartari) or malefics (Papakartari)
    
    static func generalLifeForecast(for chart: ComputedChart) -> GeneralLifeForecast {
        let varga = multiVargaSnapshot(for: chart)
        let av = ashtakavargaPrecisionReport(for: chart)
        let planets = chart.planets
        
        func vp(_ g: Graha) -> VargaPlacement? {
            varga.placements.first(where: { $0.graha == g })
        }
        func d1(_ g: Graha) -> PlanetPosition? {
            planets.first(where: { $0.graha == g })
        }
        
        let marsV = vp(.mars)
        let jupV = vp(.jupiter)
        let venV = vp(.venus)
        let satV = vp(.saturn)
        let sunV = vp(.sun)
        let rahuV = vp(.rahu)
        let ketuV = vp(.ketu)
        
        // 1. Classical Manglik (Kuja Dosha) across D1 Lagna, D1 Moon, and D9 Navamsha
        let manglikHouses: Set<Int> = [1, 2, 4, 7, 8, 12]
        let marsD1Manglik = marsV.map { manglikHouses.contains($0.d1House) } ?? false
        let marsMoonManglik = marsV.map { manglikHouses.contains($0.moonHouse) } ?? false
        let marsD9Manglik = marsV.map { manglikHouses.contains($0.d9House) } ?? false
        
        let marsInOwnOrExaltedD1 = marsV.map {
            $0.dignityStatus == .exalted || $0.dignityStatus == .ownSign || $0.dignityStatus == .moolatrikona
        } ?? false
        let marsInOwnOrExaltedD9 = marsV.map { $0.d9Rashi == .aries || $0.d9Rashi == .scorpio || $0.d9Rashi == .capricorn } ?? false
        let marsInExemptSignD1 = marsV.map {
            let h = $0.d1House
            let r = $0.d1Rashi
            return (h == 2 && (r == .gemini || r == .virgo)) ||
                   (h == 4 && (r == .aries || r == .scorpio)) ||
                   (h == 7 && (r == .capricorn || r == .cancer)) ||
                   (h == 8 && (r == .scorpio || r == .pisces)) ||
                   (h == 12 && (r == .taurus || r == .libra))
        } ?? false
        let jupiterProtectsMars = (marsV != nil && jupV != nil &&
            (marsV!.d1House == jupV!.d1House ||
             abs(marsV!.d1House - jupV!.d1House) == 4 ||
             abs(marsV!.d1House - jupV!.d1House) == 8 ||
             marsV!.d9House == jupV!.d9House))
        
        let rawDoshaCount = [marsD1Manglik, marsMoonManglik, marsD9Manglik].filter { $0 }.count
        let manglikStatus: String
        let manglikDetail: String
        if rawDoshaCount == 0 {
            manglikStatus = "Non-Manglik (D1, Moon & D9 Clear)"
            manglikDetail = "Mars sits in D1 House \(marsV?.d1House ?? 0), Chandra House \(marsV?.moonHouse ?? 0), and D9 House \(marsV?.d9House ?? 0), outside primary Kuja Dosha houses."
        } else if marsInOwnOrExaltedD1 || marsInOwnOrExaltedD9 || marsInExemptSignD1 || jupiterProtectsMars {
            manglikStatus = "Cancelled / Mitigated Manglik (D1/Moon/D9)"
            manglikDetail = "Mars triggers Kuja Dosha in D1 H\(marsV?.d1House ?? 0) / Moon H\(marsV?.moonHouse ?? 0) / D9 H\(marsV?.d9House ?? 0), but classical cancellation applies via \(marsInOwnOrExaltedD1 || marsInOwnOrExaltedD9 ? "dignified sign placement" : "benefic/sign-exception rules") in D1 (\(marsV?.d1Rashi.name ?? "")) and D9 (\(marsV?.d9Rashi.name ?? ""))."
        } else {
            manglikStatus = "Active Manglik Dosha (D1/Moon/D9)"
            manglikDetail = "Mars occupies Kuja Dosha position in D1 H\(marsV?.d1House ?? 0) (\(marsV?.d1Rashi.name ?? "")), Moon H\(marsV?.moonHouse ?? 0), and D9 H\(marsV?.d9House ?? 0) without full sign cancellation; prioritize patience and aligned partnership timing."
        }
        
        // 2. Foreign Settlement Yoga (D1 H9/H12 + D4 Chaturthamsha + D9 + Rahu/12th Lord)
        let lord9D1 = houseLord(house: 9, ascendant: varga.lagnaD1)
        let lord12D1 = houseLord(house: 12, ascendant: varga.lagnaD1)
        let rahuInForeignD1 = rahuV.map { [3, 4, 7, 8, 9, 12].contains($0.d1House) } ?? false
        let rahuInForeignD4 = rahuV.map { [4, 9, 12].contains($0.d4House) } ?? false
        let d4ForeignCount = varga.placements.filter { [4, 9, 12].contains($0.d4House) && $0.graha != .ketu }.count
        let foreignScore = (rahuInForeignD1 ? 1 : 0) + (rahuInForeignD4 ? 1 : 0) + (d4ForeignCount >= 2 ? 1 : 0) + (varga.lagnaD4 != varga.lagnaD1 ? 1 : 0)
        let foreignSettlementYoga: String
        if foreignScore >= 2 {
            foreignSettlementYoga = "Strong Foreign / Relocation Yoga (D1 + D4 + D9): Rahu in D1 H\(rahuV?.d1House ?? 0) (\(rahuV?.d1Rashi.name ?? "")) and D4 H\(rahuV?.d4House ?? 0) (\(rahuV?.d4Rashi.name ?? "")), alongside 9th-lord \(lord9D1.rawValue) and 12th-lord \(lord12D1.rawValue) (D9 Lagna \(varga.lagnaD9.name)), strongly supports cross-border movement or long-term overseas residence during Rahu, 9th/12th-lord, or D4-linked dashas."
        } else {
            foreignSettlementYoga = "Conditional Foreign / Travel Yoga (D1 + D4 + D9): Rahu in D1 H\(rahuV?.d1House ?? 0) and D4 H\(rahuV?.d4House ?? 0) indicates purposeful travel or project-linked relocation rather than automatic permanent displacement; major shifts align with Rahu or 9th/12th-lord periods."
        }
        
        // 3. Marriage Yoga (D1 H7 + 7th Lord + Venus + D9 Navamsha Lagna & H7)
        let lord7D1 = houseLord(house: 7, ascendant: varga.lagnaD1)
        let lord7D9 = houseLord(house: 7, ascendant: varga.lagnaD9)
        let venD1H = venV?.d1House ?? 7
        let venD9H = venV?.d9House ?? 7
        let marriageYoga = "Multi-Varga Marriage Yoga (D1 H7 + D9 Navamsha): D1 7th house (\(rashiFromIndex(varga.lagnaD1.rawValue + 6).name), Lord \(lord7D1.rawValue)) and Venus in D1 H\(venD1H) (\(venV?.d1Rashi.name ?? "")) pair with D9 Navamsha Lagna \(varga.lagnaD9.name), D9 7th-lord \(lord7D9.rawValue), and Venus in D9 H\(venD9H) (\(venV?.d9Rashi.name ?? "")). Partnership commitments mature most clearly during Venus, 7th-lord, or D9-strong Mahadasha/Antardasha windows."
        
        // 4. Wealth & Property Yoga (D1 H2/H11 + D2 Hora + D4 Chaturthamsha + D10 Dashamsha)
        let lord2D1 = houseLord(house: 2, ascendant: varga.lagnaD1)
        let lord11D1 = houseLord(house: 11, ascendant: varga.lagnaD1)
        let lord4D1 = houseLord(house: 4, ascendant: varga.lagnaD1)
        let lord4D4 = houseLord(house: 4, ascendant: varga.lagnaD4)
        let horaBenefics = varga.placements.filter { $0.d2House == 1 || $0.d2House == 2 }.map { $0.graha.rawValue }
        let wealthAndPropertyYoga = "Multi-Varga Wealth & Property Yoga (D1 + D2 Hora + D4 + D10): 2nd-lord \(lord2D1.rawValue), 11th-lord \(lord11D1.rawValue), and Jupiter in D1 H\(jupV?.d1House ?? 0) / D2 H\(jupV?.d2House ?? 0) shape wealth accumulation (Hora key placements: \(horaBenefics.isEmpty ? "D2 Lagna \(varga.lagnaD2.name)" : horaBenefics.joined(separator: ", "))). Property and domestic assets are governed by 4th-lord \(lord4D1.rawValue) in D1, D4 Lagna \(varga.lagnaD4.name) with D4 4th-lord \(lord4D4.rawValue), and career stability in D10 (\(varga.lagnaD10.name))."
        
        // 5. Classical Yogas with Dasha Activation Windows + Modifier Notes + Vipareeta Raj Yogas
        var detectedYogas: [YogaAnalysisItem] = []
        
        if let s = d1(.sun), let me = d1(.mercury), s.rashi == me.rashi {
            let degDiff = abs(s.siderealLongitude - me.siderealLongitude)
            let wrappedDiff = min(degDiff, 360.0 - degDiff)
            let mercCombust = av.grahaProfiles.first(where: { $0.graha == .mercury })?.isCombust ?? (wrappedDiff < 8.0)
            let combustNote = mercCombust ? " (Combustion proximity \(String(format: "%.1f°", wrappedDiff)) — verify precision vs. haste)" : " (Well-separated \(String(format: "%.1f°", wrappedDiff)) in \(s.rashi.name))"
            detectedYogas.append(YogaAnalysisItem(
                name: "Budhaditya Yoga",
                sanskritName: "बुधादित्य योग",
                involvedGrahas: [.sun, .mercury],
                statusLabel: "Present (D1 H\(s.house) • D9 \(varga.placements.first(where: { $0.graha == .mercury })?.d9Rashi.name ?? ""))",
                description: "Sun and Mercury occupy \(s.rashi.name) (D1 H\(s.house))\(combustNote), supporting intellect, structured planning, and analytical execution.",
                activePeriods: dashaWindows(for: [.sun, .mercury], in: chart)
            ))
        }
        
        if let jMoonH = jupV?.moonHouse, isKendra(jMoonH) {
            let jD9Kendra = jupV.map { isKendra($0.d9House) } ?? false
            let jProfile = av.grahaProfiles.first(where: { $0.graha == .jupiter })
            let modTag = (jProfile?.isVargottama == true ? " • Vargottama" : "") + (jProfile?.hasDigBala == true ? " • Dig Bala" : "")
            detectedYogas.append(YogaAnalysisItem(
                name: "Gaja Kesari Yoga",
                sanskritName: "गजकेसरी योग",
                involvedGrahas: [.jupiter, .moon],
                statusLabel: "Present (H\(jMoonH) from Moon\(jD9Kendra ? " • D9 Kendra" : "")\(modTag))",
                description: "Jupiter is in Kendra H\(jMoonH) from Chandra in D1 (\(jupV?.d1Rashi.name ?? ""), strength \(jProfile?.strengthScore ?? 65)/100), supporting sound judgment, resilience, and reputation.",
                activePeriods: dashaWindows(for: [.jupiter, .moon], in: chart)
            ))
        }
        
        if let mo = d1(.moon), let ma = d1(.mars), mo.rashi == ma.rashi {
            detectedYogas.append(YogaAnalysisItem(
                name: "Chandra-Mangala Yoga",
                sanskritName: "चंद्र-मंगल योग",
                involvedGrahas: [.moon, .mars],
                statusLabel: "Present (D1 H\(mo.house) • \(mo.rashi.name))",
                description: "Moon and Mars join in \(mo.rashi.name) (D1 H\(mo.house)), energizing initiative, drive, and decisive problem-solving.",
                activePeriods: dashaWindows(for: [.moon, .mars], in: chart)
            ))
        }
        
        let mahapurushaRules: [(Graha, String, String, Set<Rashi>)] = [
            (.mars, "Ruchaka Mahapurusha Yoga", "रुचक महापुरुष योग", [.aries, .scorpio, .capricorn]),
            (.mercury, "Bhadra Mahapurusha Yoga", "भद्र महापुरुष योग", [.gemini, .virgo]),
            (.jupiter, "Hamsa Mahapurusha Yoga", "हंस महापुरुष योग", [.cancer, .sagittarius, .pisces]),
            (.venus, "Malavya Mahapurusha Yoga", "मालव्य महापुरुष योग", [.taurus, .libra, .pisces]),
            (.saturn, "Shasha Mahapurusha Yoga", "शश महापुरुष योग", [.libra, .capricorn, .aquarius])
        ]
        for (graha, yName, ySanskrit, validSigns) in mahapurushaRules {
            if let p = d1(graha), isKendra(p.house), validSigns.contains(p.rashi) {
                let prof = av.grahaProfiles.first(where: { $0.graha == graha })
                let mod = (prof?.isVargottama == true ? " • Vargottama" : "") + (prof?.isCombust == true ? " • Combust" : "")
                detectedYogas.append(YogaAnalysisItem(
                    name: yName,
                    sanskritName: ySanskrit,
                    involvedGrahas: [graha],
                    statusLabel: "Present (Kendra D1 H\(p.house) • \(p.rashi.name)\(mod))",
                    description: "\(graha.rawValue) is in Kendra House \(p.house) in \(p.rashi.name) (strength \(prof?.strengthScore ?? 65)/100), forming classical \(yName) with notable strength during its Mahadasha/Antardasha.",
                    activePeriods: dashaWindows(for: [graha], in: chart)
                ))
            }
        }
        
        let kendraLords: Set<Graha> = [1, 4, 7, 10].map { houseLord(house: $0, ascendant: varga.lagnaD1) }.reduce(into: []) { $0.insert($1) }
        let trikonaLords: Set<Graha> = [1, 5, 9].map { houseLord(house: $0, ascendant: varga.lagnaD1) }.reduce(into: []) { $0.insert($1) }
        let rajPairs = planets.filter { kendraLords.contains($0.graha) && trikonaLords.contains($0.graha) }
        if !rajPairs.isEmpty {
            let gList = rajPairs.map { $0.graha }
            detectedYogas.append(YogaAnalysisItem(
                name: "Yogakaraka / Raj Yoga",
                sanskritName: "राज योग",
                involvedGrahas: gList,
                statusLabel: "Present (\(rajPairs.map { "\($0.graha.rawValue) D1 H\($0.house)" }.joined(separator: ", ")))",
                description: "Planet(s) ruling both Kendra and Trikona houses for \(varga.lagnaD1.name) Lagna create strong Raj Yoga potential, peaking in their Dasha periods.",
                activePeriods: dashaWindows(for: gList, in: chart)
            ))
        }
        
        for p in planets where p.dignityStatus == .debilitated {
            let signLord = p.rashi.lord
            let exLord = exaltationSign(for: p.graha)?.lord
            let signLordPos = d1(signLord)
            let exLordPos = exLord.flatMap { d1($0) }
            let signLordKendra = signLordPos.map { isKendra($0.house) || isKendra(houseNumber(rashi: $0.rashi, ascendant: varga.moonD1)) } ?? false
            let exLordKendra = exLordPos.map { isKendra($0.house) || isKendra(houseNumber(rashi: $0.rashi, ascendant: varga.moonD1)) } ?? false
            if signLordKendra || exLordKendra {
                let supporters = [signLord, exLord].compactMap { $0 }
                detectedYogas.append(YogaAnalysisItem(
                    name: "Neecha Bhanga Raj Yoga",
                    sanskritName: "नीचभंग राज योग",
                    involvedGrahas: [p.graha] + supporters,
                    statusLabel: "Cancellation Active (\(p.graha.rawValue) in \(p.rashi.name))",
                    description: "\(p.graha.rawValue) is debilitated in \(p.rashi.name) (D1 H\(p.house)), but cancellation is supported by \(signLord.rawValue)\(exLord != nil ? " / \(exLord!.rawValue)" : "") in Kendra/supportive placement, turning early friction into mature strength.",
                    activePeriods: dashaWindows(for: [p.graha] + supporters, in: chart)
                ))
            }
        }
        
        detectedYogas.append(contentsOf: vipareetaRajYogas(for: chart))
        
        let dhanaLords = Array(Set([lord2D1, lord11D1]))
        let dhanaPositions = dhanaLords.compactMap { d1($0) }
        if dhanaPositions.contains(where: { [1, 2, 4, 5, 7, 9, 10, 11].contains($0.house) }) {
            detectedYogas.append(YogaAnalysisItem(
                name: "Dhana Yoga",
                sanskritName: "धन योग",
                involvedGrahas: dhanaLords,
                statusLabel: "Present (Lords \(dhanaLords.map { $0.shortCode }.joined(separator: "/")) • D2 \(varga.lagnaD2.name))",
                description: "2nd and 11th house lords (\(dhanaLords.map { $0.rawValue }.joined(separator: ", "))) align with D2 Hora (\(varga.lagnaD2.name)) to support earning and asset building.",
                activePeriods: dashaWindows(for: dhanaLords, in: chart)
            ))
        }
        
        let moonSideGrahas = planets.filter { $0.graha != .sun && $0.graha != .moon && $0.graha != .rahu && $0.graha != .ketu }
        let secondFromMoon = moonSideGrahas.filter { houseNumber(rashi: $0.rashi, ascendant: varga.moonD1) == 2 }
        let twelfthFromMoon = moonSideGrahas.filter { houseNumber(rashi: $0.rashi, ascendant: varga.moonD1) == 12 }
        if !secondFromMoon.isEmpty {
            let gList = secondFromMoon.map { $0.graha }
            detectedYogas.append(YogaAnalysisItem(
                name: "Sunapha Yoga",
                sanskritName: "सुनफा योग",
                involvedGrahas: [.moon] + gList,
                statusLabel: "Present (2nd from Moon: \(gList.map { $0.shortCode }.joined(separator: ", ")))",
                description: "Planets in the 2nd sign from Chandra (\(gList.map { $0.rawValue }.joined(separator: ", "))) support self-directed income, initiative, and resourcefulness.",
                activePeriods: dashaWindows(for: [.moon] + gList, in: chart)
            ))
        }
        if !twelfthFromMoon.isEmpty {
            let gList = twelfthFromMoon.map { $0.graha }
            detectedYogas.append(YogaAnalysisItem(
                name: "Anapha Yoga",
                sanskritName: "अनफा योग",
                involvedGrahas: [.moon] + gList,
                statusLabel: "Present (12th from Moon: \(gList.map { $0.shortCode }.joined(separator: ", ")))",
                description: "Planets in the 12th sign from Chandra (\(gList.map { $0.rawValue }.joined(separator: ", "))) cultivate reflection, quiet discernment, and depth.",
                activePeriods: dashaWindows(for: [.moon] + gList, in: chart)
            ))
        }
        
        let sunRashi = sunV?.d1Rashi ?? .aries
        let sunSideGrahas = planets.filter { $0.graha != .sun && $0.graha != .moon && $0.graha != .rahu && $0.graha != .ketu }
        let secondFromSun = sunSideGrahas.filter { houseNumber(rashi: $0.rashi, ascendant: sunRashi) == 2 }
        let twelfthFromSun = sunSideGrahas.filter { houseNumber(rashi: $0.rashi, ascendant: sunRashi) == 12 }
        if !secondFromSun.isEmpty {
            let gList = secondFromSun.map { $0.graha }
            detectedYogas.append(YogaAnalysisItem(
                name: "Vesi Yoga",
                sanskritName: "वेशी योग",
                involvedGrahas: [.sun] + gList,
                statusLabel: "Present (2nd from Sun: \(gList.map { $0.shortCode }.joined(separator: ", ")))",
                description: "Planets in the 2nd sign from Surya (\(gList.map { $0.rawValue }.joined(separator: ", "))) support steady effort, willpower, and visible output.",
                activePeriods: dashaWindows(for: [.sun] + gList, in: chart)
            ))
        }
        if !twelfthFromSun.isEmpty {
            let gList = twelfthFromSun.map { $0.graha }
            detectedYogas.append(YogaAnalysisItem(
                name: "Vasi Yoga",
                sanskritName: "वाशी योग",
                involvedGrahas: [.sun] + gList,
                statusLabel: "Present (12th from Sun: \(gList.map { $0.shortCode }.joined(separator: ", ")))",
                description: "Planets in the 12th sign from Surya (\(gList.map { $0.rawValue }.joined(separator: ", "))) add strategic foresight, adaptability, and behind-the-scenes leverage.",
                activePeriods: dashaWindows(for: [.sun] + gList, in: chart)
            ))
        }
        
        _ = ketuV
        _ = satV
        
        return GeneralLifeForecast(
            manglikStatus: manglikStatus,
            manglikDetail: manglikDetail,
            foreignSettlementYoga: foreignSettlementYoga,
            marriageYoga: marriageYoga,
            wealthAndPropertyYoga: wealthAndPropertyYoga,
            yogas: detectedYogas
        )
    }
}
