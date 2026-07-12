import AppKit
import Foundation

/// Decodes slide media into images with a session cache, so embedded
/// base64 payloads are not re-decoded on every render.
enum PandaImageLoader {
    private static let cache: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 64
        return cache
    }()

    static func image(from media: SlideMedia) -> NSImage? {
        let key = cacheKey(for: media) as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }
        guard let image = decode(media) else {
            return nil
        }
        cache.setObject(image, forKey: key)
        return image
    }

    private static func cacheKey(for media: SlideMedia) -> String {
        // Name plus payload length and edges identifies media without
        // hashing multi-megabyte data URLs on every lookup.
        "\(media.name)|\(media.dataUrl.count)|\(media.dataUrl.prefix(48))|\(media.dataUrl.suffix(48))"
    }

    private static func decode(_ media: SlideMedia) -> NSImage? {
        if media.dataUrl.hasPrefix("data:") {
            guard let commaIndex = media.dataUrl.firstIndex(of: ",") else {
                return nil
            }
            let base64 = String(media.dataUrl[media.dataUrl.index(after: commaIndex)...])
            guard let data = Data(base64Encoded: base64) else {
                return nil
            }
            return NSImage(data: data)
        }

        if let url = URL(string: media.dataUrl), url.isFileURL {
            return NSImage(contentsOf: url)
        }

        return NSImage(contentsOfFile: media.dataUrl)
    }
}
