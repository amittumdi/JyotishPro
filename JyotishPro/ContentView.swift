import SwiftUI
import MapKit
import EventKit

// MARK: - PDF Theme & Astrological Symbols

enum PDFVisualTheme: String, CaseIterable, Identifiable {
    case editorialCream = "Editorial Cream"
    case midnightGold = "Midnight Gold"
    var id: String { rawValue }
}

enum AstroSymbolHelper {
    static func zodiacGlyph(for rashi: Rashi) -> String {
        switch rashi {
        case .aries: return "♈"
        case .taurus: return "♉"
        case .gemini: return "♊"
        case .cancer: return "♋"
        case .leo: return "♌"
        case .virgo: return "♍"
        case .libra: return "♎"
        case .scorpio: return "♏"
        case .sagittarius: return "♐"
        case .capricorn: return "♑"
        case .aquarius: return "♒"
        case .pisces: return "♓"
        }
    }
    
    static func grahaGlyph(for graha: Graha) -> String {
        switch graha {
        case .sun: return "☉"
        case .moon: return "☽"
        case .mars: return "♂"
        case .mercury: return "☿"
        case .jupiter: return "♃"
        case .venus: return "♀"
        case .saturn: return "♄"
        case .rahu: return "☊"
        case .ketu: return "☋"
        }
    }
    
    static func areaIcon(for area: String) -> String {
        let lower = area.lowercased()
        if lower.contains("career") { return "briefcase.fill" }
        if lower.contains("wealth") { return "chart.line.uptrend.xyaxis" }
        if lower.contains("partner") || lower.contains("harmony") { return "heart.circle.fill" }
        if lower.contains("travel") || lower.contains("reloc") { return "globe.americas.fill" }
        return "sparkles"
    }
    
    /// Classical whole-sign aspect house offsets (1-based) from a Graha
    static func aspectHouses(for graha: Graha, fromHouse: Int) -> [Int] {
        var offsets = [7]
        switch graha {
        case .mars:
            offsets.append(contentsOf: [4, 8])
        case .jupiter:
            offsets.append(contentsOf: [5, 9])
        case .saturn:
            offsets.append(contentsOf: [3, 10])
        default:
            break
        }
        return offsets.map { ((fromHouse + $0 - 2) % 12) + 1 }
    }
}

struct IllustratedEmblemBadge: View {
    let glyph: String
    let tint: Color
    var size: CGFloat = 38
    
    var body: some View {
        ZStack {
            Circle()
                .fill(tint.opacity(0.15))
                .frame(width: size, height: size)
            Circle()
                .stroke(tint.opacity(0.45), lineWidth: 1.2)
                .frame(width: size, height: size)
            Text(glyph)
                .font(.system(size: size * 0.48, weight: .bold))
                .foregroundColor(tint)
        }
    }
}

// MARK: - Native Calendar & Reminders Helper (EventKit + .ics Fallback)

enum DevicePlannerBridge {
    private static let eventStore = EKEventStore()
    
    static func addCalendarEvent(
        title: String,
        startDate: Date,
        endDate: Date,
        notes: String,
        completion: @escaping (String) -> Void
    ) {
        let hasPlistKey = Bundle.main.object(forInfoDictionaryKey: "NSCalendarsWriteOnlyAccessUsageDescription") != nil
            || Bundle.main.object(forInfoDictionaryKey: "NSCalendarsUsageDescription") != nil
        
        guard hasPlistKey else {
            presentICSFallback(title: title, startDate: startDate, endDate: endDate, notes: notes, completion: completion)
            return
        }
        
        let status = EKEventStore.authorizationStatus(for: .event)
        let saveEvent: () -> Void = {
            DispatchQueue.main.async {
                let event = EKEvent(eventStore: eventStore)
                event.title = title
                event.startDate = startDate
                event.endDate = max(endDate, startDate.addingTimeInterval(1800))
                event.notes = notes
                event.calendar = eventStore.defaultCalendarForNewEvents
                do {
                    try eventStore.save(event, span: .thisEvent)
                    completion("Added to Apple Calendar.")
                } catch {
                    presentICSFallback(title: title, startDate: startDate, endDate: endDate, notes: notes, completion: completion)
                }
            }
        }
        
        if #available(iOS 17.0, *) {
            switch status {
            case .writeOnly, .fullAccess:
                saveEvent()
            case .notDetermined:
                eventStore.requestWriteOnlyAccessToEvents { granted, _ in
                    if granted {
                        saveEvent()
                    } else {
                        DispatchQueue.main.async {
                            presentICSFallback(title: title, startDate: startDate, endDate: endDate, notes: notes, completion: completion)
                        }
                    }
                }
            default:
                DispatchQueue.main.async {
                    presentICSFallback(title: title, startDate: startDate, endDate: endDate, notes: notes, completion: completion)
                }
            }
        } else {
            switch status {
            case .authorized:
                saveEvent()
            case .notDetermined:
                eventStore.requestAccess(to: .event) { granted, _ in
                    if granted {
                        saveEvent()
                    } else {
                        DispatchQueue.main.async {
                            presentICSFallback(title: title, startDate: startDate, endDate: endDate, notes: notes, completion: completion)
                        }
                    }
                }
            default:
                DispatchQueue.main.async {
                    presentICSFallback(title: title, startDate: startDate, endDate: endDate, notes: notes, completion: completion)
                }
            }
        }
    }
    
    static func addReminder(
        title: String,
        dueDate: Date,
        notes: String,
        completion: @escaping (String) -> Void
    ) {
        let hasPlistKey = Bundle.main.object(forInfoDictionaryKey: "NSRemindersFullAccessUsageDescription") != nil
            || Bundle.main.object(forInfoDictionaryKey: "NSRemindersUsageDescription") != nil
        
        guard hasPlistKey else {
            presentReminderShareFallback(title: title, dueDate: dueDate, notes: notes, completion: completion)
            return
        }
        
        let status = EKEventStore.authorizationStatus(for: .reminder)
        let saveReminder: () -> Void = {
            DispatchQueue.main.async {
                let reminder = EKReminder(eventStore: eventStore)
                reminder.title = title
                reminder.notes = notes
                reminder.calendar = eventStore.defaultCalendarForNewReminders()
                reminder.dueDateComponents = Calendar(identifier: .gregorian)
                    .dateComponents([.year, .month, .day, .hour, .minute], from: dueDate)
                do {
                    try eventStore.save(reminder, commit: true)
                    completion("Added to Apple Reminders.")
                } catch {
                    presentReminderShareFallback(title: title, dueDate: dueDate, notes: notes, completion: completion)
                }
            }
        }
        
        if #available(iOS 17.0, *) {
            switch status {
            case .fullAccess:
                saveReminder()
            case .notDetermined:
                eventStore.requestFullAccessToReminders { granted, _ in
                    if granted {
                        saveReminder()
                    } else {
                        DispatchQueue.main.async {
                            presentReminderShareFallback(title: title, dueDate: dueDate, notes: notes, completion: completion)
                        }
                    }
                }
            default:
                DispatchQueue.main.async {
                    presentReminderShareFallback(title: title, dueDate: dueDate, notes: notes, completion: completion)
                }
            }
        } else {
            switch status {
            case .authorized:
                saveReminder()
            case .notDetermined:
                eventStore.requestAccess(to: .reminder) { granted, _ in
                    if granted {
                        saveReminder()
                    } else {
                        DispatchQueue.main.async {
                            presentReminderShareFallback(title: title, dueDate: dueDate, notes: notes, completion: completion)
                        }
                    }
                }
            default:
                DispatchQueue.main.async {
                    presentReminderShareFallback(title: title, dueDate: dueDate, notes: notes, completion: completion)
                }
            }
        }
    }
    
    // MARK: - Zero-Permission Native Fallbacks (.ics & Share Sheet)
    
    private static func presentICSFallback(
        title: String,
        startDate: Date,
        endDate: Date,
        notes: String,
        completion: @escaping (String) -> Void
    ) {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.timeZone = TimeZone(secondsFromGMT: 0)
        fmt.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        
        let safeEnd = max(endDate, startDate.addingTimeInterval(1800))
        let escapedTitle = title.replacingOccurrences(of: "\n", with: " ")
        let escapedNotes = notes.replacingOccurrences(of: "\n", with: "\\n")
        
        let ics = """
        BEGIN:VCALENDAR
        VERSION:2.0
        PRODID:-//JyotishPro//Muhurtha Planner//EN
        BEGIN:VEVENT
        UID:\(UUID().uuidString)@jyotishpro
        DTSTAMP:\(fmt.string(from: Date()))
        DTSTART:\(fmt.string(from: startDate))
        DTEND:\(fmt.string(from: safeEnd))
        SUMMARY:\(escapedTitle)
        DESCRIPTION:\(escapedNotes)
        END:VEVENT
        END:VCALENDAR
        """
        
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("JyotishPro_Window.ics")
        do {
            try ics.write(to: url, atomically: true, encoding: .utf8)
            presentShareController(items: [url])
            completion("Select 'Calendar' to save window.")
        } catch {
            completion("Could not prepare calendar file.")
        }
    }
    
    private static func presentReminderShareFallback(
        title: String,
        dueDate: Date,
        notes: String,
        completion: @escaping (String) -> Void
    ) {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .short
        let payload = "\(title)\nWhen: \(df.string(from: dueDate))\n\(notes)"
        presentShareController(items: [payload])
        completion("Share to Reminders or Notes.")
    }
    
    private static func presentShareController(items: [Any]) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            return
        }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let popover = vc.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        top.present(vc, animated: true)
    }
}

