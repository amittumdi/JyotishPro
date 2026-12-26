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
                ChartHomeView(chart: chart) {
                KundaliTabView(
                    chart: chart,
                    enableVedicNum: enableVedicNum,
                    enableWesternNum: enableWesternNum,
                    priorityArea: $priorityArea,
                    pdfTheme: $pdfTheme,
                    onAddProfile: { showingNewProfileSheet = true },
                    onExportPDF: { presentPDF(for: chart) }
                )
                }
                }
                .background(Color(red: 0.055, green: 0.063, blue: 0.19).ignoresSafeArea())
                .environment(\.colorScheme, .dark)
                .tabItem {
                    Label("Chart", systemImage: "star.circle.fill")
                }
                
                TodayHomeView(chart: chart, priorityArea: priorityArea) {
                GocharGuidanceTabView(
                    chart: chart,
                    priorityArea: $priorityArea,
                    enableParashari: $enableParashari,
                    enableLaalKitaab: $enableLaalKitaab,
                    enableBNN: $enableBNN,
                    enableVedicNum: $enableVedicNum,
                    enableWesternNum: $enableWesternNum,
                    onNotify: { showToast($0) }
                )
                }
                .tabItem {
                    Label("Today", systemImage: "sun.max.fill")
                }
                
                TimelineTabView(chart: chart, priorityArea: priorityArea)
                    .tabItem {
                        Label("Timeline", systemImage: "calendar")
                    }
                
                ProfilesTabView(
                    profiles: $store.profiles,
                    selectedProfileID: selectedProfileIDBinding,
                    showingNewProfileSheet: $showingNewProfileSheet,
                    pdfTheme: $pdfTheme,
                    onEditProfile: { profile in
                        editingProfile = profile
                    },
                    onExportProfilePDF: { chart in
                        presentPDF(for: chart)
                    }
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

private struct KundaliInteractiveChartSection: View {
    let displayedBaseRashi: Rashi
    let displayedPlanets: [PlanetPosition]
    let chart: ComputedChart
    let chartMode: KundaliTabView.ChartMode
    let vargottamaSet: Set<Graha>
    @Binding var overlayMode: ChartOverlayMode
    @Binding var selectedHouse: Int
    @Binding var aspectSelection: AspectSelectionMode

    @State private var transitOffsetDays: Double = 0

    private func houseForRashi(_ rashi: Rashi) -> Int {
        return ((rashi.rawValue - displayedBaseRashi.rawValue + 12) % 12) + 1
    }

    private var activeTransitDate: Date {
        Date().addingTimeInterval(transitOffsetDays * 86400.0)
    }

    private var scrubbedTransits: [PlanetPosition] {
        let rawTransits = VedicAstrologyEngine.todayTransits(for: chart, on: activeTransitDate)
        return rawTransits.map { tp in
            let rotatedHouse = houseForRashi(tp.rashi)
            return PlanetPosition(
                graha: tp.graha,
                siderealLongitude: tp.siderealLongitude,
                rashi: tp.rashi,
                degreeInSign: tp.degreeInSign,
                house: rotatedHouse,
                nakshatra: tp.nakshatra,
                pada: tp.pada,
                dignityLabel: tp.dignityLabel,
                dignityStatus: tp.dignityStatus,
                isRetrograde: tp.isRetrograde,
                isCombust: tp.isCombust
            )
        }
    }

    var body: some View {
        let activeOverlayTransits: [PlanetPosition] = (overlayMode == .overlay) ? scrubbedTransits : []

        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Natal + Transit Overlay")
                        .font(.caption.bold())
                        .foregroundColor(.amberGold)
                    Text("Faded = Natal Birth • Bold (→) = Scrubbed Transit")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Picker("Overlay Mode", selection: $overlayMode) {
                    ForEach(ChartOverlayMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 210)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.amberGold.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.amberGold.opacity(0.28), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            NorthIndianChartView(
                baseRashi: displayedBaseRashi,
                planets: displayedPlanets,
                transitPlanets: activeOverlayTransits,
                selectedHouse: $selectedHouse,
                aspectSelection: aspectSelection,
                vargottamaGrahas: vargottamaSet
            )
            .frame(height: 360)

            TransitTimeDialWidget(offsetDays: $transitOffsetDays)

            VStack(alignment: .leading, spacing: 8) {
                Text("Select Planetary Aspects to Highlight")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                Picker("Planetary Aspects", selection: $aspectSelection) {
                    ForEach(AspectSelectionMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }

            HouseInspectorCard(
                chart: chart,
                baseRashi: displayedBaseRashi,
                planets: displayedPlanets,
                transitPlanets: activeOverlayTransits,
                houseNumber: selectedHouse
            )

            AspectBenefitsCard(
                selection: aspectSelection,
                planets: displayedPlanets,
                baseRashi: displayedBaseRashi
            )

            if overlayMode == .overlay {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Planet Shift (Natal → Scrubbed Transit)")
                            .font(.subheadline.bold())
                            .foregroundColor(.amberGold)
                        Spacer()
                        Text(chartMode == .lagna ? "From Lagna (H1)" : "From Moon (H1)")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.secondary)
                    }

                    ForEach(displayedPlanets) { np in
                        if let tp = activeOverlayTransits.first(where: { $0.graha == np.graha }) {
                            let natalH = houseForRashi(np.rashi)
                            let transitH = houseForRashi(tp.rashi)
                            HStack(spacing: 6) {
                                Text("\(AstroSymbolHelper.grahaGlyph(for: np.graha)) \(np.graha.rawValue)")
                                    .font(.caption.bold())
                                    .frame(width: 84, alignment: .leading)

                                Text("H\(natalH) \(np.rashi.name.prefix(3))")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundColor(.secondary)

                                Image(systemName: "arrow.right")
                                    .font(.caption2)
                                    .foregroundColor(.amberGold)

                                Text("H\(transitH) \(tp.rashi.name) \(tp.compactDegree)\(tp.isRetrograde ? " (R)" : "")")
                                    .font(.caption2.bold().monospacedDigit())
                                    .foregroundColor(tp.isRetrograde ? .saffronAccent : .exaltedGreen)

                                Spacer()
                            }
                            .padding(.vertical, 2)
                            Divider()
                        }
                    }
                }
                .padding()
                .modernCard(accented: true)
            }
        }
    }
}

