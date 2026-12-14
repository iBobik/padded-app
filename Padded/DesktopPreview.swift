import CoreImage
import CryptoKit
import Foundation
import ImageIO

// Only a blurred thumbnail is persisted. It never enters the framebuffer,
// input, resolution negotiation or agent verification paths.
enum DesktopPreview {
    private static let context = CIContext()

    static func thumbnail(_ frame: CGImage) -> CGImage? {
        let scale = min(1, 64 / CGFloat(max(frame.width, frame.height)))
        let w = max(1, Int(CGFloat(frame.width) * scale))
        let h = max(1, Int(CGFloat(frame.height) * scale))
        guard let bitmap = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8,
                                     bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                     bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        bitmap.interpolationQuality = .medium
        bitmap.draw(frame, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let small = bitmap.makeImage() else { return nil }
        let input = CIImage(cgImage: small)
        return context.createCGImage(input.clampedToExtent().applyingGaussianBlur(sigma: 2), from: input.extent)
    }

    private static func file(_ account: String) -> URL {
        let hash = SHA256.hash(data: Data(account.utf8)).map { String(format: "%02x", $0) }.joined()
        return URL.cachesDirectory.appending(path: "Padded/Previews/\(hash).png")
    }

    static func load(_ account: String) -> CGImage? {
        guard let data = try? Data(contentsOf: file(account)), data.count <= 32768,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 64
        ] as CFDictionary)
    }

    static func save(_ image: CGImage, for account: String) throws {
        let url = file(account)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        let data = NSMutableData()
        guard let output = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(output, image, nil)
        guard CGImageDestinationFinalize(output) else { return }
        try (data as Data).write(to: url, options: .atomic)
    }

    static func remove(_ account: String) { try? FileManager.default.removeItem(at: file(account)) }
}