// MARK: - Main Tabbed App Container

struct ContentView: View {
    @StateObject private var store = ProfileStore()
    @State private var showingNewProfileSheet = false
    @State private var editingProfile: BirthProfile?
    @State private var exportPDFItem: PDFExportItem?
    @State private var plannerToastMessage: String?
    @State private var showingGuide = false
    @State private var showingExtra = false
    @AppStorage("expertMode") private var expertMode = false
    @AppStorage("trueNode") private var trueNode = false
    
    // Methodology Switchboard Toggles
    @State private var enableParashari = true
    @State private var enableLaalKitaab = true
    @State private var enableBNN = true
    @State private var enableVedicNum = true
    @State private var enableWesternNum = true
    
    // Priority & Visual Preferences
    @State private var priorityArea = "Career & Leadership"
    @State private var pdfTheme: PDFVisualTheme = .editorialCream
    
    private var activeProfile: BirthProfile {
        store.activeProfile
    }
    
    private var activeChart: ComputedChart {
        VedicAstrologyEngine.calculateChart(for: activeProfile)
    }
    
    private var selectedProfileIDBinding: Binding<UUID> {
        Binding(
            get: { store.selectedProfileID ?? activeProfile.id },
            set: { store.selectedProfileID = $0 }
        )
    }
    
    private func presentPDF(for chart: ComputedChart) {
        if let url = KundaliPDFExporter.generatePDF(for: chart, theme: pdfTheme) {
            exportPDFItem = PDFExportItem(url: url)
        }
    }
    
    private func showToast(_ msg: String) {
        withAnimation {
            plannerToastMessage = msg
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
            withAnimation {
                if plannerToastMessage == msg {
                    plannerToastMessage = nil
                }
            }
        }
    }
    
    var body: some View {
        let chart = activeChart
        return ZStack(alignment: .bottom) {
            TabView {
                VStack(spacing: 0) {
            HStack {
                Menu {
                    Toggle("Expert mode", isOn: $expertMode)
                    Toggle("True node (Rahu/Ketu)", isOn: $trueNode)
                    Button("Planet guide") { showingGuide = true }
                } label: {
                    Image(systemName: "slider.horizontal.3").padding(12).background(.ultraThinMaterial, in: Circle())
                }
                Spacer()
                Button { showingExtra = true } label: {
                    Label(expertMode ? "Worksheet" : "Sky map", systemImage: expertMode ? "tablecells" : "globe")
                        .font(.subheadline.bold())
                        .padding(12)
                        .background(LinearGradient.cosmic, in: Capsule())
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
                ChartHomeView(chart: chart)
                }
                .background(Color(red: 0.055, green: 0.063, blue: 0.19).ignoresSafeArea())
                .environment(\.colorScheme, .dark)
                .tabItem {
                    Label("Chart", systemImage: "star.circle.fill")
                }
                
                ForecastHomeView(chart: chart)
                .tabItem {
                    Label("Forecast", systemImage: "sun.max.fill")
                }
                
                TimelineTabView(chart: chart)
                    .tabItem {
                        Label("Timeline", systemImage: "calendar")
                    }
                
                ProfilesHomeView(
                    profiles: $store.profiles,
                    selectedID: selectedProfileIDBinding,
                    onAdd: { showingNewProfileSheet = true },
                    onEdit: { editingProfile = $0 },
                    onExport: { presentPDF(for: VedicAstrologyEngine.calculateChart(for: $0)) }
                )
                .tabItem {
                    Label("Profiles", systemImage: "person.2.fill")
                }
            }
            .tint(.cosmicViolet)
            .fontDesign(.rounded)
            
            
            if let toast = plannerToastMessage {
                Text(toast)
                    .font(.caption.bold())
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.amberGold.opacity(0.5), lineWidth: 1))
                    .shadow(radius: 6)
                    .padding(.bottom, 58)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showingExtra) {
            if expertMode { WorksheetView(chart: activeChart) } else { CosmicMapView(chart: activeChart) }
        }
        .sheet(isPresented: $showingGuide) { LearnGuideView(chart: activeChart) }
        .sheet(isPresented: $showingNewProfileSheet) {
            BirthChartEditorSheet(existingProfile: nil) { savedProfile in
                store.add(savedProfile)
            }
        }
        .sheet(item: $editingProfile) { profileToEdit in
            BirthChartEditorSheet(existingProfile: profileToEdit) { updatedProfile in
                store.update(updatedProfile)
            }
        }
        .sheet(item: $exportPDFItem) { item in
            ActivityShareSheet(activityItems: [item.url])
        }
    }
}

struct PDFExportItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Adaptive Light / Dark Palette

extension Color {
    static let screenBg = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.04, green: 0.05, blue: 0.13, alpha: 1) : UIColor(red: 0.93, green: 0.94, blue: 0.99, alpha: 1) })
    static let cardSurface = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.10, green: 0.11, blue: 0.24, alpha: 1) : UIColor(red: 0.97, green: 0.97, blue: 1.0, alpha: 1) })
    static let elevatedSurface = Color(uiColor: .tertiarySystemGroupedBackground)
    static let amberGold = Color(red: 0.00, green: 0.58, blue: 0.62) // peacock teal
    static let saffronAccent = Color(red: 0.90, green: 0.36, blue: 0.12)
    static let exaltedGreen = Color(red: 0.13, green: 0.62, blue: 0.36)
    static let debilitatedCrimson = Color(red: 0.82, green: 0.20, blue: 0.24)
}

