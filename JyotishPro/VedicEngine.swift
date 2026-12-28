import Foundation
import MapKit
import Combine
import SwiftUI

final class VedicAstrologyEngine {
    
    static let dashaSequence: [Graha] = [.ketu, .venus, .sun, .moon, .mars, .rahu, .jupiter, .saturn, .mercury]
    
    static let nakshatras: [(name: String, lord: Graha)] = [
        ("Ashvini", .ketu), ("Bharani", .venus), ("Krittika", .sun),
        ("Rohini", .moon), ("Mrigashira", .mars), ("Ardra", .rahu),
        ("Punarvasu", .jupiter), ("Pushya", .saturn), ("Ashlesha", .mercury),
        ("Magha", .ketu), ("Purva Phalguni", .venus), ("Uttara Phalguni", .sun),
        ("Hasta", .moon), ("Chitra", .mars), ("Swati", .rahu),
        ("Vishakha", .jupiter), ("Anuradha", .saturn), ("Jyeshtha", .mercury),
        ("Mula", .ketu), ("Purva Ashadha", .venus), ("Uttara Ashadha", .sun),
        ("Shravana", .moon), ("Dhanishta", .mars), ("Shatabhisha", .rahu),
        ("Purva Bhadrapada", .jupiter), ("Uttara Bhadrapada", .saturn), ("Revati", .mercury)
    ]
    
    static func normalize360(_ angle: Double) -> Double {
        let mod = angle.truncatingRemainder(dividingBy: 360.0)
        return mod < 0 ? mod + 360.0 : mod
    }
    
    static func toRad(_ deg: Double) -> Double { deg * .pi / 180.0 }
    static func toDeg(_ rad: Double) -> Double { rad * 180.0 / .pi }
    
    
    
    /// Computes ayanamsa offset (in degrees) for the chosen system relative to Lahiri/Swiss default
    
    /// Exact 3°20' Nakshatra Pada (1..4) and remaining fraction
    static func nakshatraDetails(siderealLon: Double) -> (name: String, pada: Int, lord: Graha, fractionRemaining: Double) {
        let normLon = normalize360(siderealLon)
        let span = 360.0 / 27.0 // 13°20' = 13.333333...°
        let padaSpan = span / 4.0 // 3°20' = 3.333333...°
        let idx = Int(floor(normLon / span)) % 27
        let posInNak = normLon - (Double(idx) * span)
        let pada = min(4, max(1, Int(floor(posInNak / padaSpan)) + 1))
        let fractionRemaining = max(0.0, min(1.0, 1.0 - (posInNak / span)))
        let item = nakshatras[idx]
        return (item.name, pada, item.lord, fractionRemaining)
    }
    
    static func nakshatraIndex(for siderealLongitude: Double) -> Int {
        let norm = normalize360(siderealLongitude)
        let span = 360.0 / 27.0
        return min(26, max(0, Int(floor(norm / span))))
    }
    
    /// Checks classical Moolatrikona sign & degree range
    static func isMoolatrikona(graha: Graha, rashi: Rashi, degreeInSign: Double) -> Bool {
        switch (graha, rashi) {
        case (.sun, .leo): return degreeInSign <= 20.0
        case (.moon, .taurus): return degreeInSign > 3.0 && degreeInSign <= 30.0
        case (.mars, .aries): return degreeInSign <= 12.0
        case (.mercury, .virgo): return degreeInSign > 15.0 && degreeInSign <= 20.0
        case (.jupiter, .sagittarius): return degreeInSign <= 10.0
        case (.venus, .libra): return degreeInSign <= 15.0
        case (.saturn, .aquarius): return degreeInSign <= 20.0
        default: return false
        }
    }
    
    static func dignity(for graha: Graha, in rashi: Rashi, degreeInSign: Double = 15.0) -> (label: String, status: DignityStatus) {
        // Moon and Mercury share one sign between exaltation and Moolatrikona
        if graha == .moon && rashi == .taurus && degreeInSign > 3 { return ("Moolatrikona", .moolatrikona) }
        if graha == .mercury && rashi == .virgo && degreeInSign > 15 {
            return degreeInSign <= 20 ? ("Moolatrikona", .moolatrikona) : ("Own Sign (Swakshetra)", .ownSign)
        }
        switch (graha, rashi) {
        case (.sun, .aries), (.moon, .taurus), (.mars, .capricorn), (.mercury, .virgo),
             (.jupiter, .cancer), (.venus, .pisces), (.saturn, .libra):
            return ("Exalted (Ucha)", .exalted)
        case (.sun, .libra), (.moon, .scorpio), (.mars, .cancer), (.mercury, .pisces),
             (.jupiter, .capricorn), (.venus, .virgo), (.saturn, .aries):
            return ("Debilitated (Neecha)", .debilitated)
        default:
            if isMoolatrikona(graha: graha, rashi: rashi, degreeInSign: degreeInSign) {
                return ("Moolatrikona", .moolatrikona)
            }
            switch (graha, rashi) {
            case (.sun, .leo), (.moon, .cancer), (.mars, .aries), (.mars, .scorpio),
                 (.mercury, .gemini), (.jupiter, .sagittarius), (.jupiter, .pisces),
                 (.venus, .taurus), (.venus, .libra), (.saturn, .capricorn), (.saturn, .aquarius):
                return ("Own Sign (Swakshetra)", .ownSign)
            default:
                return ("Standard Placement", .normal)
            }
        }
    }
    
