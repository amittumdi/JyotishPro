//
//  KundliChartView.swift
//  JyotishPro
//
//  Created by Amit Tumdi on 11.12.26.
//

import SwiftUI

// MARK: - Models

enum ChartBasis: String, CaseIterable {
    case lagna = "Lagna Chart"
    case moon = "Moon Chart"
}

enum OverlayMode: String, CaseIterable {
    case overlay = "Natal + Today's"
    case natalOnly = "Natal Only"
}

enum AspectFilter: String, CaseIterable, Identifiable {
    case off = "Off"
    case jupiter = "♃ Jupiter"
    case saturn = "♄ Saturn"
    case mars = "♂ Mars"
    case all = "All"
    
    var id: String { rawValue }
    
    var planetCode: String? {
        switch self {
        case .jupiter: return "Ju"
        case .saturn: return "Sa"
        case .mars: return "Ma"
        default: return nil
        }
    }
}

enum Dignity {
    case normal, exalted, debilitated
}

struct RashiInfo {
    let number: Int
    let name: String
    let shortName: String
    let symbol: String
    
    static let all: [Int: RashiInfo] = [
        1:  RashiInfo(number: 1,  name: "Aries",       shortName: "Ari", symbol: "♈"),
        2:  RashiInfo(number: 2,  name: "Taurus",      shortName: "Tau", symbol: "♉"),
        3:  RashiInfo(number: 3,  name: "Gemini",      shortName: "Gem", symbol: "♊"),
        4:  RashiInfo(number: 4,  name: "Cancer",      shortName: "Can", symbol: "♋"),
        5:  RashiInfo(number: 5,  name: "Leo",         shortName: "Leo", symbol: "♌"),
        6:  RashiInfo(number: 6,  name: "Virgo",       shortName: "Vir", symbol: "♍"),
        7:  RashiInfo(number: 7,  name: "Libra",       shortName: "Lib", symbol: "♎"),
        8:  RashiInfo(number: 8,  name: "Scorpio",     shortName: "Sco", symbol: "♏"),
        9:  RashiInfo(number: 9,  name: "Sagittarius", shortName: "Sag", symbol: "♐"),
        10: RashiInfo(number: 10, name: "Capricorn",   shortName: "Cap", symbol: "♑"),
        11: RashiInfo(number: 11, name: "Aquarius",    shortName: "Aqu", symbol: "♒"),
        12: RashiInfo(number: 12, name: "Pisces",      shortName: "Pis", symbol: "♓")
    ]
}

struct PlanetPlacement: Identifiable {
    let id: String          // e.g., "Su", "Mo"
    let symbol: String      // e.g., "☉", "☽"
    let name: String        // e.g., "Sun", "Moon"
    let rashi: Int          // 1...12
    let degreeText: String  // e.g., "17.07°"
    var dignity: Dignity = .normal
    var isRetrograde: Bool = false
}

// MARK: - Main View

struct KundliChartView: View {
    // Sample Data (Replace with your live ephemeris / birth chart model)
    let lagnaRashi: Int = 8 // Scorpio
    
    let natalPlanets: [PlanetPlacement] = [
        PlanetPlacement(id: "Su", symbol: "☉", name: "Sun",     rashi: 5,  degreeText: "17.07°"),
        PlanetPlacement(id: "Mo", symbol: "☽", name: "Moon",    rashi: 1,  degreeText: "1.15°✦"),
        PlanetPlacement(id: "Ma", symbol: "♂", name: "Mars",    rashi: 5,  degreeText: "2.05°"),
        PlanetPlacement(id: "Me", symbol: "☿", name: "Mercury", rashi: 5,  degreeText: "0.54°"),
        PlanetPlacement(id: "Ju", symbol: "♃", name: "Jupiter", rashi: 10, degreeText: "14.90°", dignity: .debilitated),
        PlanetPlacement(id: "Ve", symbol: "♀", name: "Venus",   rashi: 4,  degreeText: "13.64°"),
        PlanetPlacement(id: "Sa", symbol: "♄", name: "Saturn",  rashi: 7,  degreeText: "29.05°", dignity: .exalted),
        PlanetPlacement(id: "Ra", symbol: "☊", name: "Rahu",    rashi: 1,  degreeText: "18.51°"),
        PlanetPlacement(id: "Ke", symbol: "☋", name: "Ketu",    rashi: 7,  degreeText: "18.51°")
    ]
    
