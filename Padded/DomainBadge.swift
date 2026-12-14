import SwiftUI

struct DomainColor: Equatable {
    var hue = 0.60
    var saturation = 0.82
    var brightness = 0.68
    var light = false
    static let blue = DomainColor()
    var color: Color { Color(hue: hue, saturation: saturation, brightness: brightness) }
    var stored: String { "\(hue):\(saturation):\(brightness):\(light ? 1 : 0)" }

    init() {}
    init(stored: String) {
        let legacy = ["Modrá": 0.60, "Tyrkysová": 0.49, "Zelená": 0.37, "Jantarová": 0.09,
                      "Červená": 0.0, "Růžová": 0.92, "Fialová": 0.76]
        if let value = legacy[stored] { hue = value; return }
        if stored == "Grafitová" { saturation = 0; brightness = 0.35; return }
        let parts = stored.components(separatedBy: ":")
        let values = parts.compactMap(Double.init)
        guard parts.count == 4, values.count == 4, values.allSatisfy({ (0...1).contains($0) }) else { return }
        hue = values[0]; saturation = values[1]; brightness = values[2]; light = values[3] == 1
    }

    mutating func select(_ value: Double, light: Bool) {
        hue = min(1, max(0, value))
        if self.light != light {
            self.light = light
            saturation = light ? 0.44 : 0.82
            brightness = light ? 1 : 0.68
        }
    }
}

struct DomainPalette: View {
    @Binding var tint: DomainColor
    let name: String

    private func rainbow(light: Bool) -> some View {
        let title = light ? "Černé písmo" : "Bílé písmo"
        let colors = (0...12).map { index in
            Color(hue: Double(index) / 12, saturation: light ? 0.44 : 0.82, brightness: light ? 1 : 0.68)
        }
        return HStack {
            Text(title).frame(width: 100, alignment: .leading)
            GeometryReader { geo in
                LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                    .clipShape(Capsule())
                    .overlay(alignment: .leading) {
                        if tint.light == light {
                            Circle().strokeBorder(.white, lineWidth: 3).shadow(radius: 2)
                                .frame(width: 18, height: 18)
                                .offset(x: CGFloat(tint.hue) * (geo.size.width - 18))
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged {
                        tint.select($0.location.x / max(1, geo.size.width), light: light)
                    })
                    .accessibilityElement().accessibilityLabel(title)
                    .accessibilityAdjustableAction { direction in
                        tint.select(tint.hue + (direction == .increment ? 0.01 : -0.01), light: light)
                    }
            }.frame(height: 24)
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Barva domény").font(.headline)
                Spacer()
                DomainBadge(name: name.isEmpty ? "Aa" : name, tint: tint, height: 32)
            }
            rainbow(light: false)
            rainbow(light: true)
            Slider(value: $tint.saturation, in: 0...1) { Text("Sytost").frame(width: 100, alignment: .leading) }
            Slider(value: $tint.brightness, in: 0...1) { Text("Jas").frame(width: 100, alignment: .leading) }
        }
    }
}

struct DomainBadge: View {
    let name: String
    let tint: DomainColor
    var connected: Bool?
    var height: CGFloat = 26

    var initials: String { String(name.prefix(1)).uppercased() + String(name.dropFirst().prefix(1)) }

    var body: some View {
        Text(initials)
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(tint.light ? Color.black : Color.white)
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
