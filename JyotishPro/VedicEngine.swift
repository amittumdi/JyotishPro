import Foundation
import MapKit
import Combine
import SwiftUI

// MARK: - Core Vedic Data Structures

enum AyanamsaSystem: String, CaseIterable, Identifiable, Codable {
    case lahiri = "Lahiri (Chitrapaksha)"
    case raman = "B.V. Raman"
    case trueChitrapaksha = "True Chitra Paksha"
    
    var id: String { rawValue }
}

enum HouseSystemMode: String, CaseIterable, Identifiable, Codable {
    case wholeSign = "Whole Sign (Bhava = Rashi)"
    case bhavaChalit = "Bhava Chalit (Midpoint)"
    
    var id: String { rawValue }
}

enum Rashi: Int, CaseIterable, Identifiable, Codable {
    case aries = 1, taurus, gemini, cancer, leo, virgo, libra, scorpio, sagittarius, capricorn, aquarius, pisces
    
    var id: Int { rawValue }
    
    var name: String {
        switch self {
        case .aries: return "Aries"
        case .taurus: return "Taurus"
        case .gemini: return "Gemini"
        case .cancer: return "Cancer"
        case .leo: return "Leo"
        case .virgo: return "Virgo"
        case .libra: return "Libra"
        case .scorpio: return "Scorpio"
        case .sagittarius: return "Sagittarius"
        case .capricorn: return "Capricorn"
        case .aquarius: return "Aquarius"
        case .pisces: return "Pisces"
        }
    }
    
    var sanskrit: String {
        switch self {
        case .aries: return "Mesha"
        case .taurus: return "Vrishabha"
        case .gemini: return "Mithuna"
        case .cancer: return "Karka"
        case .leo: return "Simha"
        case .virgo: return "Kanya"
        case .libra: return "Tula"
        case .scorpio: return "Vrishchika"
        case .sagittarius: return "Dhanu"
        case .capricorn: return "Makara"
        case .aquarius: return "Kumbha"
        case .pisces: return "Meena"
        }
    }
    
    var element: String {
        switch self {
        case .aries, .leo, .sagittarius: return "Fire"
        case .taurus, .virgo, .capricorn: return "Earth"
        case .gemini, .libra, .aquarius: return "Air"
        case .cancer, .scorpio, .pisces: return "Water"
        }
    }
    
    var lord: Graha {
        switch self {
        case .aries, .scorpio: return .mars
        case .taurus, .libra: return .venus
        case .gemini, .virgo: return .mercury
        case .cancer: return .moon
        case .leo: return .sun
        case .sagittarius, .pisces: return .jupiter
        case .capricorn, .aquarius: return .saturn
        }
    }
}

enum Graha: String, CaseIterable, Identifiable, Codable {
    case sun = "Sun"
    case moon = "Moon"
    case mars = "Mars"
    case mercury = "Mercury"
    case jupiter = "Jupiter"
    case venus = "Venus"
    case saturn = "Saturn"
    case rahu = "Rahu"
    case ketu = "Ketu"
    
    var id: String { rawValue }
    
    var shortCode: String {
        switch self {
        case .sun: return "Su"
        case .moon: return "Mo"
        case .mars: return "Ma"
        case .mercury: return "Me"
        case .jupiter: return "Ju"
        case .venus: return "Ve"
        case .saturn: return "Sa"
        case .rahu: return "Ra"
        case .ketu: return "Ke"
        }
    }
    
    var sanskrit: String {
        switch self {
        case .sun: return "Surya"
        case .moon: return "Chandra"
        case .mars: return "Mangal"
        case .mercury: return "Budha"
        case .jupiter: return "Guru"
        case .venus: return "Shukra"
        case .saturn: return "Shani"
        case .rahu: return "Rahu"
        case .ketu: return "Ketu"
        }
    }
    
    var dashaYears: Double {
        switch self {
        case .ketu: return 7
        case .venus: return 20
        case .sun: return 6
        case .moon: return 10
        case .mars: return 7
        case .rahu: return 18
        case .jupiter: return 16
        case .saturn: return 19
        case .mercury: return 17
        }
    }
    