struct ModernCardModifier: ViewModifier {
    var accented: Bool = false
    
    func body(content: Content) -> some View {
        content
            .background(Color.cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(
                        accented ? Color.cosmicViolet.opacity(0.6) : Color.primary.opacity(0.08),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.cosmicViolet.opacity(0.12), radius: 8, x: 0, y: 3)
    }
}

extension View {
    func modernCard(accented: Bool = false) -> some View {
        modifier(ModernCardModifier(accented: accented))
    }
}

// MARK: - Shared Precision UI Components

struct LifeAreaConfidenceSection: View {
    let scores: [LifeAreaScore]
    
    private func scoreColor(_ pct: Int) -> Color {
        if pct >= 72 { return .exaltedGreen }
        if pct >= 52 { return .amberGold }
        return .debilitatedCrimson
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Life-Area Momentum & Confidence", systemImage: "gauge.with.dots.needle.67percent")
                    .font(.headline)
                    .foregroundColor(.amberGold)
                Spacer()
                Text("SAV • Dasha • Varga")
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.secondary)
            }
            
            ForEach(scores) { item in
                let tint = scoreColor(item.confidencePercent)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center, spacing: 8) {
                        Image(systemName: AstroSymbolHelper.areaIcon(for: item.area))
                            .font(.subheadline)
                            .foregroundColor(tint)
                        Text(item.area)
                            .font(.subheadline.bold())
                        Spacer()
                        Text(item.posture)
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(tint.opacity(0.15))
                            .foregroundColor(tint)
                            .clipShape(Capsule())
                        Text("\(item.confidencePercent)%")
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundColor(tint)
                    }
                    
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.08))
                                .frame(height: 6)
                            Capsule()
                                .fill(tint)
                                .frame(
                                    width: max(8, geo.size.width * CGFloat(item.confidencePercent) / 100.0),
                                    height: 6
                                )
                        }
                    }
                    .frame(height: 6)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(item.drivers, id: \.self) { driver in
                                Text(driver)
                                    .font(.caption2.monospacedDigit())
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Color.cardSurface)
                                    .foregroundColor(.secondary)
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                        }
                    }
                }
                .padding(11)
                .background(Color.elevatedSurface)
                .cornerRadius(12)
            }
        }
        .padding()
        .modernCard()
    }
}

struct PrecisionSynthesisBanner: View {
    let title: String
    let synthesis: String
    let subtitle: String?
    
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            IllustratedEmblemBadge(glyph: "✦", tint: .amberGold, size: 34)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundColor(.amberGold)
                Text(synthesis)
                    .font(.caption)
                if let subtitle, !subtitle.isEmpty {
                    Divider()
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.elevatedSurface)
        .cornerRadius(12)
    }
}

struct ActionDecisionBriefCard: View {
    let brief: ActionDecisionBrief
    @Binding var priorityArea: String
    
    private let areas = ["Career & Leadership", "Wealth & Capital", "Partnership & Harmony", "Travel & Relocation"]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                IllustratedEmblemBadge(glyph: "⚡", tint: .saffronAccent, size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Action & Decision Brief")
                        .font(.headline)
                        .foregroundColor(.amberGold)
                    Text(brief.headline)
                        .font(.caption.bold())
                }
                Spacer()
            }
            
            Picker("Focus Area", selection: $priorityArea) {
                ForEach(areas, id: \.self) { area in
                    Text(area.components(separatedBy: " ").first ?? area).tag(area)
                }
            }
            .pickerStyle(.segmented)
            
            VStack(alignment: .leading, spacing: 5) {
                Text("Do More Of")
                    .font(.caption.bold())
                    .foregroundColor(.exaltedGreen)
                ForEach(brief.doMoreOf, id: \.self) { line in
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption2)
                            .foregroundColor(.exaltedGreen)
                            .padding(.top, 2)
                        Text(line).font(.caption)
                    }
                }
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 5) {
                Text("Pace Yourself On")
                    .font(.caption.bold())
                    .foregroundColor(.saffronAccent)
                ForEach(brief.paceYourselfOn, id: \.self) { line in
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "hourglass.circle.fill")
                            .font(.caption2)
                            .foregroundColor(.saffronAccent)
                            .padding(.top, 2)
                        Text(line).font(.caption).foregroundColor(.secondary)
                    }
                }
            }
            
            Text(brief.dashaTransitNote)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .modernCard(accented: true)
    }
}

// MARK: - Selectable Planetary Aspects & Benefits

struct AspectBenefitInfo {
    let graha: Graha
    let aspectNumbersText: String
    let headlineBenefit: String
    let practicalEffect: String
    let watchOut: String
}

struct SystemConfluenceSummary {
    let scorePercent: Int
    let verdict: String
    let dashaSignal: String
    let transitSignal: String
    let savSignal: String
    let modifierNote: String
}

enum ChartPrecisionAnalyzer {
    private static func extractedDegreeInSign(from formatted: String) -> Double? {
        let pattern = #"([0-9]+(?:\.[0-9]+)?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: formatted, range: NSRange(formatted.startIndex..., in: formatted)),
              let range = Range(match.range(at: 1), in: formatted) else {
            return nil
        }
        return Double(formatted[range])
    }

