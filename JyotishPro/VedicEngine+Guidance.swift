import Foundation
import MapKit
import Combine
import SwiftUI

struct DailyGuidanceDigest {
    let headline: String
    let activeDashaLabel: String
    let moonTransitNote: String
    let officeHighlight: String
    let officeCaution: String
    let homeHighlight: String
    let homeCaution: String
    let wealthHighlight: String
    let wealthCaution: String
}

extension VedicAstrologyEngine {
    
    static func activeDashaSummary(for chart: ComputedChart, on date: Date = Date()) -> String {
        guard let maha = chart.mahadashas.first(where: { date >= $0.startDate && date <= $0.endDate }) else {
            return "Vimshottari Active"
        }
        let antars = subPeriods(for: maha, childLevelName: "Antardasha")
        if let antar = antars.first(where: { date >= $0.startDate && date <= $0.endDate }) {
            let prats = subPeriods(for: antar, childLevelName: "Pratyantardasha")
            if let prat = prats.first(where: { date >= $0.startDate && date <= $0.endDate }) {
                return "\(maha.lord.rawValue) MD / \(antar.lord.rawValue) AD / \(prat.lord.shortCode) PD"
            }
            return "\(maha.lord.rawValue) MD / \(antar.lord.rawValue) AD"
        }
        return "\(maha.lord.rawValue) Mahadasha"
    }
    
    static func dailyGuidanceDigest(
        for chart: ComputedChart,
        on date: Date = Date(),
        enableParashari: Bool,
        enableLaalKitaab: Bool,
        enableBNN: Bool,
        enableVedicNum: Bool,
        enableWesternNum: Bool
    ) -> DailyGuidanceDigest {
        let transits = todayTransits(for: chart, on: date)
        let dashaLabel = activeDashaSummary(for: chart, on: date)
        
        let moonT = transits.first(where: { $0.graha == .moon })
        let satT = transits.first(where: { $0.graha == .saturn })
        let jupT = transits.first(where: { $0.graha == .jupiter })
        let marsT = transits.first(where: { $0.graha == .mars })
        let venT = transits.first(where: { $0.graha == .venus })
        let mercT = transits.first(where: { $0.graha == .mercury })
        
        let moonH = moonT?.house ?? 1
        let jupH = jupT?.house ?? 9
        let satH = satT?.house ?? 4
        let marsH = marsT?.house ?? 10
        let venH = venT?.house ?? 7
        let mercH = mercT?.house ?? 1
        
        let moonFromNatalMoon = (((moonT?.rashi.rawValue ?? 1) - chart.moonRashi.rawValue + 12) % 12) + 1
        let satFromNatalMoon = (((satT?.rashi.rawValue ?? 1) - chart.moonRashi.rawValue + 12) % 12) + 1
        let sadeSatiActive = [12, 1, 2].contains(satFromNatalMoon)
        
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
        let stationTag = stations.isEmpty ? "" : " • Station/Vakri: \(stations.map { $0.graha.rawValue }.joined(separator: ", "))"
        
        let currentYear = Calendar(identifier: .gregorian).component(.year, from: date)
        let num = numerologyProfile(for: chart.profile, targetYear: currentYear)
        
        let headline = "\(chart.profile.name) • \(chart.lagna.name) Lagna (\(dashaLabel))"
        let moonNote = "Chandra Gochar in \(moonT?.rashi.name ?? "") (H\(moonH) Lagna, H\(moonFromNatalMoon) Moon)"
            + (sadeSatiActive ? " • Sade Sati Phase \(satFromNatalMoon == 12 ? "1" : satFromNatalMoon == 1 ? "2" : "3")" : "")
            + " • \(precision.qualityRating) (Tara \(precision.taraIndex1To9), SAV \(precision.sarvaBinduInTransitSign)/BAV \(precision.bavaBinduInTransitSign))\(stationTag)"
        
        var officeHi = "For \(chart.lagna.name) Lagna (Lord \(chart.lagna.lord.rawValue)), transit Jupiter in H\(jupH) (SAV \(precision.sarvaBinduInTransitSign)) and Mercury in H\(mercH) favor structured execution and clear written ownership."
        if precision.isAuspiciousTara && !precision.isChandrashtama {
            officeHi += " Supportive Tara \(precision.taraIndex1To9) (\(precision.taraName)) aids decisive progress."
        }
        if enableBNN {
            officeHi += " BNN flow highlights \(dashaLabel) priorities."
        }
        
        var officeCa = "With Mars in H\(marsH) and Saturn in H\(satH), avoid reactive pushback or unlogged scope commitments."
        if precision.isChandrashtama || precision.taraIndex1To9 == 3 || precision.taraIndex1To9 == 7 || !stations.isEmpty {
            officeCa += " \(precision.guidanceNote)"
        }
        if enableLaalKitaab {
            officeCa += " Laal Kitaab: keep \(chart.lagna.lord.sanskrit) discipline clean and document key decisions."
        }
        
        let homeHi = "Moon in H\(moonH) and Venus in H\(venH) support calm evening decompression and balanced dialogue at home."
        let homeCa = (precision.isChandrashtama || [6, 8, 12].contains(moonFromNatalMoon))
            ? "Chandrashtama / sensitive lunar house (H\(moonFromNatalMoon) from Moon): keep evening conversations light and avoid over-analyzing."
            : "Separate work pressure from family routines so mental fatigue does not carry over."
        
        var wealthHi = "Jupiter in H\(jupH) and Venus in H\(venH) favor methodical budgeting, tax-aware planning, and long-term compounding."
        if enableVedicNum || enableWesternNum {
            wealthHi += " Personal Year \(num.vedicPersonalYear) / Life Path \(num.westernLifePath) rewards structured review over speculation."
        }
        
        let wealthCa = (sadeSatiActive || [6, 8, 12].contains(moonH) || !precision.isAuspiciousTara)
            ? "Avoid impulsive purchases or unverified financial commitments while Moon transits H\(moonH) (Tara \(precision.taraIndex1To9))."
            : "Verify counterparty terms and currency/tax impacts before locking capital."
        
        return DailyGuidanceDigest(
            headline: headline,
            activeDashaLabel: dashaLabel,
            moonTransitNote: moonNote,
            officeHighlight: officeHi,
            officeCaution: officeCa,
            homeHighlight: homeHi,
            homeCaution: homeCa,
            wealthHighlight: wealthHi,
            wealthCaution: wealthCa
        )
    }
}

struct YogaAnalysisItem: Identifiable {
    let id = UUID()
    let name: String
    let sanskritName: String
    let involvedGrahas: [Graha]
    let statusLabel: String
    let description: String
    let activePeriods: [String]
}

struct GeneralLifeForecast {
    let manglikStatus: String
    let manglikDetail: String
    let foreignSettlementYoga: String
    let marriageYoga: String
    let wealthAndPropertyYoga: String
    let yogas: [YogaAnalysisItem]
}
