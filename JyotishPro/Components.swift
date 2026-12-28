import SwiftUI
import MapKit
import EventKit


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

extension View {
}

// MARK: - Shared Precision UI Components

// MARK: - Selectable Planetary Aspects & Benefits

enum ChartPrecisionAnalyzer {
    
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
    
}

enum ChartOverlayMode: String, CaseIterable, Identifiable {
    case overlay = "Transit Overlay"
    case natalOnly = "Natal Only"
    var id: String { rawValue }
}

// MARK: - North Indian Diamond Chart (With Optional Aspect Lines & Halos)

// MARK: - Tab 2: Multi-Level Vimshottari Dasha Explorer





// MARK: - Tab 3: Yearly Forecast (Varshikphal & 12-Month Breakdown)


// MARK: - Tab 4: Daily Gochar, Muhurtha, Planner & Multi-Method Switchboard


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
    
    @State private var ayanamsa: AyanamsaSystem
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
        _ayanamsa = State(initialValue: existingProfile?.ayanamsaSystem ?? .lahiri)
        self.houseMode = existingProfile?.houseSystemMode ?? .wholeSign
        self.onSave = onSave
    }
    
    var body: some View {
        let pickerTZ = TimeZone(identifier: timeZoneID) ?? .current
        let draftProfile = BirthProfile(
            id: profileID,
            name: name.isEmpty ? "New Profile" : name,
            birthDate: Date(timeIntervalSinceReferenceDate: (birthDate.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60),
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
                Section {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Rising").font(.caption).opacity(0.7)
                            Text(livePreview.lagna.name).font(.system(.title2, design: .serif).bold())
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text("Moon").font(.caption).opacity(0.7)
                            Text(livePreview.moonRashi.name).font(.system(.title2, design: .serif).bold())
                            Text(livePreview.birthStar).font(.caption)
                        }
                    }.foregroundColor(marigold)
                }.listRowBackground(panel)

                Section("Who and when") {
                    TextField("Full Name", text: $name)
                        .focused($focusedField, equals: .name)
                        .textContentType(.name)
                        .submitLabel(.next)
                        .onSubmit {
                            focusedField = .city
                        }
                    
                    Picker("Ayanamsa", selection: $ayanamsa) {
                        Text("Lahiri (AstroSage default)").tag(AyanamsaSystem.lahiri)
                        Text("True Chitrapaksha").tag(AyanamsaSystem.trueChitrapaksha)
                        Text("Raman").tag(AyanamsaSystem.raman)
                    }
                    DatePicker("Birth Date & Time", selection: $birthDate)
                        .environment(\.timeZone, pickerTZ)
                    
                    Text("Time zone: \(pickerTZ.identifier)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }.listRowBackground(panel)
                
                Section("Where") {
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
                }.listRowBackground(panel)
            }
            .scrollContentBackground(.hidden)
            .nightScreen()
            .task(id: "\(birthDate.timeIntervalSince1970) \(latitude) \(longitude) \(timeZoneID) \(ayanamsa)") {
                preview = VedicAstrologyEngine.calculateChart(for: draftProfile)
            }
            .navigationTitle(isEditing ? "Edit chart" : "New chart")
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