    static func confluence(for chart: ComputedChart, on date: Date = Date(), priorityArea: String = "Career & Leadership") -> SystemConfluenceSummary {
        let av = VedicAstrologyEngine.ashtakavargaPrecisionReport(for: chart)
        let transits = VedicAstrologyEngine.todayTransits(for: chart, on: date)
        let dashaText = VedicAstrologyEngine.activeDashaSummary(for: chart)
        let avgSAV = Double(av.sarvashtakavargaBindus.reduce(0, +)) / 12.0
        
        let combustCount = chart.planets.filter { $0.isCombust }.count
        let retroTransitCount = transits.filter { $0.isRetrograde }.count
        let vargottamaCount = av.grahaProfiles.filter { $0.isVargottama }.count
        
        var score = 58
        if avgSAV >= 28.5 { score += 10 } else if avgSAV < 26.5 { score -= 8 }
        if vargottamaCount >= 2 { score += 8 }
        if combustCount >= 2 { score -= 6 }
        if retroTransitCount >= 3 { score -= 4 }
        
        let lowerArea = priorityArea.lowercased()
        let focusedHouses: [Int]
        if lowerArea.contains("career") { focusedHouses = [10, 6, 1] }
        else if lowerArea.contains("wealth") { focusedHouses = [2, 11, 5] }
        else if lowerArea.contains("partner") { focusedHouses = [7, 4, 5] }
        else { focusedHouses = [12, 9, 3] }
        
        let focusedSAVs = focusedHouses.map { h in
            let rNum = ((chart.lagna.rawValue + h - 2) % 12) + 1
            return av.sarvashtakavargaBindus[max(0, min(11, rNum - 1))]
        }
        let maxFocusedSAV = focusedSAVs.max() ?? 28
        if maxFocusedSAV >= 30 { score += 6 }
        
        score = max(25, min(95, score))
        
        let verdict: String
        if score >= 74 { verdict = "High Multi-System Alignment" }
        else if score >= 55 { verdict = "Moderate / Selective Alignment" }
        else { verdict = "Mixed Signals — Pace & Verify" }
        
        let transitLead = transits.first(where: { $0.graha == .jupiter }) ?? transits.first
        let transitSignal: String
        if let t = transitLead {
            let retroSuffix = t.isRetrograde ? " [R]" : ""
            transitSignal = "Gochar: \(t.graha.rawValue) in H\(t.house) (\(t.rashi.name.prefix(3)) \(t.compactDegree))\(retroSuffix)"
        } else {
            transitSignal = "Gochar: Active daily transit cycle"
        }
        
        let avgSAVFormatted = String(format: "%.1f", avgSAV)
        let houseList = focusedHouses.map { "H\($0)" }.joined(separator: "/")
        let savSignal = "SAV Avg \(avgSAVFormatted) • \(houseList) peak \(maxFocusedSAV)"
        
        var notes: [String] = []
        if combustCount > 0 { notes.append("\(combustCount) natal Graha(s) combust (check solar proximity)") }
        if retroTransitCount > 0 { notes.append("\(retroTransitCount) transit Graha(s) retrograde (review/restructuring tone)") }
        if vargottamaCount > 0 { notes.append("\(vargottamaCount) Vargottama Graha(s) anchor D1→D9 durability") }
        let modifierNote = notes.isEmpty ? "Clean dignity baseline; verify birth-time cusp sensitivity." : notes.joined(separator: " • ")
        
        return SystemConfluenceSummary(
            scorePercent: score,
            verdict: verdict,
            dashaSignal: "Dasha: \(dashaText)",
            transitSignal: transitSignal,
            savSignal: savSignal,
            modifierNote: modifierNote
        )
    }
    
    static func cuspSensitivityNote(for chart: ComputedChart) -> String {
        let lagnaDeg = extractedDegreeInSign(from: chart.lagnaFormattedDegree) ?? 15.0
        let distToLagnaBoundary = min(lagnaDeg, 30.0 - lagnaDeg)
        let moonDeg = chart.planets.first(where: { $0.graha == .moon })?.degreeInSign ?? 15.0
        let distToMoonSignEdge = min(moonDeg, 30.0 - moonDeg)
        
        if distToLagnaBoundary < 1.5 || distToMoonSignEdge < 1.0 {
            return String(format: "Cusp Alert: Lagna is %.2f° in sign (%.2f° from boundary), Moon is %.2f° in sign — small birth-time shifts can change Lagna/house or Dasha balance.", lagnaDeg, distToLagnaBoundary, moonDeg)
        }
        return String(format: "Cusp Check: Lagna at %.2f° in sign (%.2f° buffer) and Moon at %.2f° in sign — moderately stable against minor time rounding.", lagnaDeg, distToLagnaBoundary, moonDeg)
    }
}

struct SystemConfluenceCard: View {
    let summary: SystemConfluenceSummary
    let cuspNote: String
    
    private var tint: Color {
        if summary.scorePercent >= 74 { return .exaltedGreen }
        if summary.scorePercent >= 55 { return .amberGold }
        return .saffronAccent
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                IllustratedEmblemBadge(glyph: "◎", tint: tint, size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Multi-System Confluence")
                        .font(.headline)
                        .foregroundColor(.amberGold)
                    Text(summary.verdict)
                        .font(.caption.bold())
                        .foregroundColor(tint)
                }
                Spacer()
                Text("\(summary.scorePercent)%")
                    .font(.title3.bold().monospacedDigit())
                    .foregroundColor(tint)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("• \(summary.dashaSignal)").font(.caption)
                Text("• \(summary.transitSignal)").font(.caption.monospacedDigit())
                Text("• \(summary.savSignal)").font(.caption.monospacedDigit())
            }
            
            Divider()
            
            Text(summary.modifierNote)
                .font(.caption2)
                .foregroundColor(.secondary)
            
            Text(cuspNote)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .modernCard(accented: true)
    }
}
enum AspectSelectionMode: String, CaseIterable, Identifiable {
    case off = "Off"
    case jupiter = "♃ Jupiter"
    case saturn = "♄ Saturn"
    case mars = "♂ Mars"
    case all = "All"
    
    var id: String { rawValue }
    
    var filteredGrahas: Set<Graha> {
        switch self {
        case .off: return []
        case .jupiter: return [.jupiter]
        case .saturn: return [.saturn]
        case .mars: return [.mars]
        case .all: return [.sun, .moon, .mars, .mercury, .jupiter, .venus, .saturn, .rahu, .ketu]
        }
    }
    
    static func benefit(for graha: Graha) -> AspectBenefitInfo {
        switch graha {
        case .jupiter:
            return AspectBenefitInfo(
                graha: .jupiter,
                aspectNumbersText: "5th, 7th & 9th Houses",
                headlineBenefit: "Growth, Wisdom & Supportive Guidance",
                practicalEffect: "Brings constructive perspective, learning, mentorship, and opportunity to the aspected houses—especially strong in the 5th (creativity/insight) and 9th (long-range vision/luck).",
                watchOut: "Avoid over-optimism or taking on too many parallel commitments without follow-through."
            )
        case .saturn:
            return AspectBenefitInfo(
                graha: .saturn,
                aspectNumbersText: "3rd, 7th & 10th Houses",
                headlineBenefit: "Structure, Endurance & Long-Term Mastery",
                practicalEffect: "Rewards patience, consistency, and accountability in the aspected houses—especially the 3rd (steady effort/execution) and 10th (career authority/reputation).",
                watchOut: "Results often arrive gradually rather than overnight; heavy or slow pacing is normal."
            )
        case .mars:
            return AspectBenefitInfo(
                graha: .mars,
                aspectNumbersText: "4th, 7th & 8th Houses",
                headlineBenefit: "Drive, Courage & Decisive Action",
                practicalEffect: "Injects energy, initiative, and problem-solving push into the aspected houses—especially the 4th (home/foundation drive) and 8th (deep problem-solving/transformation).",
                watchOut: "Channel urgency constructively rather than rushing into friction or impulsive moves."
            )
        default:
            return AspectBenefitInfo(
                graha: graha,
                aspectNumbersText: "7th House (Direct Opposition)",
                headlineBenefit: "Mirroring, Balance & Partnership Focus",
                practicalEffect: "Highlights direct interaction, balance, and external reflection between the planet's house and the 7th house from it.",
                watchOut: "Keep expectations clear and balanced between self-focus and others' input."
            )
        }
    }
}

struct AspectBenefitsCard: View {
    let selection: AspectSelectionMode
    let planets: [PlanetPosition]
    let baseRashi: Rashi
    
    private var activeGrahas: [Graha] {
        switch selection {
        case .off: return []
        case .jupiter: return [.jupiter]
        case .saturn: return [.saturn]
        case .mars: return [.mars]
        case .all: return [.jupiter, .saturn, .mars]
        }
    }
    
