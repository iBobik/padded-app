import Foundation

enum DisplayProfile: String, CaseIterable {
    case native, standard, double

    var title: String {
        switch self {
        case .native: "Podle displeje"
        case .standard: "Úsporný · 1×"
        case .double: "HiDPI · 2×"
        }
    }

    func scale(backing: CGFloat, fullscreen: Bool) -> CGFloat {
        guard fullscreen else { return backing }
        switch self {
        case .native: return backing
        case .standard: return 1
        case .double: return 2
        }
    }
}

struct WindowResolution: Equatable {
    let width, height, pixelWidth, pixelHeight: Int32
    let limited: Bool
    enum Presentation { case wait, match, fallback }

    func matchesPoints(_ points: CGSize) -> Bool {
        points.width == CGFloat(width) && points.height == CGFloat(height)
    }

    func presentation(width: Int, height: Int, failed: Bool, expired: Bool, points: CGSize? = nil) -> Presentation {
        if width == pixelWidth && height == pixelHeight && (points.map(matchesPoints) ?? true) { return .match }
        return failed || expired ? .fallback : .wait
    }

    // Keep these in sync with the C bridge's framebuffer and resize limits.
    private static let maxDimension = 8192
    private static let maxPixels = 16_777_216

    static func supportsPixels(width: Int, height: Int) -> Bool {
        (1...maxDimension).contains(width) && (1...maxDimension).contains(height)
            && width * height <= maxPixels
    }

    init?(size: CGSize, scale: CGFloat) {
        let logicalWidth = size.width.rounded()
        let logicalHeight = size.height.rounded()
        guard size.width >= 1, size.height >= 1, scale.isFinite, scale >= 1,
              logicalWidth <= CGFloat(Self.maxDimension), logicalHeight <= CGFloat(Self.maxDimension),
              Self.supportsPixels(width: Int(logicalWidth), height: Int(logicalHeight)) else { return nil }
        width = Int32(logicalWidth)
        height = Int32(logicalHeight)

        let maxDimension = CGFloat(Self.maxDimension)
        let boundedScale = min(scale, maxDimension / size.width, maxDimension / size.height,
                                (CGFloat(Self.maxPixels) / (size.width * size.height)).squareRoot())
        limited = boundedScale < scale
        let preferredWidth = max(Int(width), Int((size.width * boundedScale).rounded()))
        let preferredHeight = max(Int(height), Int((size.height * boundedScale).rounded()))
        if Self.supportsPixels(width: preferredWidth, height: preferredHeight) {
            pixelWidth = Int32(preferredWidth)
            pixelHeight = Int32(preferredHeight)
        } else {
            // Rounding up can push a fitted size back over the pixel budget.
            let fittedWidth = max(Int(width), Int((size.width * boundedScale).rounded(.down)))
            let fittedHeight = max(Int(height), Int((size.height * boundedScale).rounded(.down)))
            let fits = Self.supportsPixels(width: fittedWidth, height: fittedHeight)
            pixelWidth = fits ? Int32(fittedWidth) : width
            pixelHeight = fits ? Int32(fittedHeight) : height
        }
    }
}

// One recovery per target. Once the display was configured, refresh only
// the pixels: resending VirtualDisplay can race a pending display change.
struct DisplayRecovery {
    enum Action { case configure, refresh }
    private var target: WindowResolution?
    private var since: ContinuousClock.Instant?
    private var missing = false
    private(set) var attempted = false

    mutating func action(target: WindowResolution?, sent: Bool, frame: CGSize?,
                         now: ContinuousClock.Instant = .now) -> Action? {
        if self.target != target {
            self = Self()
            self.target = target
        }
        guard let target, !attempted else { return nil }
        if let frame, !sent || !target.isCombined(frame) {
            since = nil
            return nil
        }
        if since == nil || missing != (frame == nil) {
            since = now
            missing = frame == nil
        }
        guard let since, since.duration(to: now) >= (missing ? .seconds(5) : .seconds(2)) else { return nil }
        attempted = true
        return sent ? .refresh : .configure
    }
}

extension WindowResolution {
    func isCombined(_ frame: CGSize) -> Bool {
        let panel = CGFloat(pixelWidth)
        return frame.height == CGFloat(pixelHeight) && frame.width >= 2 * panel &&
            frame.width.truncatingRemainder(dividingBy: panel) == 0
    }
}

// Count completed framebuffer changes, not panel refreshes. An unchanged
// desktop can legitimately have zero updates in a measurement interval.
struct FrameActivity {
    private var start: Duration?
    private var count = 0
    private(set) var updatesPerSecond: Int?
    private(set) var firstFrame: Duration?

    mutating func record(frame: Bool, elapsed: Duration) {
        if frame && firstFrame == nil { firstFrame = elapsed }
        guard let firstFrame else { return }
        let duration = elapsed - (start ?? firstFrame)
        if frame { count += 1 }
        guard duration >= .seconds(1) else { return }
        let seconds = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        updatesPerSecond = Int((Double(count) / seconds).rounded())
        count = 0
        start = elapsed
    }
}

enum ResizeAttempt {
    case sent, matched, selected, notReady, failed

    @MainActor
    static func sendWithRetry(
        delay: Duration = .milliseconds(500),
        send: () async -> Self?
    ) async -> Self? {
        guard !Task.isCancelled, let result = await send(), !Task.isCancelled else { return nil }
        guard result == .notReady else { return result }
        do { try await Task.sleep(for: delay) } catch { return nil }
        guard !Task.isCancelled, let retried = await send(), !Task.isCancelled else { return nil }
        return retried == .notReady ? .failed : retried
    }
}