    /// Computes house number (1..12) using Whole Sign or Bhava Chalit midpoint
    static func computeHouse(
        planetSidereal: Double,
        planetRashi: Rashi,
        ascendantSidereal: Double,
        lagnaRashi: Rashi,
        mode: HouseSystemMode
    ) -> Int {
        if mode == .bhavaChalit {
            // Bhava 1 cusp centered on ascendantSidereal (-15° to +15°)
            let diff = normalize360(planetSidereal - normalize360(ascendantSidereal - 15.0))
            return min(12, max(1, Int(floor(diff / 30.0)) + 1))
        }
        return ((planetRashi.rawValue - lagnaRashi.rawValue + 12) % 12) + 1
    }
    
    /// Computes Sidereal Longitudes for any date & location via Swiss Ephemeris
    static func siderealLongitudes(
        at date: Date,
        latitude: Double,
        longitude: Double,
        includeAscendant: Bool,
        ayanamsaSystem: AyanamsaSystem = .lahiri
    ) -> (
        ayanamsa: Double,
        ascSidereal: Double,
        planets: [(graha: Graha, sidereal: Double, isRetro: Bool)]
    ) {
        let bridge = SwissEphemerisBridge.shared
        bridge.configureIfNeeded()
        let jdUT = bridge.julianDayUT(date: date)
        let mode: Int32
        switch ayanamsaSystem {
        case .lahiri: mode = SE_SIDM_LAHIRI
        case .raman: mode = SE_SIDM_RAMAN
        case .trueChitrapaksha: mode = SE_SIDM_TRUE_CITRA
        }
        swe_set_sid_mode(mode, 0, 0)
        let delta = 0.0 // Swiss Ephemeris now applies the chosen ayanamsa itself
        let baseAyanamsa = swe_get_ayanamsa_ut(jdUT) // after sid mode is set
        let ayanamsa = normalize360(baseAyanamsa)
        
        var ascSidereal: Double = 0.0
        if includeAscendant, let houses = try? bridge.siderealHouses(jdUT: jdUT, latitude: latitude, longitude: longitude) {
            ascSidereal = normalize360(houses.siderealAscendant - delta)
        }
        
        let grahaMap: [(Graha, Int32)] = [
            (.sun, SE_SUN),
            (.moon, SE_MOON),
            (.mars, SE_MARS),
            (.mercury, SE_MERCURY),
            (.jupiter, SE_JUPITER),
            (.venus, SE_VENUS),
            (.saturn, SE_SATURN),
            (.rahu, UserDefaults.standard.bool(forKey: "trueNode") ? SE_TRUE_NODE : SE_MEAN_NODE)
        ]
        
        var mapped: [(Graha, Double, Bool)] = []
        var rahuLon: Double = 0.0
        
        for (graha, seId) in grahaMap {
            if let res = try? bridge.siderealPlanet(jdUT: jdUT, planetId: seId, useSwissFiles: true) {
                let adjLon = normalize360(res.siderealLongitude - delta)
                mapped.append((graha, adjLon, res.isRetrograde))
                if graha == .rahu {
                    rahuLon = adjLon
                }
            }
        }
        
        let ketuLon = normalize360(rahuLon + 180.0)
        mapped.append((.ketu, ketuLon, true))
        
        return (ayanamsa, ascSidereal, mapped)
    }
    