    var body: some View {
        if selection == .off {
            EmptyView()
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    IllustratedEmblemBadge(glyph: "◈", tint: .amberGold, size: 30)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Selected Aspect Benefits (\(selection.rawValue))")
                            .font(.headline)
                            .foregroundColor(.amberGold)
                        Text("Tap any house on the chart to inspect its occupants & aspects")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                
                ForEach(activeGrahas, id: \.self) { g in
                    let info = AspectSelectionMode.benefit(for: g)
                    let matchingPlanets = planets.filter { $0.graha == g }
                    let targetHousesText: String = {
                        if matchingPlanets.isEmpty {
                            return "Not placed in active chart view"
                        }
                        let descriptions = matchingPlanets.map { p in
                            let targets = AstroSymbolHelper.aspectHouses(for: g, fromHouse: p.house)
                                .map { "H\($0)" }
                                .joined(separator: ", ")
                            return "\(AstroSymbolHelper.grahaGlyph(for: g)) in H\(p.house) → aspects \(targets)"
                        }
                        return descriptions.joined(separator: " • ")
                    }()
                    
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text("\(AstroSymbolHelper.grahaGlyph(for: g)) \(g.rawValue) (\(info.aspectNumbersText))")
                                .font(.subheadline.bold())
                            Spacer()
                            Text(info.headlineBenefit)
                                .font(.caption2.bold())
                                .foregroundColor(.exaltedGreen)
                                .lineLimit(1)
                        }
                        
                        Text(targetHousesText)
                            .font(.caption.monospacedDigit())
                            .foregroundColor(.saffronAccent)
                        
                        Text(info.practicalEffect)
                            .font(.caption)
                        
                        Text("Watch out: \(info.watchOut)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(10)
                    .background(Color.elevatedSurface)
                    .cornerRadius(12)
                }
            }
            .padding()
            .modernCard()
        }
    }
}

enum ChartOverlayMode: String, CaseIterable, Identifiable {
    case overlay = "Transit Overlay"
    case natalOnly = "Natal Only"
    var id: String { rawValue }
}

private struct TransitTimeDialWidget: View {
    @Binding var offsetDays: Double

    private let minDays: Double = -1095.0 // 3 years past
    private let maxDays: Double = 1095.0  // 3 years future
    private let stepDays: Double = 15.0   // 15-day tick resolution across ±3 years

    private var targetDate: Date {
        Date().addingTimeInterval(offsetDays * 86400.0)
    }

    private var dateFormatted: String {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none
        return df.string(from: targetDate)
    }

    private var offsetBadgeText: String {
        let days = Int(offsetDays.rounded())
        if days == 0 { return "Today (0d)" }
        let yearsApprox = Double(days) / 365.25
        if abs(yearsApprox - yearsApprox.rounded()) < 0.04 && abs(yearsApprox) >= 0.95 {
            let y = Int(yearsApprox.rounded())
            return y > 0 ? "+\(y)Y (\(days)d)" : "\(y)Y (\(days)d)"
        }
        return days > 0 ? "+\(days)d" : "\(days)d"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Transit Time Dial (±3 Years)")
                        .font(.caption.bold())
                        .foregroundColor(.amberGold)
                    Text("\(dateFormatted) • \(offsetBadgeText) vs. Natal")
                        .font(.caption2.monospacedDigit())
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button("Today") {
                    withAnimation(.snappy) {
                        offsetDays = 0
                    }
                }
                .font(.caption2.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.elevatedSurface)
                .cornerRadius(8)
            }

            GeometryReader { geo in
                let width = max(1.0, geo.size.width)
                let span = maxDays - minDays
                let clampedOffset = max(minDays, min(maxDays, offsetDays))
                let ratio = (clampedOffset - minDays) / span
                let thumbX = ratio * width
                let zeroRatio = (0.0 - minDays) / span
                let zeroX = zeroRatio * width

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.elevatedSurface)
                        .frame(height: 6)

                    // Major scale ticks (-3Y, -1.5Y, Today, +1.5Y, +3Y)
                    ForEach([0.0, 0.25, 0.5, 0.75, 1.0], id: \.self) { tickFrac in
                        Rectangle()
                            .fill(tickFrac == 0.5 ? Color.amberGold.opacity(0.85) : Color.secondary.opacity(0.4))
                            .frame(width: tickFrac == 0.5 ? 2 : 1, height: tickFrac == 0.5 ? 16 : 10)
                            .position(x: tickFrac * width, y: geo.size.height / 2)
                    }

                    // Highlight span between Today and selected offset
                    let spanStart = min(zeroX, thumbX)
                    let spanWidth = max(4.0, abs(thumbX - zeroX))
                    Capsule()
                        .fill(Color.amberGold.opacity(0.75))
                        .frame(width: spanWidth, height: 6)
                        .position(x: spanStart + spanWidth / 2.0, y: geo.size.height / 2)

                    // Draggable scrubber knob
                    Circle()
                        .fill(Color.amberGold)
                        .frame(width: 22, height: 22)
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        .position(x: max(11.0, min(width - 11.0, thumbX)), y: geo.size.height / 2)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let x = max(0.0, min(width, value.location.x))
                            let r = x / width
                            let rawDays = minDays + r * span
                            offsetDays = (rawDays / stepDays).rounded() * stepDays
                        }
                )
            }
            .frame(height: 28)

            HStack(spacing: 6) {
                ForEach([
                    ("-3Y", -1095.0),
                    ("-1Y", -365.0),
                    ("Today", 0.0),
                    ("+1Y", 365.0),
                    ("+3Y", 1095.0)
                ], id: \.0) { label, days in
                    let active = abs(offsetDays - days) < 8.0
                    Button(label) {
                        withAnimation(.snappy) {
                            offsetDays = days
                        }
                    }
                    .font(.caption2.bold().monospacedDigit())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(active ? Color.amberGold.opacity(0.25) : Color.elevatedSurface)
                    .foregroundColor(active ? .amberGold : .primary)
                    .cornerRadius(8)
                }
            }
        }
        .padding(12)
        .modernCard(accented: true)
    }
}



// MARK: - North Indian Diamond Chart (With Optional Aspect Lines & Halos)

struct NorthIndianChartView: View {
    let baseRashi: Rashi
    let planets: [PlanetPosition]
    var transitPlanets: [PlanetPosition] = []
    @Binding var selectedHouse: Int
    var aspectSelection: AspectSelectionMode = .jupiter
    var vargottamaGrahas: Set<Graha> = []
    
    private let houseCenters: [Int: CGPoint] = [
        1: CGPoint(x: 0.50, y: 0.25),
        2: CGPoint(x: 0.25, y: 0.12),
        3: CGPoint(x: 0.12, y: 0.25),
        4: CGPoint(x: 0.25, y: 0.50),
        5: CGPoint(x: 0.12, y: 0.75),
        6: CGPoint(x: 0.25, y: 0.88),
        7: CGPoint(x: 0.50, y: 0.75),
        8: CGPoint(x: 0.75, y: 0.88),
        9: CGPoint(x: 0.88, y: 0.75),
        10: CGPoint(x: 0.75, y: 0.50),
        11: CGPoint(x: 0.88, y: 0.25),
        12: CGPoint(x: 0.75, y: 0.12)
    ]
    
