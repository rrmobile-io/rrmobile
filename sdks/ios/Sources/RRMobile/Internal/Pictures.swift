import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Makes the PNG of a small one-color picture (specs/features/005-small-one-color-pictures.md), and
/// the path data of a shape. Used on the main thread only.
final class Pictures {
    /// The longest `data:` URL, and the longest path data of one drawing, that is recorded.
    static let longest = 10_000

    /// Each entry holds its picture, so that the picture's identity is not given to another one while
    /// the entry is kept.
    private var cache: [Key: (image: CGImage, url: String?)] = [:]

    private struct Key: Hashable {
        let image: ObjectIdentifier
        let tint: String
        let limit: Int
    }

    /// The picture as a PNG `data:` URL: its transparency filled with the tint. Nil when it cannot be made
    /// or is longer than the format allows. A picture is made once and kept while it stays the same.
    func dataURL(mask: CGImage, tint: CGColor, tintHex: String, maxPixels: Int) -> String? {
        let key = Key(image: ObjectIdentifier(mask), tint: tintHex, limit: maxPixels)
        if let known = cache[key] { return known.url }
        if cache.count > 400 { cache.removeAll() }
        let url = Pictures.png(mask: mask, tint: tint, maxPixels: maxPixels).flatMap { data -> String? in
            let text = "data:image/png;base64," + data.base64EncodedString()
            return text.count <= Pictures.longest ? text : nil
        }
        cache[key] = (mask, url)
        return url
    }

    static func png(mask: CGImage, tint: CGColor, maxPixels: Int) -> Data? {
        guard mask.width > 0, mask.height > 0, maxPixels > 0 else { return nil }
        let scale = min(1, CGFloat(maxPixels) / CGFloat(max(mask.width, mask.height)))
        let width = max(1, Int((CGFloat(mask.width) * scale).rounded()))
        let height = max(1, Int((CGFloat(mask.height) * scale).rounded()))
        let rect = CGRect(x: 0, y: 0, width: width, height: height)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return nil }
        context.interpolationQuality = .high
        if mask.isMask {
            context.setFillColor(tint)
            context.draw(mask, in: rect)
        } else {
            context.draw(mask, in: rect)
            context.setBlendMode(.sourceIn)
            context.setFillColor(tint)
            context.fill(rect)
        }
        guard let image = context.makeImage() else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }

    /// Path data as SVG writes it, with numbers rounded to two decimal places. Nil when it is longer than
    /// the format allows for one drawing.
    static func pathData(_ path: CGPath) -> String? {
        var out = ""
        var tooLong = false
        func number(_ value: CGFloat) -> String {
            let rounded = (Double(value) * 100).rounded() / 100
            if rounded == rounded.rounded(), abs(rounded) < 1e9 { return String(Int(rounded)) }
            return String(rounded)
        }
        func point(_ point: CGPoint) -> String { number(point.x) + " " + number(point.y) }
        path.applyWithBlock { element in
            guard !tooLong else { return }
            let points = element.pointee.points
            switch element.pointee.type {
            case .moveToPoint: out += "M" + point(points[0])
            case .addLineToPoint: out += "L" + point(points[0])
            case .addQuadCurveToPoint: out += "Q" + point(points[0]) + " " + point(points[1])
            case .addCurveToPoint: out += "C" + point(points[0]) + " " + point(points[1]) + " " + point(points[2])
            case .closeSubpath: out += "Z"
            @unknown default: break
            }
            if out.utf8.count > Pictures.longest { tooLong = true }
        }
        return tooLong || out.isEmpty ? nil : out
    }
}
