import Foundation

struct WindowResolution: Equatable {
    let width, height, pixelWidth, pixelHeight: Int32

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

enum ResizeAttempt {
    case sent, notReady, failed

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
