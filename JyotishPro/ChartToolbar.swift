import SwiftUI

/// Settings and the Sky map or Worksheet button. It owns Expert mode, so only this bar redraws on a switch.
struct ChartToolbar: View {
    let chart: ComputedChart
    @Binding var trueNode: Bool
    @AppStorage("expertMode") private var expertMode = false
    @State private var showingGuide = false
    @State private var showingExtra = false

    var body: some View {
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
        .sheet(isPresented: $showingExtra) {
            if expertMode { WorksheetView(chart: chart) } else { CosmicMapView(chart: chart) }
        }
        .sheet(isPresented: $showingGuide) { LearnGuideView(chart: chart) }
    }
}
