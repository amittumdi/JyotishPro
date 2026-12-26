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