    var pakkaGhar: Int {
        switch self {
        case .sun: return 1
        case .moon: return 4
        case .mars: return 3
        case .mercury: return 7
        case .jupiter: return 2
        case .venus: return 7
        case .saturn: return 8
        case .rahu: return 12
        case .ketu: return 6
        }
    }
}

enum DignityStatus: String {
    case exalted = "Exalted"
    case moolatrikona = "Moolatrikona"
    case debilitated = "Debilitated"
    case ownSign = "Own Sign"
    case normal = "Standard"
}

struct PlanetPosition: Identifiable {
    let id = UUID()
    let graha: Graha
    let siderealLongitude: Double
    let rashi: Rashi
    let degreeInSign: Double
    let house: Int
    let nakshatra: String
    let pada: Int
    let dignityLabel: String
    let dignityStatus: DignityStatus
    let isRetrograde: Bool
    var isCombust: Bool = false
    
    var formattedDegree: String {
        let deg = Int(degreeInSign)
        let min = Int((degreeInSign - Double(deg)) * 60.0)
        return String(format: "%02d°%02d'", deg, min)
    }
    
    var compactDegree: String {
        String(format: "%.2f°", degreeInSign)
    }
}

struct DashaSlot: Identifiable {
    let id = UUID()
    let lord: Graha
    let startDate: Date
    let endDate: Date
    let levelLabel: String
}

struct VarshikphalForecast: Identifiable {
    let id = UUID()
    let year: Int
    let themeTitle: String
    let careerAndAuthority: String
    let wealthAndAssets: String
    let relationshipsAndMarriage: String
    let familyAndHome: String
    let healthAndVitality: String
    let educationAndGrowth: String
    let travelAndRelocation: String
    let remediesAndFocus: String
    let keyTransits: [String]
}

struct MonthlyVarshikSlot: Identifiable {
    let id = UUID()
    let monthIndex: Int
    let monthName: String
    let sunSign: Rashi
    let jupiterHouse: Int
    let saturnHouse: Int
    let focusTheme: String
    let careerNote: String
    let financeNote: String
    let relationshipsNote: String
    let familyNote: String
    let wellnessNote: String
    let growthAndTravelNote: String
}

struct BirthProfile: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var birthDate: Date
    var city: String
    var latitude: Double
    var longitude: Double
    var timeZoneIdentifier: String
    var ayanamsaSystem: AyanamsaSystem = .lahiri
    var houseSystemMode: HouseSystemMode = .wholeSign
    
    static let defaultProfile = BirthProfile(
        name: "My Chart",
        birthDate: Date(),
        city: "Berlin, Germany",
        latitude: 52.5200,
        longitude: 13.4050,
        timeZoneIdentifier: "Europe/Berlin",
        ayanamsaSystem: .lahiri,
        houseSystemMode: .wholeSign
    )
}

// MARK: - Local Persistence Store

final class ProfileStore: ObservableObject {
    @Published var profiles: [BirthProfile] = [] {
        didSet { save() }
    }
    @Published var selectedProfileID: UUID? {
        didSet {
            if let id = selectedProfileID {
                UserDefaults.standard.set(id.uuidString, forKey: "selected_profile_id_v4")
            } else {
                UserDefaults.standard.removeObject(forKey: "selected_profile_id_v4")
            }
        }
    }
    
    private let storageKey = "jyotish_saved_profiles_v4"
    
    init() {
        load()
        if profiles.isEmpty {
            profiles = [.defaultProfile]
            selectedProfileID = profiles.first?.id
        }
    }
    
    var activeProfile: BirthProfile {
        if let id = selectedProfileID, let match = profiles.first(where: { $0.id == id }) {
            return match
        }
        return profiles.first ?? .defaultProfile
    }
    
    func add(_ profile: BirthProfile) {
        profiles.append(profile)
        selectedProfileID = profile.id
    }
    