    static func calculateChart(for profile: BirthProfile) -> ComputedChart {
        let calc = siderealLongitudes(
            at: profile.birthDate,
            latitude: profile.latitude,
            longitude: profile.longitude,
            includeAscendant: true,
            ayanamsaSystem: profile.ayanamsaSystem
        )
        
        let lagnaIndex = Int(floor(calc.ascSidereal / 30.0)) + 1
        let lagnaRashi = Rashi(rawValue: lagnaIndex) ?? .scorpio
        let lagnaDegInSign = calc.ascSidereal.truncatingRemainder(dividingBy: 30.0)
        let lagnaNak = nakshatraDetails(siderealLon: calc.ascSidereal)
        
        let sunEntry = calc.planets.first(where: { $0.graha == .sun })
        
        var positions: [PlanetPosition] = []
        for (graha, sid, isRetro) in calc.planets {
            let rIdx = Int(floor(sid / 30.0)) + 1
            let rashi = Rashi(rawValue: rIdx) ?? .aries
            let degInSign = sid.truncatingRemainder(dividingBy: 30.0)
            let house = computeHouse(
                planetSidereal: sid,
                planetRashi: rashi,
                ascendantSidereal: calc.ascSidereal,
                lagnaRashi: lagnaRashi,
                mode: profile.houseSystemMode
            )
            let nak = nakshatraDetails(siderealLon: sid)
            let dig = dignity(for: graha, in: rashi, degreeInSign: degInSign)
            
            let combust = checkCombustion(
                graha: graha,
                planetLon: sid,
                sunLon: sunEntry?.sidereal,
                isRetrograde: isRetro
            )
            
            positions.append(PlanetPosition(
                graha: graha,
                siderealLongitude: sid,
                rashi: rashi,
                degreeInSign: degInSign,
                house: house,
                nakshatra: nak.name,
                pada: nak.pada,
                dignityLabel: dig.label + (combust ? " (Combust)" : ""),
                dignityStatus: dig.status,
                isRetrograde: isRetro,
                isCombust: combust
            ))
        }
        
        let moonPos = positions.first(where: { $0.graha == .moon })!
        let moonNak = nakshatraDetails(siderealLon: moonPos.siderealLongitude)
        
        let startIdx = dashaSequence.firstIndex(of: moonNak.lord) ?? 0
        var mahaList: [DashaSlot] = []
        var cursor = profile.birthDate
        let secondsPerYear = 365.2425 * 86400.0
        
        for i in 0..<9 {
            let lord = dashaSequence[(startIdx + i) % 9]
            let years = (i == 0) ? (lord.dashaYears * moonNak.fractionRemaining) : lord.dashaYears
            let endDate = cursor.addingTimeInterval(years * secondsPerYear)
            mahaList.append(DashaSlot(
                lord: lord,
                startDate: cursor,
                endDate: endDate,
                levelLabel: "Mahadasha"
            ))
            cursor = endDate
        }
        
        return ComputedChart(
            profile: profile,
            ayanamsa: calc.ayanamsa,
            ascendantLongitude: calc.ascSidereal,
            lagna: lagnaRashi,
            lagnaDegree: lagnaDegInSign,
            lagnaNakshatra: lagnaNak.name,
            lagnaPada: lagnaNak.pada,
            moonRashi: moonPos.rashi,
            birthStar: moonNak.name,
            birthStarPada: moonNak.pada,
            planets: positions,
            mahadashas: mahaList
        )
    }
    
    static func checkCombustion(graha: Graha, planetLon: Double, sunLon: Double?, isRetrograde: Bool) -> Bool {
        guard graha != .sun && graha != .rahu && graha != .ketu,
              let sLon = sunLon,
              let baseOrb = combustionThresholdDegrees[graha] else { return false }
        let orb = (graha == .mercury || graha == .venus) && isRetrograde ? max(8.0, baseOrb - 2.0) : baseOrb
        let diff = abs(planetLon - sLon)
        let shortest = min(diff, 360.0 - diff)
        return shortest <= orb
    }
    
    static func todayTransits(for chart: ComputedChart, on date: Date = Date()) -> [PlanetPosition] {
        let calc = siderealLongitudes(
            at: date,
            latitude: chart.profile.latitude,
            longitude: chart.profile.longitude,
            includeAscendant: false,
            ayanamsaSystem: chart.profile.ayanamsaSystem
        )
        let sunEntry = calc.planets.first(where: { $0.graha == .sun })
        
        return calc.planets.map { (graha, sid, isRetro) in
            let rIdx = Int(floor(sid / 30.0)) + 1
            let rashi = Rashi(rawValue: rIdx) ?? .aries
            let degInSign = sid.truncatingRemainder(dividingBy: 30.0)
            let houseFromLagna = computeHouse(
                planetSidereal: sid,
                planetRashi: rashi,
                ascendantSidereal: chart.ascendantLongitude,
                lagnaRashi: chart.lagna,
                mode: chart.profile.houseSystemMode
            )
            let nak = nakshatraDetails(siderealLon: sid)
            let dig = dignity(for: graha, in: rashi, degreeInSign: degInSign)
            let combust = checkCombustion(graha: graha, planetLon: sid, sunLon: sunEntry?.sidereal, isRetrograde: isRetro)
            return PlanetPosition(
                graha: graha,
                siderealLongitude: sid,
                rashi: rashi,
                degreeInSign: degInSign,
                house: houseFromLagna,
                nakshatra: nak.name,
                pada: nak.pada,
                dignityLabel: dig.label + (combust ? " (Combust)" : ""),
                dignityStatus: dig.status,
                isRetrograde: isRetro,
                isCombust: combust
            )
        }
    }
    
    // MARK: - Human-Friendly House & Monthly Narrative Helpers

    static func housePlainMeaning(_ house: Int) -> String {
        switch house {
        case 1: return "personal initiative, self-confidence, and how you show up"
        case 2: return "income, savings, family values, and clear speech"
        case 3: return "courage, communication, skill-building, and short trips"
        case 4: return "home life, property, emotional peace, and family roots"
        case 5: return "creativity, learning, children, and smart strategic bets"
        case 6: return "daily work routines, problem-solving, health habits, and service"
        case 7: return "marriage, key partnerships, client agreements, and teamwork"
        case 8: return "deep research, shared finances, taxes/insurance, and transformation"
        case 9: return "long-term vision, mentors, higher learning, and long-distance travel"
        case 10: return "career leadership, public reputation, and major milestones"
        case 11: return "gains, promotions, professional networks, and fulfilling goals"
        case 12: return "rest, behind-the-scenes planning, foreign connections, and letting go"
        default: return "steady personal and practical growth"
        }
    }