    private func planetColor(_ p: PlanetPosition, isSelectedHouse: Bool) -> Color {
        switch p.dignityStatus {
        case .exalted: return .exaltedGreen
        case .debilitated: return .debilitatedCrimson
        case .ownSign: return .saffronAccent
        case .normal: return isSelectedHouse ? .amberGold : .primary
        case .moolatrikona: return .saffronAccent
        }
    }
    
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let aspectSourcePlanets = planets.filter { aspectSelection.filteredGrahas.contains($0.graha) }
            let aspectedHouses: Set<Int> = {
                guard !aspectSourcePlanets.isEmpty else { return [] }
                var set = Set<Int>()
                for p in aspectSourcePlanets {
                    for target in AstroSymbolHelper.aspectHouses(for: p.graha, fromHouse: p.house) {
                        set.insert(target)
                    }
                }
                return set
            }()
            
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.cardSurface)
                
                Path { path in
                    path.addRect(CGRect(x: 4, y: 4, width: w - 8, height: h - 8))
                    path.move(to: CGPoint(x: 4, y: 4))
                    path.addLine(to: CGPoint(x: w - 4, y: h - 4))
                    path.move(to: CGPoint(x: w - 4, y: 4))
                    path.addLine(to: CGPoint(x: 4, y: h - 4))
                    
                    path.move(to: CGPoint(x: w / 2, y: 4))
                    path.addLine(to: CGPoint(x: 4, y: h / 2))
                    path.addLine(to: CGPoint(x: w / 2, y: h - 4))
                    path.addLine(to: CGPoint(x: w - 4, y: h / 2))
                    path.closeSubpath()
                }
                .stroke(Color.amberGold.opacity(0.75), lineWidth: 1.5)
                
                if !aspectSourcePlanets.isEmpty {
                    ForEach(aspectSourcePlanets) { p in
                        if let fromPt = houseCenters[p.house] {
                            let targets = AstroSymbolHelper.aspectHouses(for: p.graha, fromHouse: p.house)
                            ForEach(targets, id: \.self) { targetH in
                                if let toPt = houseCenters[targetH], targetH != p.house {
                                    Path { line in
                                        line.move(to: CGPoint(x: w * fromPt.x, y: h * fromPt.y))
                                        line.addLine(to: CGPoint(x: w * toPt.x, y: h * toPt.y))
                                    }
                                    .stroke(
                                        Color.saffronAccent.opacity(0.55),
                                        style: StrokeStyle(lineWidth: 1.2, dash: [4, 3])
                                    )
                                }
                            }
                        }
                    }
                }
                
                ForEach(1...12, id: \.self) { house in
                    let rashiNum = ((baseRashi.rawValue + house - 2) % 12) + 1
                    let rashiObj = Rashi(rawValue: rashiNum) ?? .aries
                    let planetsInHouse = planets.filter { $0.house == house }
                    let transitsInHouse = transitPlanets.filter { $0.house == house }
                    let hasOverlay = !transitPlanets.isEmpty
                    let center = houseCenters[house] ?? CGPoint(x: 0.5, y: 0.5)
                    let isSelected = (selectedHouse == house)
                    let isAspected = aspectedHouses.contains(house) && !isSelected
                    
                    VStack(spacing: 1) {
                        Text("\(rashiNum) \(AstroSymbolHelper.zodiacGlyph(for: rashiObj))")
                            .font(.caption2.bold())
                            .foregroundColor(isSelected ? .saffronAccent : (isAspected ? .saffronAccent : .secondary))
                        
                        ForEach(planetsInHouse) { p in
                            let isVG = vargottamaGrahas.contains(p.graha)
                            Text("\(AstroSymbolHelper.grahaGlyph(for: p.graha)) \(p.graha.shortCode) \(p.compactDegree)\(isVG ? "✦" : "")")
                                .font(.system(size: hasOverlay ? 8.3 : 9.2, weight: hasOverlay ? .regular : .bold).monospacedDigit())
                                .foregroundColor(planetColor(p, isSelectedHouse: isSelected))
                                .opacity(hasOverlay && p.dignityStatus == .normal ? 0.45 : 1.0)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        
                        ForEach(transitsInHouse) { tp in
                            Text("→\(tp.graha.shortCode) \(tp.compactDegree)\(tp.isRetrograde ? "R" : "")")
                                .font(.system(size: 8.8, weight: .bold).monospacedDigit())
                                .foregroundColor(tp.isRetrograde ? .saffronAccent : .exaltedGreen)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                    .padding(.horizontal, 5)
                    .padding(.vertical, 4)
                    .background(
                        isSelected ? Color.amberGold.opacity(0.20) :
                        (isAspected ? Color.saffronAccent.opacity(0.14) : Color.clear)
                    )
                    .cornerRadius(8)
                    .position(x: w * center.x, y: h * center.y)
                    .onTapGesture {
                        selectedHouse = house
                    }
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
        }
    }
}

struct HouseInspectorCard: View {
    let chart: ComputedChart
    let baseRashi: Rashi
    let planets: [PlanetPosition]
    var transitPlanets: [PlanetPosition] = []
    let houseNumber: Int
    
    var body: some View {
        let rashiNum = ((baseRashi.rawValue + houseNumber - 2) % 12) + 1
        let rashi = Rashi(rawValue: rashiNum) ?? .aries
        let occupants = planets.filter { $0.house == houseNumber }
        let transitOccupants = transitPlanets.filter { $0.house == houseNumber }
        let av = VedicAstrologyEngine.ashtakavargaPrecisionReport(for: chart)
        let savBindu = av.sarvashtakavargaBindus[max(0, min(11, rashi.rawValue - 1))]
        
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("House \(houseNumber) • \(AstroSymbolHelper.zodiacGlyph(for: rashi)) \(rashi.name) (\(rashi.sanskrit))")
                    .font(.headline)
                    .foregroundColor(.amberGold)
                Spacer()
                Text("SAV \(savBindu) • \(AstroSymbolHelper.grahaGlyph(for: rashi.lord)) \(rashi.lord.rawValue)")
                    .font(.caption.bold().monospacedDigit())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.elevatedSurface)
                    .cornerRadius(8)
            }
            
            if occupants.isEmpty && transitOccupants.isEmpty {
                Text("No natal or transit Grahas in House \(houseNumber). Governed by \(rashi.lord.rawValue) and aspects.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(occupants) { p in
                    HStack(spacing: 6) {
                        Text("\(AstroSymbolHelper.grahaGlyph(for: p.graha)) \(p.graha.rawValue) • \(p.formattedDegree)")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                        if p.isRetrograde {
                            Text("(R)")
                                .font(.caption2.bold())
                                .foregroundColor(.saffronAccent)
                        }
                        if p.isCombust {
                            Text("• Combust")
                                .font(.caption2.bold())
                                .foregroundColor(.debilitatedCrimson)
                        }
                        Spacer()
                        Text(p.dignityLabel)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(
                                p.dignityStatus == .exalted ? .exaltedGreen :
                                p.dignityStatus == .debilitated ? .debilitatedCrimson : .saffronAccent
                            )
                    }
                }
                
                ForEach(transitOccupants) { tp in
                    HStack {
                        Text("→ \(AstroSymbolHelper.grahaGlyph(for: tp.graha)) \(tp.graha.rawValue) (Today) • \(tp.formattedDegree)\(tp.isRetrograde ? " (R)" : "")")
                            .font(.caption.bold().monospacedDigit())
                            .foregroundColor(tp.isRetrograde ? .saffronAccent : .exaltedGreen)
                        Spacer()
                        Text("Live Transit")
                            .font(.caption2.bold())
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding()
        .modernCard()
    }
}

struct AshtakavargaHeatmapCard: View {
    let bindus: [Int]
    let lagna: Rashi
    
    private func binduColor(_ count: Int) -> Color {
        if count >= 30 { return .exaltedGreen }
        if count >= 25 { return .amberGold }
        return .debilitatedCrimson
    }
    
    var body: some View {
        let total = bindus.reduce(0, +)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("12-Sign Support Map (SAV)", systemImage: "square.grid.4x3.fill")
                    .font(.headline)
                    .foregroundColor(.amberGold)
                Spacer()
                Text("Total: \(total)")
                    .font(.caption.bold().monospacedDigit())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.elevatedSurface)
                    .clipShape(Capsule())
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(0..<12, id: \.self) { idx in
                    let rashi = Rashi(rawValue: idx + 1) ?? .aries
                    let count = idx < bindus.count ? bindus[idx] : 28
                    let house = ((rashi.rawValue - lagna.rawValue + 12) % 12) + 1
                    let tint = binduColor(count)
                    
                    VStack(spacing: 3) {
                        Text("\(AstroSymbolHelper.zodiacGlyph(for: rashi)) \(rashi.name.prefix(3))")
                            .font(.caption.bold())
                        Text("\(count)")
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundColor(tint)
                        Text("H\(house)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(tint.opacity(0.11))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(tint.opacity(0.35), lineWidth: 0.8)
                    )
                    .cornerRadius(10)
                }
            }
        }
        .padding()
        .modernCard()
    }
}