struct KundaliTabView: View {
    enum ChartMode: String, CaseIterable, Identifiable {
        case lagna = "Lagna Chart"
        case moon = "Moon Chart"
        var id: String { rawValue }
    }
    
    let chart: ComputedChart
    let enableVedicNum: Bool
    let enableWesternNum: Bool
    @Binding var priorityArea: String
    @Binding var pdfTheme: PDFVisualTheme
    let onAddProfile: () -> Void
    let onExportPDF: () -> Void
    
    @State private var selectedHouse: Int = 1
    @State private var chartMode: ChartMode = .lagna
    @State private var overlayMode: ChartOverlayMode = .overlay
    @State private var aspectSelection: AspectSelectionMode = .jupiter
    
    var body: some View {
        let moonPositions = VedicAstrologyEngine.moonChartPositions(for: chart)
        let rawTodayTransits = VedicAstrologyEngine.todayTransits(for: chart, on: Date())
        let displayedBaseRashi: Rashi = (chartMode == .lagna) ? chart.lagna : chart.moonRashi
        let displayedPlanets: [PlanetPosition] = (chartMode == .lagna) ? chart.planets : moonPositions
        let alignedTransits: [PlanetPosition] = rawTodayTransits.map { tp in
            let rotatedHouse = ((tp.rashi.rawValue - displayedBaseRashi.rawValue + 12) % 12) + 1
            return PlanetPosition(
                graha: tp.graha,
                siderealLongitude: tp.siderealLongitude,
                rashi: tp.rashi,
                degreeInSign: tp.degreeInSign,
                house: rotatedHouse,
                nakshatra: tp.nakshatra,
                pada: tp.pada,
                dignityLabel: tp.dignityLabel,
                dignityStatus: tp.dignityStatus,
                isRetrograde: tp.isRetrograde,
                isCombust: tp.isCombust
            )
        }
        let generalForecast = VedicAstrologyEngine.generalLifeForecast(for: chart)
        let avReport = VedicAstrologyEngine.ashtakavargaPrecisionReport(for: chart)
        let vargottamaSet = Set(avReport.grahaProfiles.filter { $0.isVargottama }.map { $0.graha })
        let vargottamaGrahas = vargottamaSet.map { $0.rawValue }.sorted()
        
        return NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 12) {
                            IllustratedEmblemBadge(
                                glyph: AstroSymbolHelper.zodiacGlyph(for: chart.lagna),
                                tint: .amberGold,
                                size: 46
                            )
                            VStack(alignment: .leading, spacing: 3) {
                                Text(chart.profile.name)
                                    .font(.title2.bold())
                                Text("\(AstroSymbolHelper.zodiacGlyph(for: chart.lagna)) \(chart.lagna.name) Lagna (\(chart.lagnaFormattedDegree)) • \(AstroSymbolHelper.zodiacGlyph(for: chart.moonRashi)) \(chart.moonRashi.name) Rashi • \(chart.birthStar)")
                                    .font(.caption.weight(.medium))
                                    .foregroundColor(.amberGold)
                            }
                            Spacer()
                            HStack(spacing: 12) {
                                Button(action: onExportPDF) {
                                    Image(systemName: "arrow.down.doc.fill")
                                        .font(.title3)
                                        .foregroundColor(.amberGold)
                                }
                                Button(action: onAddProfile) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(.amberGold)
                                }
                            }
                        }
                        
                        Divider()
                        
                        BirthReferenceBanner(profile: chart.profile)
                            .lineLimit(2)
                            .minimumScaleFactor(0.9)
                    }
                    .padding()
                    .modernCard(accented: true)
                    
                    Picker("Chart Type", selection: $chartMode) {
                        ForEach(ChartMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    HStack(spacing: 14) {
                        Label("Exalted", systemImage: "arrow.up.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.exaltedGreen)
                        Label("Debilitated", systemImage: "arrow.down.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.debilitatedCrimson)
                        Spacer()
                        Text("\(AstroSymbolHelper.zodiacGlyph(for: displayedBaseRashi)) North Indian • \(chartMode.rawValue)")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 4)
                    
                    KundaliInteractiveChartSection(
                        displayedBaseRashi: displayedBaseRashi,
                        displayedPlanets: displayedPlanets,
                        chart: chart,
                        chartMode: chartMode,
                        vargottamaSet: vargottamaSet,
                        overlayMode: $overlayMode,
                        selectedHouse: $selectedHouse,
                        aspectSelection: $aspectSelection
                    )
                    
                    AshtakavargaHeatmapCard(
                        bindus: avReport.sarvashtakavargaBindus,
                        lagna: chart.lagna
                    )
                    
                    PrecisionSynthesisBanner(
                        title: "Ashtakavarga & Vargottama Snapshot",
                        synthesis: "Strong SAV: \(avReport.strongRashisSummary) • Caution SAV: \(avReport.cautionRashisSummary)",
                        subtitle: "Vargottama (D1=D9): \(vargottamaGrahas.isEmpty ? "None" : vargottamaGrahas.joined(separator: ", ")) • Active: \(VedicAstrologyEngine.activeDashaSummary(for: chart))"
                    )
                    .padding(.horizontal, 2)
                    
                    
                    if enableVedicNum || enableWesternNum {
                        NumerologyCard(
                            profile: chart.profile,
                            showVedic: enableVedicNum,
                            showWestern: enableWesternNum
                        )
                    }
                    
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Graha Degrees, Strength & Dignity (Lahiri \(String(format: "%.2f°", chart.ayanamsa)))")
                            .font(.headline)
                            .foregroundColor(.amberGold)
                        
                        ForEach(chart.planets) { p in
                            let prof = avReport.grahaProfiles.first(where: { $0.graha == p.graha })
                            HStack(spacing: 8) {
                                Text("\(AstroSymbolHelper.grahaGlyph(for: p.graha)) \(p.graha.rawValue)")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(width: 90, alignment: .leading)
                                
                                Text("\(AstroSymbolHelper.zodiacGlyph(for: p.rashi)) \(p.rashi.name) \(p.formattedDegree)")
                                    .font(.caption.monospacedDigit())
                                
                                Spacer()
                                
                                if let prof {
                                    Text("\(prof.strengthScore)%")
                                        .font(.caption2.bold().monospacedDigit())
                                        .foregroundColor(.amberGold)
                                }
                                
                                if p.dignityStatus == .exalted {
                                    Text("Exalted")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.exaltedGreen.opacity(0.16))
                                        .foregroundColor(.exaltedGreen)
                                        .clipShape(Capsule())
                                } else if p.dignityStatus == .debilitated {
                                    Text("Debilitated")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.debilitatedCrimson.opacity(0.16))
                                        .foregroundColor(.debilitatedCrimson)
                                        .clipShape(Capsule())
                                }
                                
                                if p.isRetrograde {
                                    Text("R")
                                        .font(.caption2.bold().monospacedDigit())
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(Color.saffronAccent.opacity(0.16))
                                        .foregroundColor(.saffronAccent)
                                        .clipShape(Capsule())
                                }
                                
                                if p.isCombust {
                                    Text("Comb")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(Color.debilitatedCrimson.opacity(0.16))
                                        .foregroundColor(.debilitatedCrimson)
                                        .clipShape(Capsule())
                                }
                                
                                Text("H\(p.house) • \(p.nakshatra)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 3)
                            Divider()
                        }
                    }
                    .padding()
                    .modernCard()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("General Life Forecast & Yogas")
                            .font(.headline)
                            .foregroundColor(.amberGold)
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("♂ Manglik: \(generalForecast.manglikStatus)")
                                .font(.subheadline.bold())
                                .foregroundColor(.saffronAccent)
                            Text(generalForecast.manglikDetail)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Text("🌐 Foreign Settlement")
                                .font(.subheadline.bold())
                                .padding(.top, 4)
                            Text(generalForecast.foreignSettlementYoga)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Text("♥ Marriage & Partnership")
                                .font(.subheadline.bold())
                                .padding(.top, 4)
                            Text(generalForecast.marriageYoga)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Text("◈ Wealth & Property")
                                .font(.subheadline.bold())
                                .padding(.top, 4)
                            Text(generalForecast.wealthAndPropertyYoga)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Divider()
                        
                        Text("Yogas & Dasha Activation Windows")
                            .font(.subheadline.bold())
                            .foregroundColor(.amberGold)
                        
                        ForEach(generalForecast.yogas) { yoga in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("✦ \(yoga.name) (\(yoga.sanskritName))")
                                        .font(.subheadline.bold())
                                    Spacer()
                                    Text(yoga.statusLabel)
                                        .font(.caption2.bold())
                                        .foregroundColor(.saffronAccent)
                                }
                                Text(yoga.description)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("Periods: \(yoga.activePeriods.joined(separator: " • "))")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundColor(.amberGold)
                            }
                            .padding(10)
                            .background(Color.elevatedSurface)
                            .cornerRadius(12)
                        }
                    }
                    .padding()
                    .modernCard()
                }
                .padding()
            }
            .background(Color.screenBg.ignoresSafeArea())
            .navigationTitle("Vedic Kundali")
            .navigationBarTitleDisplayMode(.inline)
        }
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

