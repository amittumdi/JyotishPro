import SwiftUI

struct ProfilesHomeView<Details: View>: View {
    @Binding var profiles: [BirthProfile]
    @Binding var selectedID: UUID
    let onAdd: () -> Void
    let onEdit: (BirthProfile) -> Void
    let onExport: (BirthProfile) -> Void
    @ViewBuilder var details: () -> Details
    @State private var showingDetails = false

    var body: some View {
        List {
            Section("Saved charts. Swipe for edit, PDF or delete.") {
                ForEach(profiles) { p in
                    Button { selectedID = p.id } label: {
                        HStack(spacing: 14) {
                            Text(String(p.name.prefix(1)).uppercased()).font(.title2.bold())
                                .frame(width: 44, height: 44).background(marigold, in: Circle()).foregroundColor(ink)
                            VStack(alignment: .leading) {
                                Text(p.name).font(.headline)
                                Text(p.city).font(.caption).opacity(0.7)
                            }
                            Spacer()
                            if p.id == selectedID { Image(systemName: "checkmark.circle.fill").foregroundColor(marigold) }
                        }.foregroundColor(ivory)
                    }
                    .swipeActions(allowsFullSwipe: false) {
                        if profiles.count > 1 {
                            Button("Delete", role: .destructive) {
                                profiles.removeAll { $0.id == p.id }
                                if selectedID == p.id, let first = profiles.first { selectedID = first.id }
                            }
                        }
                        Button("Edit") { onEdit(p) }.tint(.indigo)
                        Button("PDF") { onExport(p) }.tint(.teal)
                    }
                }.listRowBackground(panel)
            }
            Button("Add a chart", action: onAdd).tint(marigold).listRowBackground(panel)
            Button("PDF style and more") { showingDetails = true }.tint(marigold).listRowBackground(panel)
        }
        .scrollContentBackground(.hidden)
        .background(ink.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $showingDetails) {
            VStack(spacing: 0) {
                Button("Done") { showingDetails = false }.padding()
                details()
            }
        }
    }
}