    func update(_ profile: BirthProfile) {
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
            if selectedProfileID == nil {
                selectedProfileID = profile.id
            }
        }
    }
    
    func delete(at offsets: IndexSet) {
        profiles.remove(atOffsets: offsets)
        if profiles.isEmpty {
            profiles = [.defaultProfile]
        }
        if let current = selectedProfileID, !profiles.contains(where: { $0.id == current }) {
            selectedProfileID = profiles.first?.id
        }
    }
    
    private func save() {
        if let encoded = try? JSONEncoder().encode(profiles) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }
    
    private func load() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([BirthProfile].self, from: data) {
            self.profiles = decoded
        }
        if let idString = UserDefaults.standard.string(forKey: "selected_profile_id_v4"),
           let uuid = UUID(uuidString: idString) {
            self.selectedProfileID = uuid
        } else {
            self.selectedProfileID = profiles.first?.id
        }
    }
}

struct ComputedChart {
    let profile: BirthProfile
    let ayanamsa: Double
    let ascendantLongitude: Double
    let lagna: Rashi
    let lagnaDegree: Double
    let lagnaNakshatra: String
    let lagnaPada: Int
    let moonRashi: Rashi
    let birthStar: String
    let birthStarPada: Int
    let planets: [PlanetPosition]
    let mahadashas: [DashaSlot]
    
    var lagnaFormattedDegree: String {
        let deg = Int(lagnaDegree)
        let min = Int((lagnaDegree - Double(deg)) * 60.0)
        return String(format: "%02d°%02d'", deg, min)
    }
}

struct BNNTrinePrediction: Identifiable {
    let id = UUID()
    let direction: String
    let degreeChain: String
    let prediction: String
}

