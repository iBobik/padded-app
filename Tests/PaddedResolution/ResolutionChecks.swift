import Foundation

@main
struct ResolutionChecks {
    @MainActor
    static func main() async {
        let standard = WindowResolution(size: CGSize(width: 960, height: 640), scale: 2)!
        precondition(DisplayProfile.standard.scale(backing: 2, fullscreen: true) == 1)
        precondition(DisplayProfile.standard.scale(backing: 2, fullscreen: false) == 2)
        precondition(DisplayProfile.native.scale(backing: 2, fullscreen: true) == 2)
        precondition(DisplayProfile.double.scale(backing: 1, fullscreen: true) == 2)
        precondition(standard.width == 960 && standard.height == 640)
        precondition(standard.pixelWidth == 1920 && standard.pixelHeight == 1280)
        precondition(standard.presentation(width: 960, height: 640, failed: false, expired: false) == .wait)
        precondition(standard.presentation(width: 1920, height: 1280, failed: false, expired: true) == .match)
        precondition(standard.presentation(width: 960, height: 640, failed: true, expired: false) == .fallback)
        precondition(standard.presentation(width: 960, height: 640, failed: false, expired: true) == .fallback)

        let exact = WindowResolution(size: CGSize(width: 2048, height: 2048), scale: 2)!
        precondition(exact.pixelWidth == 4096 && exact.pixelHeight == 4096)
        let over = WindowResolution(size: CGSize(width: 2048.5, height: 2048), scale: 2)!
        precondition(over.pixelWidth == 4096 && over.pixelHeight == 4096)
        let wide = WindowResolution(size: CGSize(width: 4500, height: 500), scale: 2)!
        precondition(wide.pixelWidth == 8192 && wide.pixelHeight == 910)
        let retina = WindowResolution(size: CGSize(width: 3008, height: 1692), scale: 2)!
        precondition(WindowResolution.supportsPixels(width: Int(retina.pixelWidth), height: Int(retina.pixelHeight)))
        precondition(retina.pixelWidth > retina.width && retina.pixelWidth < 6016)
        precondition(retina.limited && !standard.limited && !exact.limited)
        precondition(abs(CGFloat(retina.pixelWidth) / CGFloat(retina.pixelHeight) - 16.0 / 9) < 0.001)
        precondition(WindowResolution(size: CGSize(width: 4097, height: 4096), scale: 1) == nil)
        precondition(WindowResolution(size: CGSize(width: 8193, height: 100), scale: 1) == nil)
        precondition(WindowResolution(size: CGSize(width: CGFloat.nan, height: 100), scale: 1) == nil)
        precondition(WindowResolution(size: CGSize(width: 100, height: 100), scale: .infinity) == nil)

        var sends = 0
        let success = await ResizeAttempt.sendWithRetry(delay: .zero) {
            sends += 1
            return .sent
        }
        precondition(success == .sent && sends == 1)

        sends = 0
        let recovered = await ResizeAttempt.sendWithRetry(delay: .zero) {
            sends += 1
            return sends == 2 ? .sent : .notReady
        }
        precondition(recovered == .sent && sends == 2)

        sends = 0
        let unavailable = await ResizeAttempt.sendWithRetry(delay: .zero) {
            sends += 1
            return .notReady
        }
        precondition(unavailable == .failed && sends == 2)

        sends = 0
        let failed = await ResizeAttempt.sendWithRetry(delay: .zero) {
            sends += 1
            return .failed
        }
        precondition(failed == .failed && sends == 1)

        sends = 0
        let cancelled = await Task {
            await ResizeAttempt.sendWithRetry(delay: .zero) {
                sends += 1
                withUnsafeCurrentTask { $0?.cancel() }
                return .notReady
            }
        }.value
        precondition(cancelled == nil && sends == 1)
        print("PASS: resolution limits, proportional fallback, bounded retry and cancellation")
        var activity = FrameActivity()
        activity.record(frame: false, elapsed: .seconds(2))
        precondition(activity.firstFrame == nil && activity.updatesPerSecond == nil)
        activity.record(frame: true, elapsed: .seconds(3))
        activity.record(frame: true, elapsed: .milliseconds(3500))
        activity.record(frame: false, elapsed: .seconds(4))
        precondition(activity.firstFrame == .seconds(3) && activity.updatesPerSecond == 2)
        activity.record(frame: false, elapsed: .seconds(6))
        precondition(activity.updatesPerSecond == 0)
        print("PASS: connection-to-first-frame timing and completed updates, including an idle display")
    }
}
