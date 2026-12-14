import SwiftUI

enum DomainColor: String, CaseIterable {
    case blue = "Modrá", teal = "Tyrkysová", green = "Zelená", amber = "Jantarová"
    case red = "Červená", pink = "Růžová", purple = "Fialová", graphite = "Grafitová"

    var color: Color {
        switch self {
        case .blue: Color(red: 0.06, green: 0.21, blue: 0.45)
        case .teal: Color(red: 0.01, green: 0.32, blue: 0.34)
        case .green: Color(red: 0.09, green: 0.31, blue: 0.18)
        case .amber: Color(red: 0.44, green: 0.24, blue: 0.04)
        case .red: Color(red: 0.46, green: 0.10, blue: 0.09)
        case .pink: Color(red: 0.43, green: 0.08, blue: 0.26)
        case .purple: Color(red: 0.27, green: 0.13, blue: 0.46)
        case .graphite: Color(white: 0.18)
        }
    }
}

struct DomainBadge: View {
    let name: String
    let tint: DomainColor
    var connected: Bool?
    var height: CGFloat = 26

    var body: some View {
        Text(String(name.prefix(2)).uppercased())
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(.white)
            .frame(width: 36, height: height)
            .background(tint.color, in: UnevenRoundedRectangle(bottomLeadingRadius: 9, bottomTrailingRadius: 9))
            .overlay(alignment: .topTrailing) {
                if let connected {
                    Circle().fill(connected ? Color.green : Color.orange)
                        .frame(width: 6, height: 6).padding(2)
                }
            }
            .accessibilityLabel(name)
    }
}