    let transitPlanets: [PlanetPlacement] = [
        PlanetPlacement(id: "Su", symbol: "☉", name: "Sun",     rashi: 8,  degreeText: "25.46°"),
        PlanetPlacement(id: "Mo", symbol: "☽", name: "Moon",    rashi: 9,  degreeText: "24.80°"),
        PlanetPlacement(id: "Ma", symbol: "♂", name: "Mars",    rashi: 5,  degreeText: "11.32°"),
        PlanetPlacement(id: "Me", symbol: "☿", name: "Mercury", rashi: 8,  degreeText: "13.97°"),
        PlanetPlacement(id: "Ju", symbol: "♃", name: "Jupiter", rashi: 5,  degreeText: "2.79°"),
        PlanetPlacement(id: "Ve", symbol: "♀", name: "Venus",   rashi: 7,  degreeText: "11.01°"),
        PlanetPlacement(id: "Sa", symbol: "♄", name: "Saturn",  rashi: 12, degreeText: "13.70°"),
        PlanetPlacement(id: "Ra", symbol: "☊", name: "Rahu",    rashi: 10, degreeText: "29.68°R", isRetrograde: true),
        PlanetPlacement(id: "Ke", symbol: "☋", name: "Ketu",    rashi: 4,  degreeText: "29.68°R", isRetrograde: true)
    ]
    
    @State private var selectedBasis: ChartBasis = .lagna
    @State private var overlayMode: OverlayMode = .overlay
    @State private var selectedAspect: AspectFilter = .jupiter
    
    // Base Rashi for House 1 (Scorpio for Lagna, Natal Moon's Rashi for Moon Chart)
    private var baseRashi: Int {
        switch selectedBasis {
        case .lagna:
            return lagnaRashi
        case .moon:
            return natalPlanets.first(where: { $0.id == "Mo" })?.rashi ?? lagnaRashi
        }
    }
    
    private func houseForRashi(_ rashi: Int) -> Int {
        return ((rashi - baseRashi + 12) % 12) + 1
    }
    