struct DashasTabView: View {
    let chart: ComputedChart
    private let now = Date()
    
    private let formatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        return df
    }()
    
    var body: some View {
        NavigationStack {
            List {
                Section("Vimshottari Mahadasha (Tap to Drill Down)") {
                    ForEach(chart.mahadashas) { maha in
                        let isNow = (now >= maha.startDate && now <= maha.endDate)
                        NavigationLink {
                            AntardashaListView(mahadasha: maha, referenceDate: now)
                        } label: {
                            HStack(spacing: 10) {
                                IllustratedEmblemBadge(
                                    glyph: AstroSymbolHelper.grahaGlyph(for: maha.lord),
                                    tint: isNow ? .saffronAccent : .amberGold,
                                    size: 36
                                )
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\(maha.lord.rawValue) (\(maha.lord.sanskrit))")
                                        .font(.headline)
                                    Text("\(formatter.string(from: maha.startDate)) → \(formatter.string(from: maha.endDate))")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                if isNow {
                                    Text("ACTIVE")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.saffronAccent)
                                        .foregroundColor(.white)
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
            }
            .navigationTitle("Vimshottari Dashas")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct AntardashaListView: View {
    let mahadasha: DashaSlot
    let referenceDate: Date
    private let formatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        return df
    }()
    
    var body: some View {
        let antardashas = VedicAstrologyEngine.subPeriods(for: mahadasha, childLevelName: "Antardasha (Bhukti)")
        List {
            Section("\(mahadasha.lord.rawValue) Mahadasha • Antardashas") {
                ForEach(antardashas) { antar in
                    let isActive = (referenceDate >= antar.startDate && referenceDate <= antar.endDate)
                    NavigationLink {
                        PratyantardashaListView(mahadashaLord: mahadasha.lord, antardasha: antar, referenceDate: referenceDate)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(AstroSymbolHelper.grahaGlyph(for: antar.lord)) \(mahadasha.lord.shortCode) / \(antar.lord.rawValue)")
                                    .font(.subheadline.bold())
                                Text("\(formatter.string(from: antar.startDate)) → \(formatter.string(from: antar.endDate))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if isActive {
                                Text("CURRENT")
                                    .font(.caption2.bold())
                                    .foregroundColor(.amberGold)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .navigationTitle("\(mahadasha.lord.rawValue) Antardasha")
    }
}

struct PratyantardashaListView: View {
    let mahadashaLord: Graha
    let antardasha: DashaSlot
    let referenceDate: Date
    private let formatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        return df
    }()
    
    var body: some View {
        let pratyantars = VedicAstrologyEngine.subPeriods(for: antardasha, childLevelName: "Pratyantardasha")
        List {
            Section("\(mahadashaLord.shortCode)/\(antardasha.lord.shortCode) • Pratyantardashas") {
                ForEach(pratyantars) { prat in
                    let isActive = (referenceDate >= prat.startDate && referenceDate <= prat.endDate)
                    NavigationLink {
                        MonthlyDashaListView(
                            pathLabel: "\(mahadashaLord.shortCode)/\(antardasha.lord.shortCode)/\(prat.lord.shortCode)",
                            pratyantar: prat,
                            referenceDate: referenceDate
                        )
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(AstroSymbolHelper.grahaGlyph(for: prat.lord)) \(mahadashaLord.shortCode) / \(antardasha.lord.shortCode) / \(prat.lord.rawValue)")
                                    .font(.subheadline.weight(.semibold))
                                Text("\(formatter.string(from: prat.startDate)) → \(formatter.string(from: prat.endDate))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if isActive {
                                Text("CURRENT")
                                    .font(.caption2.bold())
                                    .foregroundColor(.amberGold)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .navigationTitle("\(antardasha.lord.rawValue) Bhukti")
    }
}

struct MonthlyDashaListView: View {
    let pathLabel: String
    let pratyantar: DashaSlot
    let referenceDate: Date
    private let formatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "dd MMM yyyy"
        return df
    }()
    
    var body: some View {
        let months = VedicAstrologyEngine.monthlyPeriods(for: pratyantar)
        List {
            Section("Monthly Windows (\(pathLabel))") {
                ForEach(months) { item in
                    let isActive = (referenceDate >= item.startDate && referenceDate <= item.endDate)
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.levelLabel)
                                .font(.subheadline.weight(.semibold))
                            Text("\(formatter.string(from: item.startDate)) – \(formatter.string(from: item.endDate))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        if isActive {
                            Text("THIS MONTH")
                                .font(.caption2.bold())
                                .foregroundColor(.saffronAccent)
                        }
                    }
                    .padding(.vertical, 3)
                }
            }
        }
        .navigationTitle("Monthly Breakdown")
    }
}

// MARK: - Tab 3: Yearly Forecast (Varshikphal & 12-Month Breakdown)

struct ForecastTabView: View {
    let chart: ComputedChart
    let priorityArea: String
    
    @State private var selectedYear: Int = Calendar(identifier: .gregorian).component(.year, from: Date())
    
    private let today = Date()
    
    private func yearString(_ year: Int) -> String {
        String(format: "%04d", year)
    }
    
    private func displayMonthName(_ monthIndex: Int, fallback: String = "") -> String {
        let names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        if (1...12).contains(monthIndex) {
            return names[monthIndex - 1]
        }
        return fallback.hasPrefix("M") ? fallback : (fallback.isEmpty ? "Jan" : fallback)
    }
    
    var body: some View {
        let currentYear = Calendar(identifier: .gregorian).component(.year, from: today)
        let currentMonth = Calendar(identifier: .gregorian).component(.month, from: today)
        let varshik = VedicAstrologyEngine.varshikphal(for: chart, year: selectedYear)
        let months = VedicAstrologyEngine.monthlyBreakdown(for: chart, year: selectedYear)
        let yearSynthesis = VedicAstrologyEngine.precisionYearlySynthesis(for: chart, year: selectedYear)
        let currentMonthSynthesis = VedicAstrologyEngine.precisionMonthlySynthesis(for: chart, year: selectedYear, month: currentMonth)
        
        return NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Forecast Year", selection: $selectedYear) {
                        Text(yearString(currentYear)).tag(currentYear)
                        Text(yearString(currentYear + 1)).tag(currentYear + 1)
                    }
                    .pickerStyle(.segmented)
                    .environment(\.locale, Locale(identifier: "en_US_POSIX"))
                    
                    PrecisionSynthesisBanner(
                        title: "\(yearString(selectedYear)) Big-Picture Overview",
                        synthesis: yearSynthesis,
                        subtitle: "This Month (\(displayMonthName(currentMonth))): \(currentMonthSynthesis) • Priority: \(priorityArea)"
                    )
                    
                    VarshikphalCard(
                        forecast: varshik,
                        badge: selectedYear == currentYear ? "CURRENT YEAR" : "NEXT YEAR"
                    )
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("\(yearString(selectedYear)) Month-by-Month Breakdown (\(chart.profile.name))")
                            .font(.headline)
                            .foregroundColor(.amberGold)
                        
                        ForEach(months) { slot in
                            let isThisMonth = (selectedYear == currentYear && slot.monthIndex == currentMonth)
                            let monthSynth = VedicAstrologyEngine.precisionMonthlySynthesis(for: chart, year: selectedYear, month: slot.monthIndex)
                            let mName = displayMonthName(slot.monthIndex, fallback: slot.monthName)
                            VStack(alignment: .leading, spacing: 7) {
                                HStack(spacing: 8) {
                                    IllustratedEmblemBadge(
                                        glyph: AstroSymbolHelper.zodiacGlyph(for: slot.sunSign),
                                        tint: isThisMonth ? .saffronAccent : .amberGold,
                                        size: 28
                                    )
                                    Text("\(mName) \(yearString(selectedYear))")
                                        .font(.subheadline.bold())
                                    Spacer()
                                    if isThisMonth {
                                        Text("CURRENT MONTH")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(Color.saffronAccent)
                                            .foregroundColor(.white)
                                            .clipShape(Capsule())
                                    }
                                }
                                
                                Text(slot.focusTheme)
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(.amberGold)
                                
                                Text(monthSynth)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                
                                ForecastAreaRow(label: "Career", labelColor: .amberGold, text: slot.careerNote)
                                ForecastAreaRow(label: "Finance", labelColor: .exaltedGreen, text: slot.financeNote)
                                ForecastAreaRow(label: "Relationships & Family", labelColor: .saffronAccent, text: "\(slot.relationshipsNote) \(slot.familyNote)")
                                ForecastAreaRow(label: "Wellness, Growth & Travel", labelColor: .secondary, text: "\(slot.wellnessNote) \(slot.growthAndTravelNote)")
                            }
                            .padding(12)
                            .background(Color.elevatedSurface)
                            .cornerRadius(12)
                        }
                    }
                    .padding()
                    .modernCard()
                }
                .padding()
            }
            .background(Color.screenBg.ignoresSafeArea())
            .navigationTitle("Yearly Forecast")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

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

struct GocharGuidanceTabView: View {
    let chart: ComputedChart
    @Binding var priorityArea: String
    @Binding var enableParashari: Bool
    @Binding var enableLaalKitaab: Bool
    @Binding var enableBNN: Bool
    @Binding var enableVedicNum: Bool
    @Binding var enableWesternNum: Bool
    let onNotify: (String) -> Void
    
    private let today = Date()
    private let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .full
        return df
    }()
    
    var body: some View {
        let transitsToday = VedicAstrologyEngine.todayTransits(for: chart, on: today)
        let moonT = transitsToday.first(where: { $0.graha == .moon })
        let jupT = transitsToday.first(where: { $0.graha == .jupiter })
        let natalMoonLon = chart.planets.first(where: { $0.graha == .moon })?.siderealLongitude ?? 0
        let transitMoonLon = moonT?.siderealLongitude ?? natalMoonLon
        
        let digest = VedicAstrologyEngine.precisionDailyDigest(
            for: chart,
            on: today,
            natalMoonNakshatraIndex0To26: VedicAstrologyEngine.nakshatraIndex(for: natalMoonLon),
            transitMoonNakshatraIndex0To26: VedicAstrologyEngine.nakshatraIndex(for: transitMoonLon),
            enableParashari: enableParashari,
            enableLaalKitaab: enableLaalKitaab,
            enableBNN: enableBNN,
            enableVedicNum: enableVedicNum,
            enableWesternNum: enableWesternNum
        )
        
        let precisionTransit = VedicAstrologyEngine.dailyPrecisionTransit(
            for: chart,
            transitMoonRashi: moonT?.rashi ?? chart.moonRashi,
            transitMoonNakshatraIndex0To26: VedicAstrologyEngine.nakshatraIndex(for: transitMoonLon),
            natalMoonNakshatraIndex0To26: VedicAstrologyEngine.nakshatraIndex(for: natalMoonLon),
            transitGraha: .jupiter,
            transitGrahaRashi: jupT?.rashi
        )
        
        let areaScores = VedicAstrologyEngine.lifeAreaScores(for: chart, on: today)
        let brief = VedicAstrologyEngine.actionDecisionBrief(for: chart, on: today, priorityArea: priorityArea)
        
        return NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(alignment: .top, spacing: 12) {
                        IllustratedEmblemBadge(glyph: "☉☽", tint: .amberGold, size: 42)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Today's Gochar • \(chart.profile.name)")
                                .font(.headline)
                                .foregroundColor(.amberGold)
                            Text(dateFormatter.string(from: today))
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(precisionTransit.qualityRating)
                                .font(.caption.bold())
                                .foregroundColor(
                                    precisionTransit.isChandrashtama ? .debilitatedCrimson :
                                    (precisionTransit.isAuspiciousTara ? .exaltedGreen : .saffronAccent)
                                )
                            Text(digest.moonTransitNote)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding()
                    .modernCard(accented: true)
                    
                    PrecisionSynthesisBanner(
                        title: "Tara Bala & Ashtakavarga Window",
                        synthesis: precisionTransit.guidanceNote,
                        subtitle: "Active Dasha: \(digest.activeDashaLabel)"
                    )
                    
                    SystemConfluenceCard(
                        summary: ChartPrecisionAnalyzer.confluence(for: chart, on: Date(), priorityArea: priorityArea),
                        cuspNote: ChartPrecisionAnalyzer.cuspSensitivityNote(for: chart)
                    )
                    
                    ActionDecisionBriefCard(brief: brief, priorityArea: $priorityArea)
                    
                    LifeAreaConfidenceSection(scores: areaScores)
                    
                    MuhurthaWindowsCard(
                        windows: VedicAstrologyEngine.muhurthaWindows(for: chart, on: today),
                        timeZoneIdentifier: chart.profile.timeZoneIdentifier,
                        onScheduleWindow: { win in
                            DevicePlannerBridge.addCalendarEvent(
                                title: "JyotishPro \(win.type.shortLabel) Window (\(chart.profile.name))",
                                startDate: win.startDate,
                                endDate: win.endDate,
                                notes: win.note,
                                completion: onNotify
                            )
                        },
                        onRemindWindow: { win in
                            DevicePlannerBridge.addReminder(
                                title: "\(win.type.shortLabel) Window — \(chart.profile.name)",
                                dueDate: win.startDate,
                                notes: win.note,
                                completion: onNotify
                            )
                        }
                    )
                    
                    UpcomingIngressCard(
                        events: VedicAstrologyEngine.upcomingTransits(for: chart, from: today, daysAhead: 180)
                    )
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Prediction Engine Switchboard")
                            .font(.headline)
                            .foregroundColor(.amberGold)
                        
                        Toggle("Parashari Gochar (Transits)", isOn: $enableParashari)
                        Toggle("Laal Kitaab (Pakka Ghar & Upay)", isOn: $enableLaalKitaab)
                        Toggle("Bhrigu Nandi Nadi (Predictions & Trines)", isOn: $enableBNN)
                        Toggle("Vedic Ank Jyotish (Mulank / Bhagyank)", isOn: $enableVedicNum)
                        Toggle("Western Pythagorean Numerology", isOn: $enableWesternNum)
                    }
                    .tint(.amberGold)
                    .padding()
                    .modernCard()
                    
                    if enableParashari {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Live Graha Gochar (Today)")
                                .font(.headline)
                                .foregroundColor(.amberGold)
                            
                            ForEach(transitsToday) { t in
                                HStack {
                                    Text("\(AstroSymbolHelper.grahaGlyph(for: t.graha)) \(t.graha.rawValue)")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(width: 90, alignment: .leading)
                                    Text("\(AstroSymbolHelper.zodiacGlyph(for: t.rashi)) \(t.rashi.name) \(t.formattedDegree)\(t.isRetrograde ? " (R)" : "")")
                                        .font(.caption.monospacedDigit())
                                    Spacer()
                                    Text("House \(t.house) • \(t.nakshatra)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.vertical, 2)
                                Divider()
                            }
                        }
                        .padding()
                        .modernCard()
                    }
                    
                    GuidanceAreaCard(
                        area: "Office & Career Decisions",
                        icon: "briefcase.fill",
                        glyph: "♃",
                        highlight: digest.officeHighlight,
                        caution: digest.officeCaution
                    )
                    
                    GuidanceAreaCard(
                        area: "Home & Social Harmony",
                        icon: "house.fill",
                        glyph: "☽",
                        highlight: digest.homeHighlight,
                        caution: digest.homeCaution
                    )
                    
                    GuidanceAreaCard(
                        area: "Wealth & Finance Decisions",
                        icon: "banknote.fill",
                        glyph: "♀",
                        highlight: digest.wealthHighlight,
                        caution: digest.wealthCaution
                    )
                    
                    if enableLaalKitaab {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Laal Kitaab (लाल किताब) Analysis & Upay")
                                .font(.headline)
                                .foregroundColor(.saffronAccent)
                            
                            ForEach(VedicAstrologyEngine.laalKitaabInsights(for: chart), id: \.title) { item in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("❖ \(item.title)").font(.subheadline.bold())
                                    Text(item.detail).font(.caption).foregroundColor(.secondary)
                                    Text("Upay: \(item.upay)").font(.caption.bold()).foregroundColor(.amberGold)
                                }
                                .padding(.vertical, 3)
                                Divider()
                            }
                        }
                        .padding()
                        .modernCard()
                    }
                    
                    if enableBNN {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Bhrigu Nandi Nadi (भृगु नंदी नाड़ी) Predictions")
                                .font(.headline)
                                .foregroundColor(.amberGold)
                            
                            ForEach(VedicAstrologyEngine.bhriguNandiNadiPredictions(for: chart)) { item in
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("△ \(item.direction)").font(.subheadline.bold())
                                    Text(item.degreeChain)
                                        .font(.caption.monospacedDigit())
                                        .foregroundColor(.saffronAccent)
                                    Text(item.prediction)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.vertical, 4)
                                Divider()
                            }
                        }
                        .padding()
                        .modernCard()
                    }
                }
                .padding()
            }
            .background(Color.screenBg.ignoresSafeArea())
            .navigationTitle("Daily Gochar")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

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

struct ProfilesTabView: View {
    @Binding var profiles: [BirthProfile]
    @Binding var selectedProfileID: UUID
    @Binding var showingNewProfileSheet: Bool
    @Binding var pdfTheme: PDFVisualTheme
    let onEditProfile: (BirthProfile) -> Void
    let onExportProfilePDF: (ComputedChart) -> Void
    
    var body: some View {
        let activeProfile = profiles.first(where: { $0.id == selectedProfileID }) ?? profiles.first
        
        return NavigationStack {
            List {
                Section("PDF Dossier Theme") {
                    Picker("Dossier Style", selection: $pdfTheme) {
                        ForEach(PDFVisualTheme.allCases) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                if let prof = activeProfile {
                    let chart = VedicAstrologyEngine.calculateChart(for: prof)
                    let activeDasha = VedicAstrologyEngine.activeDashaSummary(for: chart)
                    
                    Section("Selected Profile Snapshot (\(prof.name))") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(AstroSymbolHelper.zodiacGlyph(for: chart.lagna)) \(chart.lagna.name) Lagna • \(AstroSymbolHelper.zodiacGlyph(for: chart.moonRashi)) \(chart.moonRashi.name) Moon • \(chart.birthStar)")
                                .font(.subheadline.bold())
                                .foregroundColor(.amberGold)
                            Text("Active Cycle: \(activeDasha)")
                                .font(.caption)
                            Text("Birth Place: \(prof.city)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                Section("Saved Kundalis") {
                    ForEach(profiles) { profile in
                        let preview = VedicAstrologyEngine.calculateChart(for: profile)
                        
                        HStack(spacing: 12) {
                            IllustratedEmblemBadge(
                                glyph: AstroSymbolHelper.zodiacGlyph(for: preview.lagna),
                                tint: .amberGold,
                                size: 36
                            )
                            VStack(alignment: .leading, spacing: 4) {
                                Text(profile.name)
                                    .font(.headline)
                                Text("\(preview.lagna.name) Lagna • \(AstroSymbolHelper.zodiacGlyph(for: preview.moonRashi)) \(preview.moonRashi.name) Moon • \(profile.city)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            
                            Button {
                                onExportProfilePDF(preview)
                            } label: {
                                Image(systemName: "arrow.down.doc")
                                    .font(.title3)
                                    .foregroundColor(.amberGold)
                            }
                            .buttonStyle(.plain)
                            
                            Button {
                                onEditProfile(profile)
                            } label: {
                                Image(systemName: "pencil.circle")
                                    .font(.title3)
                                    .foregroundColor(.amberGold)
                            }
                            .buttonStyle(.plain)
                            
                            if profile.id == selectedProfileID {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.amberGold)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedProfileID = profile.id
                        }
                    }
                    .onDelete { idxSet in
                        if profiles.count > 1 {
                            profiles.remove(atOffsets: idxSet)
                            if !profiles.contains(where: { $0.id == selectedProfileID }) {
                                selectedProfileID = profiles[0].id
                            }
                        }
                    }
                }
            }
            .navigationTitle("Saved Kundalis")
            .toolbar {
                Button(action: { showingNewProfileSheet = true }) {
                    Label("Add", systemImage: "plus")
                }
            }
        }
    }
}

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
        let livePreview = VedicAstrologyEngine.calculateChart(for: draftProfile)
        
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

// MARK: - Timeline (dashas and yearly forecast in one place)

struct TimelineTabView: View {
    let chart: ComputedChart
    let priorityArea: String
    @State private var showForecast = false

    var body: some View {
        VStack(spacing: 0) {
            Picker("Timeline", selection: $showForecast) {
                Text("Dashas").tag(false)
                Text("Year forecast").tag(true)
            }
            .pickerStyle(.segmented)
            .padding()
            if showForecast {
                ForecastTabView(chart: chart, priorityArea: priorityArea)
            } else {
                DashasTabView(chart: chart)
            }
        }
        .background(Color.screenBg)
    }
}
