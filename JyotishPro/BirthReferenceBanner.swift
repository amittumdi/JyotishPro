//
//  BirthReferenceBanner.swift
//  JyotishPro
//
//  Created by Amit Tumdi on 07.12.26.
// asa ds
// asaa/
// as 
import SwiftUI

struct BirthReferenceBanner: View {
    let profile: BirthProfile

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        formatter.timeZone = TimeZone(identifier: profile.timeZoneIdentifier) ?? .current
        return formatter.string(from: profile.birthDate)
    }

    private var formattedTimeAndZone: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "hh:mm a zzz"
        formatter.timeZone = TimeZone(identifier: profile.timeZoneIdentifier) ?? .current
        return formatter.string(from: profile.birthDate)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Label(formattedDate, systemImage: "calendar")
                Text("•")
                Label(formattedTimeAndZone, systemImage: "clock")
            }
            .font(.caption)
            .foregroundColor(.secondary)

            HStack(spacing: 6) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundColor(.amberGold)
                Text("\(profile.city) (\(String(format: "%.4f°N, %.4f°E", profile.latitude, profile.longitude)))")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.top, 4)
    }
}