    private func rashiForHouse(_ house: Int) -> Int {
        return ((baseRashi + house - 2) % 12) + 1
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // 1. Lagna vs Moon Segmented Switcher
                Picker("Chart Basis", selection: $selectedBasis) {
                    ForEach(ChartBasis.allCases, id: \.self) { basis in
                        Text(basis.rawValue).tag(basis)
                    }
                }
                .pickerStyle(.segmented)
                
                // 2. Natal + Today's Transit Overlay Bar
                overlayHeaderBar
                
                // 3. Legend & Active Chart Title
                legendHeader
                
                // 4. Unified North Indian Diamond Chart
                NorthIndianDiamondView(
                    baseRashi: baseRashi,
                    natalPlanets: natalPlanets,
                    transitPlanets: transitPlanets,
                    overlayMode: overlayMode,
                    selectedAspect: selectedAspect
                )
                .aspectRatio(1, contentMode: .fit)
                .background(Color(red: 0.10, green: 0.10, blue: 0.11))
                .cornerRadius(8)
                
                // 5. Planetary Aspects Selector
                aspectSelectorSection
                
                // 6. Dynamic Planet Shift Comparison (Natal -> Today)
                planetShiftList
            }
            .padding(16)
        }
        .background(Color(red: 0.07, green: 0.07, blue: 0.08).ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Subviews
    
    private var overlayHeaderBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Natal + Today's Transit Overlay")
                    .font(.caption.bold())
                    .foregroundColor(Color(red: 0.83, green: 0.64, blue: 0.22))
                Text("Faded = Birth • Bold (→) = Live Transit")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            HStack(spacing: 2) {
                ForEach(OverlayMode.allCases, id: \.self) { mode in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            overlayMode = mode
                        }
                    } label: {
                        Text(mode.rawValue)
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                overlayMode == mode
                                ? Color(red: 0.83, green: 0.64, blue: 0.22)
                                : Color.clear
                            )
                            .foregroundColor(overlayMode == mode ? .black : .gray)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(2)
            .background(Color(white: 0.16))
            .clipShape(Capsule())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(red: 0.83, green: 0.64, blue: 0.22).opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(red: 0.83, green: 0.64, blue: 0.22).opacity(0.25), lineWidth: 1)
        )
        .cornerRadius(12)
    }
    
    private var legendHeader: some View {
        let h1Rashi = RashiInfo.all[baseRashi]!
        return HStack {
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.circle.fill")
                        .foregroundColor(.green)
                    Text("Exalted")
                }
                HStack(spacing: 4) {
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundColor(.red)
                    Text("Debilitated")
                }
            }
            .font(.caption)
            .foregroundColor(.secondary)
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 1) {
                Text("\(h1Rashi.symbol) North Indian •")
                    .font(.caption.bold())
                Text("\(selectedBasis.rawValue) (H1 = \(h1Rashi.name))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private var aspectSelectorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Select Planetary Aspects to Highlight")
                .font(.caption)
                .foregroundColor(.secondary)
            
            HStack(spacing: 4) {
                ForEach(AspectFilter.allCases) { filter in
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            selectedAspect = filter
                        }
                    } label: {
                        Text(filter.rawValue)
                            .font(.system(size: 12, weight: selectedAspect == filter ? .semibold : .regular))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(selectedAspect == filter ? Color(white: 0.42) : Color.clear)
                            .foregroundColor(.white)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(3)
            .background(Color(white: 0.15))
            .clipShape(Capsule())
        }
    }
    
    private var planetShiftList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Planet Shift Comparison (Natal → Today)")
                    .font(.subheadline.bold())
                Spacer()
                Text(selectedBasis == .lagna ? "From Lagna (H1)" : "From Moon (H1)")
                    .font(.caption2)
                    .foregroundColor(Color(red: 0.83, green: 0.64, blue: 0.22))
            }
            
            ForEach(natalPlanets) { natal in
                if let transit = transitPlanets.first(where: { $0.id == natal.id }) {
                    let natalHouse = houseForRashi(natal.rashi)
                    let transitHouse = houseForRashi(transit.rashi)
                    let natalSign = RashiInfo.all[natal.rashi]!
                    let transitSign = RashiInfo.all[transit.rashi]!
                    
                    Divider().background(Color(white: 0.2))
                    
                    HStack {
                        Text("\(natal.symbol) \(natal.name)")
                            .font(.caption.bold())
                        
                        Spacer()
                        
                        HStack(spacing: 4) {
                            Text("H\(natalHouse) \(natalSign.shortName)")
                                .foregroundColor(.secondary)
                            Text("→")
                                .foregroundColor(.green)
                            Text("H\(transitHouse) \(transitSign.name) \(transit.degreeText)")
                                .fontWeight(.semibold)
                                .foregroundColor(transit.isRetrograde ? .red : .green)
                        }
                        .font(.caption)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(white: 0.09))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color(white: 0.18), lineWidth: 1)
        )
        .cornerRadius(14)
    }
}

// MARK: - North Indian Diamond Canvas & House Overlay

struct NorthIndianDiamondView: View {
    let baseRashi: Int
    let natalPlanets: [PlanetPlacement]
    let transitPlanets: [PlanetPlacement]
    let overlayMode: OverlayMode
    let selectedAspect: AspectFilter
    
    private let goldLine = Color(red: 0.83, green: 0.64, blue: 0.22)
    
    // Normalized center points (0.0 ... 1.0) for Houses 1 through 12
    private let houseCenters: [Int: CGPoint] = [
        1:  CGPoint(x: 0.50, y: 0.26), // Top Center Diamond
        2:  CGPoint(x: 0.25, y: 0.12), // Top Left Triangle
        3:  CGPoint(x: 0.12, y: 0.25), // Upper Left Triangle
        4:  CGPoint(x: 0.26, y: 0.50), // Mid Left Diamond
        5:  CGPoint(x: 0.12, y: 0.75), // Lower Left Triangle
        6:  CGPoint(x: 0.25, y: 0.88), // Bottom Left Triangle
        7:  CGPoint(x: 0.50, y: 0.74), // Bottom Center Diamond
        8:  CGPoint(x: 0.75, y: 0.88), // Bottom Right Triangle
        9:  CGPoint(x: 0.88, y: 0.75), // Lower Right Triangle
        10: CGPoint(x: 0.74, y: 0.50), // Mid Right Diamond
        11: CGPoint(x: 0.88, y: 0.25), // Upper Right Triangle
        12: CGPoint(x: 0.75, y: 0.12)  // Top Right Triangle
    ]
    
    private func rashiForHouse(_ house: Int) -> Int {
        return ((baseRashi + house - 2) % 12) + 1
    }
    
    private func houseForRashi(_ rashi: Int) -> Int {
        return ((rashi - baseRashi + 12) % 12) + 1
    }
    