    static func activeDashaContext(for chart: ComputedChart, on date: Date) -> (maha: Graha?, antar: Graha?, label: String) {
        guard let maha = chart.mahadashas.first(where: { date >= $0.startDate && date <= $0.endDate }) else {
            return (nil, nil, "Current Life Chapter")
        }
        let antars = subPeriods(for: maha, childLevelName: "Antardasha")
        if let antar = antars.first(where: { date >= $0.startDate && date <= $0.endDate }) {
            return (maha.lord, antar.lord, "\(maha.lord.rawValue) Major Period / \(antar.lord.rawValue) Sub-Period")
        }
        return (maha.lord, nil, "\(maha.lord.rawValue) Major Period")
    }

    static func varshikphal(for chart: ComputedChart, year: Int) -> VarshikphalForecast {
        let midYearDate = SolarReturn.moment(for: chart, year: year)
        let transits = todayTransits(for: chart, on: midYearDate) // solar return of that year
        let av = ashtakavargaPrecisionReport(for: chart)
        let dt = doubleTransitWindowSummary(for: chart, on: midYearDate)
        let wars = grahaYuddhaOutcomes(for: chart)
        let dashaCtx = activeDashaContext(for: chart, on: midYearDate)

        let jupPos = transits.first(where: { $0.graha == .jupiter })
        let satPos = transits.first(where: { $0.graha == .saturn })
        let rahuPos = transits.first(where: { $0.graha == .rahu })
        let venPos = transits.first(where: { $0.graha == .venus })
        let marsPos = transits.first(where: { $0.graha == .mars })

        let jupHouse = jupPos?.house ?? 9
        let satHouse = satPos?.house ?? 4
        let rahuHouse = rahuPos?.house ?? 3
        let venHouse = venPos?.house ?? 7
        let marsHouse = marsPos?.house ?? 10

        let jupSign = jupPos?.rashi.name ?? ""
        let satSign = satPos?.rashi.name ?? ""
        let rahuSign = rahuPos?.rashi.name ?? ""

        let jupSav = jupPos.map { av.sarvashtakavargaBindus[max(0, min(11, $0.rashi.rawValue - 1))] } ?? 27
        let satSav = satPos.map { av.sarvashtakavargaBindus[max(0, min(11, $0.rashi.rawValue - 1))] } ?? 27
        let vargottamaGrahas = av.grahaProfiles.filter { $0.isVargottama }.map { $0.graha.rawValue }
        let combustGrahas = av.grahaProfiles.filter { $0.isCombust }.map { $0.graha.rawValue }
        let vargottamaNote = vargottamaGrahas.isEmpty ? "" : " Your natural strengths in \(vargottamaGrahas.joined(separator: ", ")) give you extra conviction this year."
        let combustNote = combustGrahas.isEmpty ? "" : " Double-check details where \(combustGrahas.joined(separator: ", ")) is active so nothing gets rushed."
        let warNote = wars.first.map { " Note: \($0.winner.rawValue) takes the lead over \($0.loser.rawValue), so lean into \($0.winner.rawValue) strengths." } ?? ""

        let num = numerologyProfile(for: chart.profile, targetYear: year)
        let lagnaLord = chart.lagna.lord
        let lagnaLordPos = chart.planets.first(where: { $0.graha == lagnaLord })
        let lagnaLordHouse = lagnaLordPos?.house ?? 1

        let yearArchetype: String
        switch num.vedicPersonalYear {
        case 1: yearArchetype = "Fresh Starts & Leadership"
        case 2: yearArchetype = "Patience, Partnerships & Tact"
        case 3: yearArchetype = "Creative Expansion & Visibility"
        case 4: yearArchetype = "Structure, Systems & Solid Foundations"
        case 5: yearArchetype = "Adaptability, Travel & New Options"
        case 6: yearArchetype = "Home, Family & Meaningful Commitments"
        case 7: yearArchetype = "Deep Focus, Strategy & Inner Clarity"
        case 8: yearArchetype = "Career Execution & Financial Stewardship"
        default: yearArchetype = "Completion, Wisdom & Preparing the Next Chapter"
        }

        let themeTitle = "\(year): \(yearArchetype) • \(dashaCtx.label)"

        let careerAndAuthority = "This year puts a spotlight on \(housePlainMeaning(jupHouse)) (Jupiter in \(jupSign), House \(jupHouse)) alongside active drive in \(housePlainMeaning(marsHouse)) (Mars in House \(marsHouse)). "
            + ([1, 5, 6, 9, 10, 11].contains(jupHouse) && jupSav >= 27
               ? "Doors open more easily when you step forward with clear deliverables—expect stronger recognition and supportive mentors."
               : "Progress comes from steady, well-documented execution behind the scenes rather than forcing quick wins.")
            + (dt.isPeakActivation ? " Major career milestones align strongly around your \(dashaCtx.label)." : "")
            + warNote

        let wealthAndAssets = "Financial growth in \(year) rewards patience and structure, with Saturn guiding \(housePlainMeaning(satHouse)) (House \(satHouse)) and Personal Year \(num.vedicPersonalYear) emphasizing \(yearArchetype.lowercased()). "
            + ([2, 5, 9, 11].contains(jupHouse)
               ? "Conditions favor gradual wealth building, smart long-term investments, and clearer cash-flow planning."
               : "Keep a comfortable cash buffer, review recurring costs, and avoid impulsive or high-risk bets.")
            + (av.cautionRashisSummary == "No low-SAV bottleneck signs" ? "" : " Read contracts and fee structures carefully during slower months.")

        let relationshipsAndMarriage = "In close relationships, Venus in House \(venHouse) highlights \(housePlainMeaning(venHouse)). "
            + ([1, 2, 4, 5, 7, 9, 11].contains(venHouse)
               ? "Warmth, mutual appreciation, and shared plans flow naturally when you make time to connect."
               : "Small misunderstandings clear up quickly if you listen first and schedule unhurried quality time together.")

        let familyAndHome = "At home, Saturn in House \(satHouse) (\(satSign)) and Rahu in House \(rahuHouse) (\(rahuSign)) ask for reliable routines and clear boundaries between work and personal life. "
            + "Being present for family milestones and keeping household plans simple will bring peace of mind."

        let healthAndVitality = "Your vitality is closely tied to pacing yourself—your ruling planet \(lagnaLord.rawValue) (House \(lagnaLordHouse)) and Saturn in House \(satHouse) reward consistent sleep, regular movement, and stress recovery. "
            + "Preventive checkups and unplugging on weekends will keep your energy steady all year."

        let educationAndGrowth = "Jupiter in House \(jupHouse) (\(jupSign)) makes \(year) ideal for deepening practical expertise, certifications, or strategic thinking.\(vargottamaNote)\(combustNote) "
            + "Dedicated, distraction-free study blocks will pay off far more than multitasking."

        let travelAndRelocation = "Rahu in House \(rahuHouse) (\(rahuSign)) and Jupiter in House \(jupHouse) point to purposeful travel, cross-regional work, or fresh perspectives in \(year). "
            + "Keep itineraries flexible and confirm bookings well ahead of time."

        let remediesAndFocus = "Your best compass for \(year): lean into \(lagnaLord.rawValue)-style consistency, put important agreements in writing, and protect time for rest and reflection."

        let keys = [
            "Growth Focus: Jupiter in \(jupSign) (House \(jupHouse) — \(housePlainMeaning(jupHouse)))",
            "Discipline Focus: Saturn in \(satSign) (House \(satHouse) — \(housePlainMeaning(satHouse)))",
            "Change & Exploration: Rahu in \(rahuSign) (House \(rahuHouse))",
            "Active Chapter: \(dashaCtx.label)",
            "Year Theme: Personal Year \(num.vedicPersonalYear) (\(yearArchetype))"
        ]

        return VarshikphalForecast(
            year: year,
            themeTitle: themeTitle,
            careerAndAuthority: careerAndAuthority,
            wealthAndAssets: wealthAndAssets,
            relationshipsAndMarriage: relationshipsAndMarriage,
            familyAndHome: familyAndHome,
            healthAndVitality: healthAndVitality,
            educationAndGrowth: educationAndGrowth,
            travelAndRelocation: travelAndRelocation,
            remediesAndFocus: remediesAndFocus,
            keyTransits: keys
        )
    }