// MARK: - Sidereal Vedic Astronomical Engine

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
    
    static func julianDay(from date: Date) -> Double {
        (date.timeIntervalSince1970 / 86400.0) + 2440587.5
    }
    
    static func lahiriAyanamsa(jd: Double) -> Double {
        let t = (jd - 2451545.0) / 36525.0
        return 23.857092 + (1.396971 * t) + (0.000308 * t * t)
    }
    
    /// Computes ayanamsa offset (in degrees) for the chosen system relative to Lahiri/Swiss default
    static func ayanamsaDelta(for system: AyanamsaSystem, jd: Double) -> Double {
        switch system {
        case .lahiri:
            return 0.0
        case .raman:
            // Raman ayanamsa typically trails Lahiri by ~1°23' (1.38°)
            return -1.38
        case .trueChitrapaksha:
            // Slight secular refinement around Spica / Chitrapaksha epoch
            let t = (jd - 2451545.0) / 36525.0
            return -0.004 * t
        }
    }
    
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

    private static func housePlainMeaning(_ house: Int) -> String {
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

    private static func activeDashaContext(for chart: ComputedChart, on date: Date) -> (maha: Graha?, antar: Graha?, label: String) {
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
        var comps = DateComponents()
        comps.year = year
        comps.month = 6
        comps.day = 15
        comps.hour = 12
        let midYearDate = Calendar(identifier: .gregorian).date(from: comps) ?? Date()
        let transits = todayTransits(for: chart, on: midYearDate)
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

    private static func englishShortMonthName(_ month: Int) -> String {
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
    
    static func bhriguNandiNadiPredictions(for chart: ComputedChart) -> [BNNTrinePrediction] {
        let groups: [(String, [Rashi], String)] = [
            (
                "East (Fire — Aries, Leo, Sagittarius)",
                [.aries, .leo, .sagittarius],
                "Governs leadership authority, role visibility, and decisive action."
            ),
            (
                "South (Earth — Taurus, Virgo, Capricorn)",
                [.taurus, .virgo, .capricorn],
                "Governs wealth creation, operational execution, and tangible career delivery."
            ),
            (
                "West (Air — Gemini, Libra, Aquarius)",
                [.gemini, .libra, .aquarius],
                "Governs negotiations, partnerships, contracts, and strategic communication."
            ),
            (
                "North (Water — Cancer, Scorpio, Pisces)",
                [.cancer, .scorpio, .pisces],
                "Governs emotional resilience, home peace, intuition, and inner recovery."
            )
        ]
        
        return groups.map { dir, signs, baseMeaning in
            let matching = chart.planets
                .filter { signs.contains($0.rashi) }
                .sorted { $0.degreeInSign < $1.degreeInSign }
            
            if matching.isEmpty {
                return BNNTrinePrediction(
                    direction: dir,
                    degreeChain: "No natal Grahas in this trine",
                    prediction: "\(baseMeaning) Triggered dynamically when transit Grahas enter \(signs.map(\.name).joined(separator: ", "))."
                )
            }
            
            let chain = matching
                .map { p in
                    let dirTag = p.isRetrograde ? "R←" : "→"
                    return "\(p.graha.shortCode) (\(p.rashi.name.prefix(3)) \(String(format: "%.1f°", p.degreeInSign)) \(dirTag))"
                }
                .joined(separator: " • ")
            
            let retroPlanets = matching.filter { $0.isRetrograde && $0.graha != .rahu && $0.graha != .ketu }
            let first = matching.first!
            let last = matching.last!
            
            let motionNote: String
            if matching.count > 1 {
                motionNote = " Direct progression runs from \(first.graha.rawValue) (\(String(format: "%.1f°", first.degreeInSign))) toward \(last.graha.rawValue) (\(String(format: "%.1f°", last.degreeInSign)))."
            } else {
                motionNote = " Anchored by \(first.graha.rawValue) at \(String(format: "%.1f°", first.degreeInSign)) in \(first.rashi.name)."
            }
            
            let retroNote = retroPlanets.isEmpty
                ? ""
                : " Retrograde \(retroPlanets.map(\.graha.rawValue).joined(separator: ", ")) reviews earlier degree themes and revisits prior commitments."
            
            return BNNTrinePrediction(
                direction: dir,
                degreeChain: chain,
                prediction: baseMeaning + motionNote + retroNote
            )
        }
    }
}

// MARK: - Native Location Autocomplete (MapKit)

final class LocationSearchManager: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var query: String = "" {
        didSet {
            if query.trimmingCharacters(in: .whitespaces).count >= 2 {
                completer.queryFragment = query
            } else {
                suggestions = []
            }
        }
    }
    @Published var suggestions: [MKLocalSearchCompletion] = []
    
    private let completer = MKLocalSearchCompleter()
    
    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = .address
    }
    
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        DispatchQueue.main.async {
            self.suggestions = Array(completer.results.prefix(6))
        }
    }
    
    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.suggestions = []
        }
    }
    
    func resolve(completion: MKLocalSearchCompletion, handler: @escaping (String, Double, Double, String) -> Void) {
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        search.start { response, _ in
            guard let item = response?.mapItems.first else { return }
            let coord = item.location.coordinate
            let tzId = item.timeZone?.identifier ?? TimeZone.current.identifier
            let fullName = [completion.title, completion.subtitle]
                .filter { !$0.isEmpty }
                .joined(separator: ", ")
            DispatchQueue.main.async {
                handler(fullName, coord.latitude, coord.longitude, tzId)
            }
        }
    }
}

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
    
    private static func lagnaLongitude(for chart: ComputedChart) -> Double {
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
    
    private static func dashaWindows(for grahas: [Graha], in chart: ComputedChart) -> [String] {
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
    
    private static func exaltationSign(for graha: Graha) -> Rashi? {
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
    
    private static func isKendra(_ house: Int) -> Bool {
        [1, 4, 7, 10].contains(house)
    }
    
    private static func isTrikona(_ house: Int) -> Bool {
        [1, 5, 9].contains(house)
    }
    
    private static func houseLord(house: Int, ascendant: Rashi) -> Graha {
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
    static func kartariStatus(forHouse house: Int, in planets: [PlanetPosition]) -> String {
        let prevH = ((house + 10) % 12) + 1
        let nextH = (house % 12) + 1
        let benefics: Set<Graha> = [.jupiter, .venus, .mercury]
        let malefics: Set<Graha> = [.saturn, .mars, .rahu, .ketu]
        
        let prevBen = planets.contains { $0.house == prevH && benefics.contains($0.graha) }
        let nextBen = planets.contains { $0.house == nextH && benefics.contains($0.graha) }
        if prevBen && nextBen { return "Shubhakartari (Benefic-Hemmed)" }
        
        let prevMal = planets.contains { $0.house == prevH && malefics.contains($0.graha) }
        let nextMal = planets.contains { $0.house == nextH && malefics.contains($0.graha) }
        if prevMal && nextMal { return "Papakartari (Malefic-Hemmed)" }
        
        return "Balanced"
    }
    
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
    
    private static let bavaBeneficHouses: [Graha: [Graha: [Int]]] = [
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
            .rahu: [1, 2, 3, 4, 5, 7, 8, 9, 10, 11]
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
            .rahu: [3, 4, 6, 10, 11, 12]
        ]
    ]
    
    private static let combustionThresholdDegrees: [Graha: Double] = [
        .moon: 12.0,
        .mars: 17.0,
        .mercury: 14.0,
        .jupiter: 11.0,
        .venus: 10.0,
        .saturn: 15.0
    ]
    
    private static let taraNames: [String] = [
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
    
    static func precisionYearlySynthesis(for chart: ComputedChart, year: Int) -> String {
        var comps = DateComponents()
        comps.year = year
        comps.month = 6
        comps.day = 15
        comps.hour = 12
        let midYear = Calendar(identifier: .gregorian).date(from: comps) ?? Date()

        let av = ashtakavargaPrecisionReport(for: chart)
        let transits = todayTransits(for: chart, on: midYear)
        let jupH = transits.first(where: { $0.graha == .jupiter })?.house ?? 9
        let satH = transits.first(where: { $0.graha == .saturn })?.house ?? 4
        let dashaCtx = activeDashaContext(for: chart, on: midYear)
        let vargottamaNames = av.grahaProfiles.filter { $0.isVargottama }.map { $0.graha.rawValue }
        let vargoText = vargottamaNames.isEmpty ? "balanced inner strengths" : "core strengths in \(vargottamaNames.joined(separator: ", "))"

        return "You are moving through your \(dashaCtx.label). Growth energy highlights \(housePlainMeaning(jupH)) (House \(jupH)), while long-term discipline focuses on \(housePlainMeaning(satH)) (House \(satH)), backed by \(vargoText)."
    }

    static func precisionMonthlySynthesis(for chart: ComputedChart, year: Int, month: Int) -> String {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = 15
        comps.hour = 12
        let sampleDate = Calendar(identifier: .gregorian).date(from: comps) ?? Date()

        let transits = todayTransits(for: chart, on: sampleDate)
        let sunH = transits.first(where: { $0.graha == .sun })?.house ?? 1
        let mercH = transits.first(where: { $0.graha == .mercury })?.house ?? 1
        let dashaCtx = activeDashaContext(for: chart, on: sampleDate)
        let retroList = retrogradeTransits(for: chart, on: sampleDate)
        let retroText = retroList.isEmpty
            ? "Forward momentum—good for steady progress"
            : "\(retroList.map { $0.rawValue }.joined(separator: ", ")) retrograde—review details & avoid rushing"

        return "[\(dashaCtx.label)] Spotlight on \(housePlainMeaning(sunH)) (Sun H\(sunH)) & planning around \(housePlainMeaning(mercH)) • \(retroText)."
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
    
    private static func targetHouses(forArea area: String) -> Set<Int> {
        let lower = area.lowercased()
        if lower.contains("wealth") { return [2, 5, 9, 11] }
        if lower.contains("partner") || lower.contains("harmony") { return [1, 4, 5, 7, 11] }
        if lower.contains("travel") || lower.contains("reloc") { return [3, 4, 9, 12] }
        return [1, 6, 10, 11] // Career & Leadership
    }
    
    private static func grahaAspectsHouse(graha: Graha, fromHouse: Int, targetHouse: Int) -> Bool {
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
    private static func hasTransitVedha(transitGraha: Graha, house: Int, transits: [PlanetPosition]) -> Bool {
        let vedhaMap: [Graha: [Int: Int]] = [
            .jupiter: [1: 5, 2: 12, 3: 11, 4: 10, 5: 1, 6: 8, 7: 7, 8: 6, 9: 9, 10: 4, 11: 3, 12: 2],
            .saturn: [3: 12, 6: 9, 11: 5]
        ]
        guard let obstructedByHouse = vedhaMap[transitGraha]?[house] else { return false }
        return transits.contains { $0.graha != transitGraha && $0.house == obstructedByHouse }
    }
    
    private static func houseAspectStrength(graha: Graha, fromHouse: Int, targetHouse: Int) -> Double {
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

struct ChartSynastrySummary {
    let profileAName: String
    let profileBName: String
    let moonSignRelation: String
    let navamshaLagnaMatch: Bool
    let manglikCrossNote: String
    let overallHarmonyNote: String
}

extension VedicAstrologyEngine {
    
    static func compareCharts(chartA: ComputedChart, chartB: ComputedChart) -> ChartSynastrySummary {
        let vargaA = multiVargaSnapshot(for: chartA)
        let vargaB = multiVargaSnapshot(for: chartB)
        let forecastA = generalLifeForecast(for: chartA)
        let forecastB = generalLifeForecast(for: chartB)
        
        let bMoonFromA = houseNumber(rashi: chartB.moonRashi, ascendant: chartA.moonRashi)
        let aMoonFromB = houseNumber(rashi: chartA.moonRashi, ascendant: chartB.moonRashi)
        
        let moonRelation: String
        if bMoonFromA == 1 {
            moonRelation = "Same Moon Rashi (\(chartA.moonRashi.name)) — strong intuitive resonance"
        } else if [5, 9].contains(bMoonFromA) || [5, 9].contains(aMoonFromB) {
            moonRelation = "Trikona Moon link (H\(bMoonFromA) / H\(aMoonFromB)) — natural emotional rapport"
        } else if [6, 8, 12].contains(bMoonFromA) || [6, 8, 12].contains(aMoonFromB) {
            moonRelation = "6/8/12 Moon axis (H\(bMoonFromA) / H\(aMoonFromB)) — benefits from clear communication & space"
        } else {
            moonRelation = "Moon axis H\(bMoonFromA) / H\(aMoonFromB) — practical, complementary rhythm"
        }
        
        let d9Match = (vargaA.lagnaD9 == vargaB.lagnaD9)
        let manglikNote = "\(chartA.profile.name): \(forecastA.manglikStatus) • \(chartB.profile.name): \(forecastB.manglikStatus)"
        let overall = d9Match
            ? "Shared D9 Navamsha Lagna (\(vargaA.lagnaD9.name)) reinforces long-term alignment and shared values."
            : "Distinct D9 Navamsha Lagnas (\(vargaA.lagnaD9.name) & \(vargaB.lagnaD9.name)) bring complementary strengths across daily life."
        
        return ChartSynastrySummary(
            profileAName: chartA.profile.name,
            profileBName: chartB.profile.name,
            moonSignRelation: moonRelation,
            navamshaLagnaMatch: d9Match,
            manglikCrossNote: manglikNote,
            overallHarmonyNote: overall
        )
    }
}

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

struct TransitIngressEvent: Identifiable {
    let id = UUID()
    let date: Date
    let graha: Graha
    let fromRashi: Rashi
    let toRashi: Rashi
    let houseFromLagna: Int
    let savBindu: Int
    let isRetrograde: Bool
    let summary: String
}

extension VedicAstrologyEngine {
    
    /// Approximate local sunrise & sunset for a given date, coordinates, and time zone
    static func approximateSunriseSunset(for date: Date, latitude: Double, longitude: Double, timeZoneIdentifier: String) -> (sunrise: Date, sunset: Date) {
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
    
    private static func dayChoghadiyaOrder(for weekday1To7: Int) -> [ChoghadiyaType] {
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
    
    private static func nightChoghadiyaOrder(for weekday1To7: Int) -> [ChoghadiyaType] {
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
    
    /// Refines a sign-change date to a narrower 2-hour window around the crossing
    static func refineIngressTimestamp(
        for chart: ComputedChart,
        graha: Graha,
        around date: Date,
        toRashi: Rashi
    ) -> Date {
        var low = date.addingTimeInterval(-86400.0)
        var high = date
        for _ in 0..<6 {
            let mid = low.addingTimeInterval(high.timeIntervalSince(low) * 0.5)
            let pos = todayTransits(for: chart, on: mid).first(where: { $0.graha == graha })
            if pos?.rashi == toRashi {
                high = mid
            } else {
                low = mid
            }
        }
        return high
    }
    
    /// Scans upcoming sign ingresses for slow/medium transits over the next N days (default 180 days)
    static func upcomingTransits(for chart: ComputedChart, from startDate: Date = Date(), daysAhead: Int = 180) -> [TransitIngressEvent] {
        let trackedGrahas: [Graha] = [.mars, .mercury, .jupiter, .venus, .saturn, .rahu]
        let av = ashtakavargaPrecisionReport(for: chart)
        var events: [TransitIngressEvent] = []
        
        var prevPositions = todayTransits(for: chart, on: startDate)
        let stepSeconds: TimeInterval = 86400.0
        let totalSteps = max(1, daysAhead)
        
        for step in 1...totalSteps {
            let sampleDate = startDate.addingTimeInterval(Double(step) * stepSeconds)
            let currentPositions = todayTransits(for: chart, on: sampleDate)
            
            for g in trackedGrahas {
                guard let prev = prevPositions.first(where: { $0.graha == g }),
                      let curr = currentPositions.first(where: { $0.graha == g }),
                      prev.rashi != curr.rashi else { continue }
                
                let exactDate = refineIngressTimestamp(for: chart, graha: g, around: sampleDate, toRashi: curr.rashi)
                let sav = av.sarvashtakavargaBindus[max(0, min(11, curr.rashi.rawValue - 1))]
                let dirLabel = curr.isRetrograde ? "Retrograde into" : "Enters"
                events.append(TransitIngressEvent(
                    date: exactDate,
                    graha: g,
                    fromRashi: prev.rashi,
                    toRashi: curr.rashi,
                    houseFromLagna: curr.house,
                    savBindu: sav,
                    isRetrograde: curr.isRetrograde,
                    summary: "\(g.rawValue) \(dirLabel) \(curr.rashi.name) (House \(curr.house), SAV \(sav))"
                ))
            }
            
            prevPositions = currentPositions
        }
        
        return events
    }
}

// MARK: - Actionable Decision Briefs & Tripod Overlaps

struct ActionDecisionBrief {
    let headline: String
    let doMoreOf: [String]
    let paceYourselfOn: [String]
    let dashaTransitNote: String
}

extension VedicAstrologyEngine {
    
    static func actionDecisionBrief(
        for chart: ComputedChart,
        on date: Date = Date(),
        priorityArea: String = "Career & Leadership"
    ) -> ActionDecisionBrief {
        let scores = lifeAreaScores(for: chart, on: date)
        let areaKey = priorityArea.lowercased()
        let topArea = scores.first(where: { $0.area.localizedCaseInsensitiveContains(priorityArea.components(separatedBy: " ").first ?? "") }) ?? scores.first
        let areaLabel = topArea?.area ?? priorityArea
        let tripod = tripodEvaluation(for: chart, area: areaLabel, on: date)
        
        let transits = todayTransits(for: chart, on: date)
        let moonT = transits.first(where: { $0.graha == .moon })
        let jupT = transits.first(where: { $0.graha == .jupiter })
        let venT = transits.first(where: { $0.graha == .venus })
        let mercT = transits.first(where: { $0.graha == .mercury })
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
        let dashaText = activeDashaSummary(for: chart, on: date)
        
        let pct = topArea?.confidencePercent ?? 60
        let posture = topArea?.posture ?? "Steady"
        
        var doMore: [String] = [
            "Lead with \(areaLabel) (\(pct)% confidence — \(posture)): anchor decisions in clear criteria and measurable next steps."
        ]
        var paceItems: [String] = []
        
        if areaKey.contains("wealth") {
            doMore.append("Review budgets, asset allocations, and recurring commitments while Jupiter sits in House \(jupT?.house ?? 4) (SAV avg \(tripod.savAverage)) and Venus moves through \(venT?.rashi.name ?? "Libra").")
            doMore.append("Favor disciplined, high-value structure over quick wins.")
            paceItems.append("Hold off on impulse buys, leveraged positions, or unverified terms while slow transits are shifting.")
        } else if areaKey.contains("partner") || areaKey.contains("harmony") {
            doMore.append("Prioritize calm, unhurried dialogue and clear expectations with close partners or family (Venus in \(venT?.rashi.name ?? "Libra")).")
            doMore.append("Create space for listening before offering solutions.")
            paceItems.append(precision.isChandrashtama
                ? "Avoid sensitive emotional debates today—revisit delicate topics when lunar tension eases."
                : "Don't read unspoken tension into quiet moments; ask directly and keep boundaries gentle.")
        } else if areaKey.contains("travel") || areaKey.contains("reloc") {
            doMore.append("Organize routes, bookings, and schedules early while Mercury travels through \(mercT?.rashi.name ?? "Scorpio") and Jupiter is in House \(jupT?.house ?? 4).")
            doMore.append("Use transit/commute time for focused audio notes or light planning.")
            paceItems.append("Build extra buffer time into departure/arrival windows and double-check confirmations.")
        } else {
            doMore.append("Focus on high-leverage execution, stakeholder alignment, and clean documentation while Jupiter is in House \(jupT?.house ?? 4).")
            doMore.append("Protect deep-work blocks for key deliverables and decisions.")
            paceItems.append("Avoid overcommitting scope or locking in rigid deadlines before verifying dependencies.")
        }
        
        if tripod.hasVedhaObstruction {
            paceItems.append("Transit Vedha detected on a key aspect—verify assumptions and keep backup plans ready.")
        }
        if !stations.isEmpty {
            let names = stations.map { $0.graha.rawValue }.joined(separator: ", ")
            paceItems.append("Keep extra flexibility around station/retrograde shifts (\(names)).")
        }
        
        let headline = "\(areaLabel): \(posture) (\(pct)%)"
        let dashaTransitNote = "\(dashaText) • \(tripod.drivers.joined(separator: " • ")) • Timing signals reflect probabilistic alignment rather than fixed outcomes."
        
        return ActionDecisionBrief(
            headline: headline,
            doMoreOf: doMore,
            paceYourselfOn: paceItems,
            dashaTransitNote: dashaTransitNote
        )
    }
}

// MARK: - Historical Backtesting Harness

struct BacktestMilestone: Identifiable {
    let id = UUID()
    let date: Date
    let label: String
    let focusArea: String
}

struct BacktestSnapshotResult: Identifiable {
    let id = UUID()
    let milestone: BacktestMilestone
    let activeDasha: String
    let scorePercent: Int
    let signalAlignment: String
    let drivers: [String]
}

extension VedicAstrologyEngine {
    
    static func runBacktest(for chart: ComputedChart, milestones: [BacktestMilestone]) -> [BacktestSnapshotResult] {
        milestones.map { item in
            let dasha = activeDashaSummary(for: chart, on: item.date)
            let tripod = tripodEvaluation(for: chart, area: item.focusArea, on: item.date)
            let areaScore = lifeAreaScores(for: chart, on: item.date)
                .first(where: { $0.area == item.focusArea })?.confidencePercent ?? 55
            let vedhaTag = tripod.hasVedhaObstruction ? ["Vedha Active"] : []
            return BacktestSnapshotResult(
                milestone: item,
                activeDasha: dasha,
                scorePercent: areaScore,
                signalAlignment: tripod.signalAlignmentLabel,
                drivers: tripod.drivers + vedhaTag
            )
        }
    }
}