    // Vedic Drishti (Planetary Aspects)
    private func aspectedHouses(fromHouse house: Int, planetId: String) -> [Int] {
        var offsets: [Int] = [6] // 7th house aspect (index offset +6)
        if planetId == "Ju" { offsets.append(contentsOf: [4, 8]) } // 5th & 9th
        if planetId == "Sa" { offsets.append(contentsOf: [2, 9]) } // 3rd & 10th
        if planetId == "Ma" { offsets.append(contentsOf: [3, 7]) } // 4th & 8th
        return offsets.map { ((house - 1 + $0) % 12) + 1 }
    }
    
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            
            ZStack {
                // 1. North Indian Diamond Geometry
                Path { path in
                    // Outer Border
                    path.addRect(CGRect(x: 1, y: 1, width: w - 2, height: h - 2))
                    
                    // Main Diagonals
                    path.move(to: CGPoint(x: 0, y: 0))
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.move(to: CGPoint(x: w, y: 0))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    
                    // Inner Diamond
                    path.move(to: CGPoint(x: w * 0.5, y: 0))
                    path.addLine(to: CGPoint(x: w, y: h * 0.5))
                    path.addLine(to: CGPoint(x: w * 0.5, y: h))
                    path.addLine(to: CGPoint(x: 0, y: h * 0.5))
                    path.closeSubpath()
                }
                .stroke(goldLine, lineWidth: 1.3)
                
                // 2. Highlighted Aspect Dashed Lines
                if selectedAspect != .off {
                    let planetsToDraw = natalPlanets.filter { planet in
                        if selectedAspect == .all {
                            return ["Ju", "Sa", "Ma"].contains(planet.id)
                        }
                        return planet.id == selectedAspect.planetCode
                    }
                    
                    ForEach(planetsToDraw) { planet in
                        let startHouse = houseForRashi(planet.rashi)
                        if let startPt = houseCenters[startHouse] {
                            let targets = aspectedHouses(fromHouse: startHouse, planetId: planet.id)
                            ForEach(targets, id: \.self) { targetHouse in
                                if let endPt = houseCenters[targetHouse] {
                                    Path { path in
                                        path.move(to: CGPoint(x: startPt.x * w, y: startPt.y * h))
                                        path.addLine(to: CGPoint(x: endPt.x * w, y: endPt.y * h))
                                    }
                                    .stroke(
                                        Color(red: 0.85, green: 0.45, blue: 0.35).opacity(0.75),
                                        style: StrokeStyle(lineWidth: 1.2, dash: [4, 4])
                                    )
                                }
                            }
                        }
                    }
                }
                
                // 3. House Numbers, Rashi Badges & Planets
                ForEach(1...12, id: \.self) { house in
                    let rashiNum = rashiForHouse(house)
                    let rashi = RashiInfo.all[rashiNum]!
                    let center = houseCenters[house]!
                    
                    let houseNatal = natalPlanets.filter { $0.rashi == rashiNum }
                    let houseTransit = overlayMode == .overlay
                        ? transitPlanets.filter { $0.rashi == rashiNum }
                        : []
                    
                    VStack(spacing: 1.5) {
                        // Rashi Number + Sign Icon
                        HStack(spacing: 3) {
                            Text("\(rashiNum)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                            Text(rashi.symbol)
                                .font(.system(size: 10))
                        }
                        .padding(.horizontal, house == 1 ? 6 : 0)
                        .padding(.vertical, house == 1 ? 2 : 0)
                        .background(house == 1 ? goldLine.opacity(0.25) : Color.clear)
                        .cornerRadius(4)
                        
                        // Natal Planets
                        ForEach(houseNatal) { planet in
                            Text("\(planet.symbol) \(planet.id) \(planet.degreeText)")
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundColor(natalColor(for: planet))
                        }
                        
                        // Live Transit Planets (when Natal + Today's is active)
                        ForEach(houseTransit) { tPlanet in
                            Text("→\(tPlanet.id) \(tPlanet.degreeText)")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundColor(tPlanet.isRetrograde ? .red : .green)
                        }
                    }
                    .position(x: center.x * w, y: center.y * h)
                }
            }
        }
    }
    
    private func natalColor(for planet: PlanetPlacement) -> Color {
        if planet.dignity == .exalted { return .green }
        if planet.dignity == .debilitated { return .red }
        return overlayMode == .overlay ? Color.gray : Color(white: 0.92)
    }
}

#Preview {
    KundliChartView()
}