    static func englishShortMonthName(_ month: Int) -> String {
        switch month {
        case 1: return "Jan"
        case 2: return "Feb"
        case 3: return "Mar"
        case 4: return "Apr"
        case 5: return "May"
        case 6: return "Jun"
        case 7: return "Jul"
        case 8: return "Aug"
        case 9: return "Sep"
        case 10: return "Oct"
        case 11: return "Nov"
        case 12: return "Dec"
        default: return "Jan"
        }
    }

    static func monthlyBreakdown(for chart: ComputedChart, year: Int) -> [MonthlyVarshikSlot] {
        let lagnaIndex = chart.lagna.rawValue
        let num = numerologyProfile(for: chart.profile, targetYear: year)
        let av = ashtakavargaPrecisionReport(for: chart)

        return (1...12).map { month in
            var comps = DateComponents()
            comps.year = year
            comps.month = month
            comps.day = 15
            comps.hour = 12
            let sampleDate = Calendar(identifier: .gregorian).date(from: comps) ?? Date()
            let transits = todayTransits(for: chart, on: sampleDate)
            let dashaCtx = activeDashaContext(for: chart, on: sampleDate)

            let sunT = transits.first(where: { $0.graha == .sun })
            let jupT = transits.first(where: { $0.graha == .jupiter })
            let satT = transits.first(where: { $0.graha == .saturn })
            let marsT = transits.first(where: { $0.graha == .mars })
            let venT = transits.first(where: { $0.graha == .venus })
            let mercT = transits.first(where: { $0.graha == .mercury })

            let sunSign = sunT?.rashi ?? .aries
            let sunH = ((sunSign.rawValue - lagnaIndex + 12) % 12) + 1
            let jupH = jupT?.house ?? 9
            let satH = satT?.house ?? 4
            let marsH = marsT?.house ?? 10
            let venH = venT?.house ?? 7
            let mercH = mercT?.house ?? 1
            let personalMonth = reduceNumber(num.vedicPersonalYear + month, allowMaster: false)

            let jupSign = jupT?.rashi ?? .aries
            let jupSav = av.sarvashtakavargaBindus[max(0, min(11, jupSign.rawValue - 1))]
            let sunSav = av.sarvashtakavargaBindus[max(0, min(11, sunSign.rawValue - 1))]
            let stations = transitStationAlerts(for: chart, on: sampleDate)

            // Distinct monthly headline driven by fast-moving Sun house + Personal Month + active Antar/Pratyantar
            let monthlyHeadline: String
            switch sunH {
            case 1: monthlyHeadline = "Personal Reset & Fresh Visibility"
            case 2: monthlyHeadline = "Financial Clarity & Value Alignment"
            case 3: monthlyHeadline = "Communication, Initiative & Short Trips"
            case 4: monthlyHeadline = "Home Foundations & Emotional Grounding"
            case 5: monthlyHeadline = "Creative Momentum & Strategic Planning"
            case 6: monthlyHeadline = "Productivity, Routines & Problem-Solving"
            case 7: monthlyHeadline = "Partnerships, Negotiations & Teamwork"
            case 8: monthlyHeadline = "Deep Research, Audits & Shared Resources"
            case 9: monthlyHeadline = "Big-Picture Vision, Learning & Travel"
            case 10: monthlyHeadline = "Career Spotlight & Leadership Milestones"
            case 11: monthlyHeadline = "Wins, Networking & Goal Fulfillment"
            default: monthlyHeadline = "Rest, Reflection & Quiet Preparation"
            }

            let stationTag = stations.isEmpty ? "" : " • Review & Recalibrate"
            let focusTheme = "\(monthlyHeadline) (Month \(personalMonth) Cycle)\(stationTag)"

            // Career note varies substantially by Sun house (changes every month), Mars house (~45 days), and Mercury house (~25 days)
            let careerNote: String
            if [1, 10, 11].contains(sunH) {
                careerNote = "High-visibility month: Sun energizes \(housePlainMeaning(sunH)) (House \(sunH)), making this an ideal window to pitch ideas, lead meetings, and claim ownership of key deliverables."
            } else if [3, 6].contains(sunH) {
                careerNote = "Hands-on execution month: Sun in House \(sunH) and Mars in House \(marsH) reward clearing backlogs, tightening workflows, and tackling complex operational tasks."
            } else if [5, 7, 9].contains(sunH) {
                careerNote = "Collaborative strategy month: Sun in House \(sunH) and Mercury in House \(mercH) favor stakeholder alignment, mentoring, and shaping longer-term roadmaps."
            } else {
                careerNote = "Behind-the-scenes preparation month: Sun in House \(sunH) favors quiet research, documentation, and refining plans before your next public push."
            }

            // Finance note responds dynamically to Sun, Venus, Mercury, and Jupiter
            let financeNote: String
            if [2, 11].contains(sunH) || [2, 11].contains(venH) {
                financeNote = "Favorable cash-flow and review window: good timing to evaluate compensation, rebalance savings, or finalize well-researched financial decisions."
            } else if [6, 8, 12].contains(sunH) {
                financeNote = "Audit and optimize mode: review subscriptions, taxes, or insurance details, and hold off on impulsive big-ticket purchases."
            } else if [5, 9].contains(jupH) && jupSav >= 27 {
                financeNote = "Steady wealth-building phase: stick to disciplined, long-term investing rather than chasing short-term market noise."
            } else {
                financeNote = "Keep spending balanced and prioritize liquidity while focusing on \(housePlainMeaning(venH))."
            }

            // Relationships note changes every ~25-30 days with Venus & Sun
            let relationshipsNote: String
            if [1, 5, 7, 11].contains(venH) {
                relationshipsNote = "Venus in \(venT?.rashi.name ?? "") (House \(venH)) brings warmth, social ease, and constructive conversations with your partner and close friends."
            } else if [4, 9].contains(venH) {
                relationshipsNote = "Venus in House \(venH) encourages meaningful quality time, shared values, and deeper emotional reassurance."
            } else {
                relationshipsNote = "With Venus in House \(venH) and Mars in House \(marsH), keep communication patient and avoid letting work stress spill into personal talks."
            }

            // Family note blends Saturn + Sun/Moon/Venus context
            let familyNote: String
            if [2, 4].contains(sunH) || [2, 4].contains(venH) {
                familyNote = "Home and family matters take center stage—great month for family gatherings, household improvements, or resolving domestic logistics."
            } else {
                familyNote = "Keep household routines predictable (Saturn in House \(satH)) so family commitments stay smooth alongside your \(dashaCtx.label)."
            }

            // Wellness note varies by Sun, Mars, and Mercury houses
            let wellnessNote: String
            if [1, 6, 8, 12].contains(sunH) || [1, 6, 8].contains(marsH) {
                wellnessNote = "Pay extra attention to physical pacing, hydration, and sleep quality—channel high mental energy (Mercury in House \(mercH)) into regular exercise."
            } else {
                wellnessNote = "Steady energy overall; maintain consistent sleep and screen-free evening downtime to stay sharp."
            }

            // Growth & Travel note varies by Mercury, Sun, and Retrograde stations
            let stationDetail = stations.isEmpty
                ? ""
                : " Since \(stations.map { $0.graha.rawValue }.joined(separator: " & ")) \(stations.count == 1 ? "is" : "are") slowing down, build extra buffer time into schedules and double-check travel or contract details."
            let growthAndTravelNote: String
            if [3, 9, 12].contains(sunH) || [3, 9, 12].contains(mercH) {
                growthAndTravelNote = "Strong window for short trips, cross-border coordination, or learning a new skill (Personal Month \(personalMonth)).\(stationDetail)"
            } else {
                growthAndTravelNote = "Personal Month \(personalMonth) favors applying what you already know to practical milestones in \(housePlainMeaning(sunH)).\(stationDetail)"
            }

            let monthLabel = englishShortMonthName(month)
            _ = sunSav

            return MonthlyVarshikSlot(
                monthIndex: month,
                monthName: monthLabel,
                sunSign: sunSign,
                jupiterHouse: jupH,
                saturnHouse: satH,
                focusTheme: focusTheme,
                careerNote: careerNote,
                financeNote: financeNote,
                relationshipsNote: relationshipsNote,
                familyNote: familyNote,
                wellnessNote: wellnessNote,
                growthAndTravelNote: growthAndTravelNote
            )
        }
    }

