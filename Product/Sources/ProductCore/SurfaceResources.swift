import Foundation
import CoreGraphics

private final class WeakSurfaceFrame {
    weak var value: SurfaceFrame?
    init(_ value: SurfaceFrame) { self.value = value }
}

// Owns resource invalidation, not NSView/WindowServer state. No MainActor work
// is necessary to retire backing access. Each connection gets a fresh capsule.
final class SurfaceResources: @unchecked Sendable {
    private let lock = NSLock()
    private var revoked = false
    private var frames: [WeakSurfaceFrame] = []
    private var inputJobs: [UInt64: Task<Void, Never>] = [:]
    func registerInput(_ job: Task<Void, Never>, sequence: UInt64) {
        lock.lock()
        guard !revoked else { lock.unlock(); job.cancel(); return }
        precondition(inputJobs.count < 64)
        inputJobs[sequence] = job
        lock.unlock()
    }
    func finishInput(_ sequence: UInt64) {
        lock.lock(); inputJobs[sequence] = nil; lock.unlock()
    }
    func attach(_ frame: SurfaceFrame) {
        lock.lock()
        frames.removeAll { $0.value == nil }
        guard !revoked else { lock.unlock(); frame.invalidate(); return }
        frames.append(WeakSurfaceFrame(frame))
        precondition(frames.count <= 2)
        lock.unlock()
    }
    func revoke() {
        lock.lock(); revoked = true
        let retained = frames.compactMap(\.value); frames = []
        let jobs = Array(inputJobs.values); inputJobs = [:]
        lock.unlock()
        jobs.forEach { $0.cancel() }
        retained.forEach { $0.invalidate() }
    }
    deinit { revoke() }
}

private final class PixelProviderOwner {
    var pixels: OwnedFrame?
    let permit: WorkPermit
    init(_ pixels: OwnedFrame, permit: WorkPermit) {
        self.pixels = pixels; self.permit = permit
    }
    deinit {
        pixels = nil
        permit.release() // last, after actual owned storage has been dropped
    }
}

// No image/provider data getter is invoked (that would materialize another
// raster). The direct provider borrows exactly the credited immutable pointer;
// CGImage must retain that same provider. Opaque framework objects/caches and
// the AppKit drawing destination are measured process/platform overhead, not
// an asserted two-raster payload allowance. Explicit owned conversion/output
// buffers, when used, still require their own workspace admission.
enum RendererOwnership {
    private static let lock = NSLock()
    private static var shared: UInt64 = 0, released: UInt64 = 0, mismatches: UInt64 = 0
    static func sharedProvider() { lock.lock(); shared += 1; lock.unlock() }
    static func release(pointer: UnsafeRawPointer, count: Int, owner: OwnedFrame) {
        lock.lock(); released += 1
        if pointer != UnsafeRawPointer(owner.storage.pointer) || count != owner.storage.count { mismatches += 1 }
        lock.unlock()
    }
    static var snapshot: (shared: UInt64, released: UInt64, mismatches: UInt64) {
        lock.lock(); defer { lock.unlock() }; return (shared, released, mismatches)
    }
}
// This is the only renderer handoff. Neither Data nor CGImage is returned.
// Its backing, provider and image are retired together under a local lock.
// An already-running synchronous draw linearizes before revocation; no async
// callback, arbitrary borrower or MainActor await is executed under this lock.
public final class SurfaceFrame: @unchecked Sendable {
    public let width: Int, height: Int, stride: Int
    private let lock = NSLock()
    private var image: CGImage?
    private var owner: PixelProviderOwner?
    init(_ pixels: OwnedFrame, permit: WorkPermit, resources: SurfaceResources) throws {
        width = pixels.width; height = pixels.height; stride = pixels.stride
        let retained = PixelProviderOwner(pixels, permit: permit)
        let info = Unmanaged.passRetained(retained).toOpaque()
        guard let provider = CGDataProvider(dataInfo: info, data: pixels.storage.pointer, size: pixels.storage.count,
                                           releaseData: { info, pointer, count in
            if let info {
                let reference = Unmanaged<PixelProviderOwner>.fromOpaque(info)
                if let pixels = reference.takeUnretainedValue().pixels {
                    RendererOwnership.release(pointer: pointer, count: count, owner: pixels)
                }
                reference.release()
            }
        }) else {
            Unmanaged<PixelProviderOwner>.fromOpaque(info).release()
            throw ProductError.invalidFrame
        }
        guard let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: stride, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue |
                                                         CGBitmapInfo.byteOrder32Little.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else {
            throw ProductError.invalidFrame
        }
        guard image.dataProvider === provider else { throw ProductError.invalidFrame }
        RendererOwnership.sharedProvider()
        self.image = image; owner = retained
        resources.attach(self)
    }
    func invalidate() {
        lock.lock(); image = nil; owner = nil; lock.unlock()
    }
    public var hasBacking: Bool {
        lock.lock(); defer { lock.unlock() }; return image != nil && owner != nil
    }
    @discardableResult public func draw(in context: CGContext, rect: CGRect) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let image else { return false }
        context.draw(image, in: rect)
        return true
    }
    // Byte comparison is used by the synthetic own-view assertion; it neither
    // exports backing nor authorizes capture or a remote surface.
    public func matches(_ pixels: OwnedFrame) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let actual = owner?.pixels else { return false }
        return actual == pixels
    }
    deinit { invalidate() }
}
