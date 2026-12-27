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
    
    
    
}

// MARK: - Native Calendar & Reminders Helper (EventKit + .ics Fallback)

enum DevicePlannerBridge {
    private static let eventStore = EKEventStore()
    
    
    
    // MARK: - Zero-Permission Native Fallbacks (.ics & Share Sheet)
    
    
    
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