    static func subPeriods(for parent: DashaSlot, childLevelName: String) -> [DashaSlot] {
        let totalDuration = parent.endDate.timeIntervalSince(parent.startDate)
        guard totalDuration > 0 else { return [] }
        let startIndex = dashaSequence.firstIndex(of: parent.lord) ?? 0
        var slots: [DashaSlot] = []
        var cursor = parent.startDate
        
        for i in 0..<9 {
            let lord = dashaSequence[(startIndex + i) % 9]
            let share = lord.dashaYears / 120.0
            let nextEnd = (i == 8) ? parent.endDate : cursor.addingTimeInterval(totalDuration * share)
            slots.append(DashaSlot(
                lord: lord,
                startDate: cursor,
                endDate: nextEnd,
                levelLabel: childLevelName
            ))
            cursor = nextEnd
        }
        return slots
    }
    
    static func monthlyPeriods(for pratyantar: DashaSlot) -> [DashaSlot] {
        let totalDays = max(1.0, pratyantar.endDate.timeIntervalSince(pratyantar.startDate) / 86400.0)
        let monthCount = max(1, Int(round(totalDays / 30.4375)))
        let startIndex = dashaSequence.firstIndex(of: pratyantar.lord) ?? 0
        var months: [DashaSlot] = []
        var cursor = pratyantar.startDate
        let stepSeconds = pratyantar.endDate.timeIntervalSince(pratyantar.startDate) / Double(monthCount)
        
        for m in 0..<monthCount {
            let lord = dashaSequence[(startIndex + m) % 9]
            let nextEnd = (m == monthCount - 1) ? pratyantar.endDate : cursor.addingTimeInterval(stepSeconds)
            months.append(DashaSlot(
                lord: lord,
                startDate: cursor,
                endDate: nextEnd,
                levelLabel: "Month \(m + 1) • \(lord.rawValue)"
            ))
            cursor = nextEnd
        }
        return months
    }
    