struct NumerologyCard: View {
    let profile: BirthProfile
    let showVedic: Bool
    let showWestern: Bool
    
    var body: some View {
        let currentYear = Calendar(identifier: .gregorian).component(.year, from: Date())
        let num = VedicAstrologyEngine.numerologyProfile(for: profile, targetYear: currentYear)
        
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                IllustratedEmblemBadge(glyph: "∞", tint: .amberGold, size: 30)
                Text("Dual Numerology (\(String(format: "%04d", currentYear)) Cycle)")
                    .font(.headline)
                    .foregroundColor(.amberGold)
            }
            
            if showVedic {
                HStack(spacing: 10) {
                    StatBadge(title: "Mulank", value: "\(num.mulank)")
                    StatBadge(title: "Bhagyank", value: "\(num.bhagyank)")
                    StatBadge(title: "Vedic \(String(format: "%04d", currentYear))", value: "\(num.vedicPersonalYear)")
                }
            }
            if showWestern {
                HStack(spacing: 10) {
                    StatBadge(title: "Life Path", value: "\(num.westernLifePath)")
                    StatBadge(title: "Destiny", value: "\(num.westernDestiny)")
                    StatBadge(title: "West \(String(format: "%04d", currentYear))", value: "\(num.westernPersonalYear)")
                }
            }
        }
        .padding()
        .modernCard()
    }
}

struct StatBadge: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold())
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.elevatedSurface)
        .cornerRadius(10)
    }
}

// MARK: - Tab 2: Multi-Level Vimshottari Dasha Explorer





// MARK: - Tab 3: Yearly Forecast (Varshikphal & 12-Month Breakdown)


struct ForecastAreaRow: View {
    let label: String
    let labelColor: Color
    let text: String
    
    var body: some View {
        (Text("\(label): ")
            .font(.caption.bold())
            .foregroundColor(labelColor)
         + Text(text)
            .font(.caption)
            .foregroundColor(labelColor == .secondary ? .secondary : .primary))
    }
}

struct VarshikphalCard: View {
    let forecast: VarshikphalForecast
    let badge: String
    
    private var formattedYear: String {
        String(format: "%04d", forecast.year)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                IllustratedEmblemBadge(glyph: "☉", tint: .amberGold, size: 32)
                Text("\(formattedYear) Yearly Outlook")
                    .font(.headline)
                    .foregroundColor(.amberGold)
                Spacer()
                Text(badge)
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.amberGold.opacity(0.16))
                    .foregroundColor(.amberGold)
                    .clipShape(Capsule())
            }
            
            Text(forecast.themeTitle)
                .font(.subheadline.bold())
            
            ForEach(forecast.keyTransits, id: \.self) { t in
                Text("✦ \(t)")
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 7) {
                ForecastAreaRow(label: "Career & Authority", labelColor: .amberGold, text: forecast.careerAndAuthority)
                ForecastAreaRow(label: "Wealth & Assets", labelColor: .exaltedGreen, text: forecast.wealthAndAssets)
                ForecastAreaRow(label: "Relationships & Marriage", labelColor: .saffronAccent, text: forecast.relationshipsAndMarriage)
                ForecastAreaRow(label: "Family & Home", labelColor: .amberGold, text: forecast.familyAndHome)
                ForecastAreaRow(label: "Health & Vitality", labelColor: .exaltedGreen, text: forecast.healthAndVitality)
                ForecastAreaRow(label: "Education & Growth", labelColor: .amberGold, text: forecast.educationAndGrowth)
                ForecastAreaRow(label: "Travel & Relocation", labelColor: .saffronAccent, text: forecast.travelAndRelocation)
                ForecastAreaRow(label: "Focus & Remedies", labelColor: .saffronAccent, text: forecast.remediesAndFocus)
            }
        }
        .padding()
        .modernCard(accented: true)
    }
}

// MARK: - Tab 4: Daily Gochar, Muhurtha, Planner & Multi-Method Switchboard


struct MuhurthaWindowsCard: View {
    let windows: [MuhurthaWindow]
    let timeZoneIdentifier: String
    var onScheduleWindow: ((MuhurthaWindow) -> Void)? = nil
    var onRemindWindow: ((MuhurthaWindow) -> Void)? = nil
    
    private var timeFormatter: DateFormatter {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        df.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .current
        return df
    }
    
    var body: some View {
        let topWindows = windows
            .filter { $0.type.isFavorable }
            .sorted { $0.qualityScore > $1.qualityScore }
            .prefix(5)
        
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Best Timing Windows (Muhurtha)", systemImage: "clock.badge.checkmark.fill")
                    .font(.headline)
                    .foregroundColor(.amberGold)
                Spacer()
                Text("Choghadiya + Tara")
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.secondary)
            }
            
            ForEach(Array(topWindows)) { w in
                let tint: Color = w.qualityScore >= 75 ? .exaltedGreen : .amberGold
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("\(timeFormatter.string(from: w.startDate)) – \(timeFormatter.string(from: w.endDate))")
                            .font(.subheadline.bold().monospacedDigit())
                        Text("• \(w.type.shortLabel)")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(tint)
                        Spacer()
                        Text("\(w.qualityScore)%")
                            .font(.caption.bold().monospacedDigit())
                            .foregroundColor(tint)
                    }
                    Text(w.note)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    if onScheduleWindow != nil || onRemindWindow != nil {
                        HStack(spacing: 12) {
                            if let onScheduleWindow {
                                Button {
                                    onScheduleWindow(w)
                                } label: {
                                    Label("Calendar", systemImage: "calendar.badge.plus")
                                        .font(.caption2.bold())
                                }
                                .buttonStyle(.bordered)
                                .tint(.amberGold)
                            }
                            if let onRemindWindow {
                                Button {
                                    onRemindWindow(w)
                                } label: {
                                    Label("Reminder", systemImage: "bell.badge.plus")
                                        .font(.caption2.bold())
                                }
                                .buttonStyle(.bordered)
                                .tint(.saffronAccent)
                            }
                        }
                        .padding(.top, 2)
                    }
                }
                .padding(10)
                .background(Color.elevatedSurface)
                .cornerRadius(10)
            }
        }
        .padding()
        .modernCard()
    }
}

