//
//  SwissEphemerisBridge.swift
//  JyotishPro
//
//  Created by Amit Tumdi on 06.12.26.
//

import Foundation

struct SwissGrahaResult {
    let planetId: Int32
    let siderealLongitude: Double
    let latitude: Double
    let speedLongitude: Double
    let isRetrograde: Bool
}

struct SwissHouseResult {
    let siderealAscendant: Double
    let siderealMC: Double
    let cusps: [Double] // 12 house cusps (indices 0..<12 in sidereal degrees)
}

enum SwissEphemerisError: Error, LocalizedError {
    case calculationFailed(String)

    var errorDescription: String? {
        switch self {
        case .calculationFailed(let message):
            return message
        }
    }
}

final class SwissEphemerisBridge {
    static let shared = SwissEphemerisBridge()
    private var isInitialized = false

    private init() {}

    func configureIfNeeded() {
        guard !isInitialized else { return }

        // Locate bundled `ephe` directory if present; otherwise Swiss Ephemeris falls back to Moshier/built-in
        let ephePath: String
        if let bundledEphe = Bundle.main.url(forResource: "ephe", withExtension: nil)?.path {
            ephePath = bundledEphe
        } else {
            ephePath = ""
        }

        ephePath.withCString { cPath in
            swe_set_ephe_path(UnsafeMutablePointer<CChar>(mutating: cPath))
        }

        // Lahiri (Chitrapaksha) Ayanamsa
        swe_set_sid_mode(SE_SIDM_LAHIRI, 0, 0)
        isInitialized = true
    }

    func julianDayUT(date: Date) -> Double {
        configureIfNeeded()
        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(secondsFromGMT: 0)!
        let comps = utcCal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)

        let year = Int32(comps.year ?? 2000)
        let month = Int32(comps.month ?? 1)
        let day = Int32(comps.day ?? 1)
        let hourDouble = Double(comps.hour ?? 0)
            + Double(comps.minute ?? 0) / 60.0
            + Double(comps.second ?? 0) / 3600.0

        return swe_julday(year, month, day, hourDouble, SE_GREG_CAL)
    }

    func siderealPlanet(jdUT: Double, planetId: Int32, useSwissFiles: Bool = true) throws -> SwissGrahaResult {
        configureIfNeeded()

        let baseFlag: Int32 = useSwissFiles ? SEFLG_SWIEPH : SEFLG_MOSEPH
        let flags: Int32 = baseFlag | SEFLG_SIDEREAL | SEFLG_SPEED

        var xx = [Double](repeating: 0.0, count: 6)
        var serr = [CChar](repeating: 0, count: 256)

        let rc = swe_calc_ut(jdUT, planetId, flags, &xx, &serr)
        if rc < 0 {
            let msg = String(cString: serr)
            throw SwissEphemerisError.calculationFailed("swe_calc_ut error (\(planetId)): \(msg)")
        }

        let lon = normalize360(xx[0])
        let lat = xx[1]
        let speedLon = xx[3]

        return SwissGrahaResult(
            planetId: planetId,
            siderealLongitude: lon,
            latitude: lat,
            speedLongitude: speedLon,
            isRetrograde: speedLon < 0
        )
    }

    func siderealHouses(
            jdUT: Double,
            latitude: Double,
            longitude: Double,
            houseSystem: Int32 = 87 // 'W' whole sign: never fails at high latitudes
        ) throws -> SwissHouseResult {
        configureIfNeeded()

        var cusps = [Double](repeating: 0.0, count: 13) // 1-based in Swiss Ephemeris (1..12)
        var ascmc = [Double](repeating: 0.0, count: 10) // index 0 = Ascendant, index 1 = MC

        // swe_houses_ex supports sidereal flag SEFLG_SIDEREAL
        let rc = swe_houses_ex(
            jdUT,
            SEFLG_SIDEREAL,
            latitude,
            longitude,
            houseSystem,
            &cusps,
            &ascmc
        )

        if rc < 0 {
            throw SwissEphemerisError.calculationFailed("swe_houses_ex failed with code \(rc)")
        }

        let ayanamsa = swe_get_ayanamsa_ut(jdUT)
        let ascSidereal = normalize360(ascmc[0])
        let mcSidereal = normalize360(ascmc[1])
        let twelveCusps = (1...12).map { idx in
                        normalize360(cusps[idx])
        }
        return SwissHouseResult(
            siderealAscendant: ascSidereal,
            siderealMC: mcSidereal,
            cusps: twelveCusps
        )
    }

    private func normalize360(_ angle: Double) -> Double {
        let mod = angle.truncatingRemainder(dividingBy: 360.0)
        return mod < 0 ? mod + 360.0 : mod
    }
}
