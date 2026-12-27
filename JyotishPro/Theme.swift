import SwiftUI

let ink = Color(red: 0.055, green: 0.063, blue: 0.19)
let panel = Color(red: 0.11, green: 0.12, blue: 0.29)
let ivory = Color(red: 0.96, green: 0.94, blue: 0.88)
let marigold = Color(red: 1.0, green: 0.70, blue: 0.24)
let sindoor = Color(red: 0.95, green: 0.33, blue: 0.29)

extension View {
    /// The shared card look.
    func nightCard() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(panel, in: RoundedRectangle(cornerRadius: 20))
    }

    /// The shared screen background, text colour and accent.
    func nightScreen() -> some View {
        foregroundColor(ivory)
            .tint(marigold)
            .background(ink.ignoresSafeArea())
            .environment(\.colorScheme, .dark)
            .fontDesign(.rounded)
    }
}
