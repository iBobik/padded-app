import Foundation

enum ResolutionStatus {
    case sending, sent, matched, selected, failed

    init(_ result: ResizeAttempt) {
        switch result {
        case .sent: self = .sent
        case .matched: self = .matched
        case .selected: self = .selected
        case .notReady, .failed: self = .failed
        }
    }

    var configured: Bool { self == .sent || self == .matched || self == .selected }
}

extension WindowResolution {
    // A ready frame can have an optional user-facing warning.
    enum Decision { case wait, ready(String?) }

    func decision(frame: CGSize, points: CGSize?, status: ResolutionStatus?, expired: Bool) -> Decision {
        let w = Int(frame.width), h = Int(frame.height)
        switch presentation(width: w, height: h, failed: status == .failed, expired: expired, points: points) {
        case .wait: return .wait
        case .match: return .ready(limited ? "Limit přenosu: \(w) × \(h) px." : nil)
        case .fallback:
            if let points, !matchesPoints(points) {
                return .ready("Požadováno \(width) × \(height) bodů, server hlásí \(Int(points.width)) × \(Int(points.height)) bodů.")
            }
            return .ready("Požadováno \(pixelWidth) × \(pixelHeight) px, přijato \(w) × \(h) px.")
        }
    }
}