struct UpcomingIngressCard: View {
    let events: [TransitIngressEvent]
    
    private let df: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd MMM yyyy"
        return f
    }()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Upcoming Sign Shifts (Next 180 Days)", systemImage: "arrow.triangle.2.circlepath")
                .font(.headline)
                .foregroundColor(.amberGold)
            
            if events.isEmpty {
                Text("No major planet sign shifts in the selected window.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(events.prefix(8)) { ev in
                    HStack(alignment: .top, spacing: 8) {
                        Text(AstroSymbolHelper.grahaGlyph(for: ev.graha))
                            .font(.subheadline.bold())
                            .foregroundColor(.saffronAccent)
                            .frame(width: 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ev.summary)
                                .font(.caption.weight(.semibold))
                            Text("\(df.string(from: ev.date)) • \(AstroSymbolHelper.zodiacGlyph(for: ev.fromRashi)) → \(AstroSymbolHelper.zodiacGlyph(for: ev.toRashi)) \(ev.toRashi.name)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 2)
                    Divider()
                }
            }
        }
        .padding()
        .modernCard()
    }
}

struct GuidanceAreaCard: View {
    let area: String
    let icon: String
    var glyph: String = "✦"
    let highlight: String
    let caution: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                IllustratedEmblemBadge(glyph: glyph, tint: .amberGold, size: 28)
                Label(area, systemImage: icon)
                    .font(.headline)
                    .foregroundColor(.amberGold)
            }
            
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "checkmark.seal.fill").foregroundColor(.exaltedGreen)
                Text(highlight).font(.caption)
            }
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.saffronAccent)
                Text(caution).font(.caption).foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .modernCard()
    }
}

// MARK: - Tab 5: Profiles, Single-Profile Snapshot, PDF Theme & Export


struct BirthChartEditorSheet: View {
    enum Field: Hashable {
        case name
        case city
    }
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var locationSearch = LocationSearchManager()
    @FocusState private var focusedField: Field?
    
    private let profileID: UUID
    private let isEditing: Bool
    
    @State private var name: String
    @State private var birthDate: Date
    @State private var preview: ComputedChart?
    @State private var selectedCity: String
    @State private var latitude: Double
    @State private var longitude: Double
    @State private var timeZoneID: String
    
    private let ayanamsa: AyanamsaSystem
    private let houseMode: HouseSystemMode
    let onSave: (BirthProfile) -> Void
    
    init(existingProfile: BirthProfile?, onSave: @escaping (BirthProfile) -> Void) {
        self.profileID = existingProfile?.id ?? UUID()
        self.isEditing = (existingProfile != nil)
        self._name = State(initialValue: existingProfile?.name ?? "")
        self._birthDate = State(initialValue: existingProfile?.birthDate ?? Date())
        self._selectedCity = State(initialValue: existingProfile?.city ?? "Berlin, Germany")
        self._latitude = State(initialValue: existingProfile?.latitude ?? 52.5200)
        self._longitude = State(initialValue: existingProfile?.longitude ?? 13.4050)
        self._timeZoneID = State(initialValue: existingProfile?.timeZoneIdentifier ?? "Europe/Berlin")
        self.ayanamsa = existingProfile?.ayanamsaSystem ?? .lahiri
        self.houseMode = existingProfile?.houseSystemMode ?? .wholeSign
        self.onSave = onSave
    }
    
    var body: some View {
        let pickerTZ = TimeZone(identifier: timeZoneID) ?? .current
        let draftProfile = BirthProfile(
            id: profileID,
            name: name.isEmpty ? "New Profile" : name,
            birthDate: birthDate,
            city: selectedCity,
            latitude: latitude,
            longitude: longitude,
            timeZoneIdentifier: timeZoneID,
            ayanamsaSystem: ayanamsa,
            houseSystemMode: houseMode
        )
        let livePreview = preview ?? VedicAstrologyEngine.calculateChart(for: draftProfile)
        
        NavigationStack {
            Form {
                if !isEditing {
                    Section("Quick Setup") {
                        Text("Enter name, birth date/time, and birth city—your rising sign, moon sign, and live chart preview update automatically.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("Birth Details (Signs Auto-Calculated)") {
                    TextField("Full Name", text: $name)
                        .focused($focusedField, equals: .name)
                        .textContentType(.name)
                        .submitLabel(.next)
                        .onSubmit {
                            focusedField = .city
                        }
                    
                    DatePicker("Birth Date & Time", selection: $birthDate)
                        .environment(\.timeZone, pickerTZ)
                    
                    Text("Time zone: \(pickerTZ.identifier)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Section("Birth Location (Type to Auto-Fill)") {
                    TextField("Search birth city...", text: $locationSearch.query)
                        .focused($focusedField, equals: .city)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .onSubmit {
                            focusedField = nil
                        }
                    
                    ForEach(locationSearch.suggestions, id: \.self) { item in
                        Button {
                            locationSearch.resolve(completion: item) { city, lat, lon, tz in
                                // Keep the typed clock time when the time zone changes
                                var from = Calendar(identifier: .gregorian)
                                from.timeZone = TimeZone(identifier: timeZoneID) ?? .current
                                var to = from
                                to.timeZone = TimeZone(identifier: tz) ?? from.timeZone
                                let clock = from.dateComponents([.year, .month, .day, .hour, .minute], from: birthDate)
                                birthDate = to.date(from: clock) ?? birthDate
                                selectedCity = city
                                latitude = lat
                                longitude = lon
                                timeZoneID = tz
                                locationSearch.query = ""
                                locationSearch.suggestions = []
                                focusedField = nil
                            }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(item.title).font(.subheadline)
                                if !item.subtitle.isEmpty {
                                    Text(item.subtitle).font(.caption).foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    
                    HStack {
                        Text("Selected:")
                        Spacer()
                        Text(selectedCity).font(.caption.bold()).foregroundColor(.amberGold)
                    }
                    Text(String(format: "Lat: %.4f°, Lon: %.4f° (%@)", latitude, longitude, timeZoneID))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Section("Live Sidereal Calculation Preview") {
                    HStack {
                        Text("Ascendant (Lagna)")
                        Spacer()
                        Text("\(AstroSymbolHelper.zodiacGlyph(for: livePreview.lagna)) \(livePreview.lagna.name) (\(livePreview.lagnaFormattedDegree))")
                            .bold()
                            .foregroundColor(.amberGold)
                    }
                    HStack {
                        Text("Moon Sign (Rashi)")
                        Spacer()
                        Text("\(AstroSymbolHelper.zodiacGlyph(for: livePreview.moonRashi)) \(livePreview.moonRashi.name) (\(livePreview.birthStar))")
                            .bold()
                            .foregroundColor(.amberGold)
                    }
                }
            }
            .task(id: "\(birthDate.timeIntervalSince1970) \(latitude) \(longitude) \(timeZoneID)") {
                preview = VedicAstrologyEngine.calculateChart(for: draftProfile)
            }
            .navigationTitle(isEditing ? "Edit Kundali" : "Generate Kundali")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        focusedField = nil
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        focusedField = nil
                        onSave(draftProfile)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                }
            }
        }
    }
}