    static func reduceNumber(_ value: Int, allowMaster: Bool) -> Int {
        var n = abs(value)
        while n > 9 {
            if allowMaster && (n == 11 || n == 22 || n == 33) {
                return n
            }
            n = String(n).compactMap { Int(String($0)) }.reduce(0, +)
        }
        return n
    }
    
    static func numerologyProfile(for profile: BirthProfile, targetYear: Int) -> (
        mulank: Int, bhagyank: Int, vedicPersonalYear: Int,
        westernLifePath: Int, westernDestiny: Int, westernPersonalYear: Int
    ) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: profile.timeZoneIdentifier) ?? .current
        let comps = cal.dateComponents([.day, .month, .year], from: profile.birthDate)
        let day = comps.day ?? 1
        let month = comps.month ?? 1
        let year = comps.year ?? 1990
        
        let mulank = reduceNumber(day, allowMaster: false)
        let allDigits = "\(day)\(month)\(year)".compactMap { Int(String($0)) }.reduce(0, +)
        let bhagyank = reduceNumber(allDigits, allowMaster: false)
        let vedicPY = reduceNumber(day + month + targetYear, allowMaster: false)
        
        let wLifePath = reduceNumber(
            reduceNumber(day, allowMaster: true) +
            reduceNumber(month, allowMaster: true) +
            reduceNumber(year, allowMaster: true),
            allowMaster: true
        )
        
        let pythagoreanMap: [Character: Int] = [
            "A": 1, "J": 1, "S": 1, "B": 2, "K": 2, "T": 2, "C": 3, "L": 3, "U": 3,
            "D": 4, "M": 4, "V": 4, "E": 5, "N": 5, "W": 5, "F": 6, "O": 6, "X": 6,
            "G": 7, "P": 7, "Y": 7, "H": 8, "Q": 8, "Z": 8, "I": 9, "R": 9
        ]
        let nameSum = profile.name.uppercased().compactMap { pythagoreanMap[$0] }.reduce(0, +)
        let wDestiny = reduceNumber(nameSum > 0 ? nameSum : 1, allowMaster: true)
        let wPY = reduceNumber(day + month + targetYear, allowMaster: true)
        
        return (mulank, bhagyank, vedicPY, wLifePath, wDestiny, wPY)
    }
    
    // MARK: - Context-Aware Laal Kitaab Module
    
    static func laalKitaabInsights(for chart: ComputedChart) -> [(title: String, detail: String, upay: String)] {
        var results: [(String, String, String)] = []
        let av = ashtakavargaPrecisionReport(for: chart)
        let currentYear = Calendar(identifier: .gregorian).component(.year, from: Date())
        let num = numerologyProfile(for: chart.profile, targetYear: currentYear)
        let sleepingHouses: Set<Int> = [3, 6, 10, 11] // Classical Soya (sleeping) khana group
        
        for p in chart.planets where p.graha != .rahu && p.graha != .ketu {
            let prof = av.grahaProfiles.first(where: { $0.graha == p.graha })
            let isSleeping = sleepingHouses.contains(p.house) && !p.isRetrograde
            let isActivatedByYear = (p.house == num.vedicPersonalYear) || (p.rashi.rawValue == num.vedicPersonalYear)
            
            if p.house == p.graha.pakkaGhar {
                let statusNote = isActivatedByYear
                    ? "Activated in \(currentYear) Personal Year \(num.vedicPersonalYear); strong baseline reliability."
                    : "Permanent pillar of strength in your chart; yields steady long-term results."
                results.append((
                    "\(p.graha.rawValue) in Pakka Ghar (Khana #\(p.house))",
                    statusNote,
                    "Maintain clean discipline around \(p.graha.sanskrit) responsibilities; keep commitments transparent."
                ))
            } else if p.isCombust || p.dignityStatus == .debilitated || isSleeping {
                let stateLabel = p.isCombust ? "Combust (Asta)" : (p.dignityStatus == .debilitated ? "Debilitated (Neecha)" : "Dormant / Soya in Khana #\(p.house)")
                results.append((
                    "\(p.graha.rawValue) in Khana #\(p.house) • \(stateLabel)",
                    "Strength \(prof?.strengthScore ?? 50)/100\(isActivatedByYear ? " • Active in PY \(num.vedicPersonalYear)" : ""). Deliberate habit alignment helps awaken constructive expression.",
                    "Practice consistent daily routines tied to \(p.graha.sanskrit) and avoid rushed or reactive decisions."
                ))
            }
        }
        
        if let saturn = chart.planets.first(where: { $0.graha == .saturn }), saturn.house == 12 {
            results.append((
                "Shani in Khana #12",
                "Protects structured systems, long-distance work, and savings when boundaries are respected.",
                "Keep a small square piece of silver or structured reserve and avoid unlogged weekend overwork."
            ))
        }
        if let sun = chart.planets.first(where: { $0.graha == .sun }), sun.house == 10 {
            results.append((
                "Surya in Khana #10 (Command House)",
                "Grants direct executive authority and visibility when backed by written documentation.",
                "Maintain morning focus rituals and back leadership decisions with clear written records."
            ))
        }
        if results.isEmpty {
            let llHouse = chart.planets.first(where: { $0.graha == chart.lagna.lord })?.house ?? 1
            results.append((
                "Lagna Lord \(chart.lagna.lord.rawValue) Active (Khana #\(llHouse))",
                "Focus on strengthening Ascendant lord \(chart.lagna.lord.rawValue) in Khana #\(llHouse) during Personal Year \(num.vedicPersonalYear).",
                "Keep a steady daily anchor and prioritize clarity over haste before major commitments."
            ))
        }
        return Array(results.prefix(5))
    }
    
    // MARK: - Degree & Retrograde-Aware Bhrigu Nandi Nadi (BNN) Module
    
}
