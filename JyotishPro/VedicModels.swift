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

