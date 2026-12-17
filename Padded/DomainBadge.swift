import SwiftUI

struct DomainColor: Equatable {
    var hue = 0.60
    var saturation = 0.82
    var brightness = 0.68
    // Choose the higher WCAG contrast against an opaque sRGB background.
    var light: Bool {
        guard let c = NSColor(color).usingColorSpace(.sRGB) else { return false }
        func linear(_ x: CGFloat) -> CGFloat { x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
        let luminance = 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent)
        return (luminance + 0.05) * (luminance + 0.05) >= 0.0525
    }
    static let blue = DomainColor()
    var color: Color { Color(hue: hue, saturation: saturation, brightness: brightness) }
    var stored: String { "\(hue):\(saturation):\(brightness):\(light ? 1 : 0)" }

    init() {}
    init(stored: String) {
        let legacy = ["Modrá": 0.60, "Tyrkysová": 0.49, "Zelená": 0.37, "Jantarová": 0.09,
                      "Červená": 0.0, "Růžová": 0.92, "Fialová": 0.76]
        if let value = legacy[stored] { hue = value; return }
        if stored == "Žlutá" { hue = 0.14; saturation = 0.80; brightness = 1; return }
        if stored == "Zelená" { hue = 0.34; saturation = 0.75; brightness = 0.78; return }
        if stored == "Grafitová" { saturation = 0; brightness = 0.35; return }
        let parts = stored.components(separatedBy: ":")
        let values = parts.compactMap(Double.init)
        guard parts.count == 4, values.count == 4, values.allSatisfy({ (0...1).contains($0) }) else { return }
        hue = values[0]; saturation = values[1]; brightness = values[2]
    }

    init(_ selection: Color) {
        guard let rgb = NSColor(selection).usingColorSpace(.sRGB) else { return }
        hue = min(1, max(0, rgb.hueComponent))
        saturation = min(1, max(0, rgb.saturationComponent))
        brightness = min(1, max(0, rgb.brightnessComponent))
    }
}

struct DomainPalette: View {
    @Binding var tint: DomainColor
    let name: String

    private let presets = ["Červená", "Jantarová", "Žlutá", "Zelená", "Tyrkysová", "Modrá", "Fialová", "Růžová", "Grafitová"]

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Barva domény").font(.headline)
                Spacer()
                DomainBadge(name: name.isEmpty ? "Aa" : name, tint: tint, height: 32)
            }
            HStack(spacing: 10) {
                ForEach(presets, id: \.self) { label in
                    let swatch = DomainColor(stored: label)
                    Button { tint = swatch } label: {
                        Circle().fill(swatch.color).frame(width: 24, height: 24)
                            .overlay {
                                if tint == swatch {
                                    Image(systemName: "checkmark").font(.caption.bold())
                                        .foregroundStyle(swatch.light ? .black : .white)
                                }
                            }
                    }.buttonStyle(.plain).accessibilityLabel(label).help(label)
                }
                Spacer()
                ColorPicker("Vlastní", selection: Binding(get: { tint.color }, set: { tint = DomainColor($0) }),
                            supportsOpacity: false)
            }
        }
    }
}

struct DomainBadge: View {
    let name: String
    let tint: DomainColor
    var height: CGFloat = 26
    var overlap: CGFloat = 0
    var fullName = false

    var title: String { String(name.prefix(1)).uppercased() + name.dropFirst() }

    var body: some View {
        Group {
            if fullName {
                Text(name).lineLimit(1).padding(.horizontal, 12)
            } else {
                Text(title).lineLimit(1).fixedSize()
                    .frame(width: 26, alignment: .leading)
                    .clipped()
                    .mask(LinearGradient(stops: [.init(color: .white, location: 0.62),
                                                 .init(color: .clear, location: 1)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: 36)
            }
        }
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(tint.light ? Color.black : Color.white)
            .frame(height: height)
            .padding(.leading, overlap)
            .background(tint.color, in: UnevenRoundedRectangle(
                bottomLeadingRadius: overlap > 0 ? 0 : 9, bottomTrailingRadius: 9))
            .accessibilityLabel(name)
    }
}
