import UIKit
import XCTest

@testable import RRMobileRecord

final class PicturesTests: XCTestCase {
  func testPathData() {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: 0, y: 0))
    path.addLine(to: CGPoint(x: 10.126, y: 0.5))
    path.addQuadCurve(to: CGPoint(x: 20, y: 20), control: CGPoint(x: 15, y: 5))
    path.addCurve(
      to: CGPoint(x: 0, y: 20), control1: CGPoint(x: 15, y: 25), control2: CGPoint(x: 5, y: 25))
    path.closeSubpath()
    XCTAssertEqual(
      Pictures.pathData(path, longest: 10_000), "M0 0L10.13 0.5Q15 5 20 20C15 25 5 25 0 20Z")
  }

  func testAPathThatIsTooLongIsNotRecorded() {
    let path = CGMutablePath()
    path.move(to: .zero)
    for index in 0..<2000 {
      path.addLine(to: CGPoint(x: Double(index) * 1.11, y: Double(index) * 2.22))
    }
    XCTAssertNil(Pictures.pathData(path, longest: 10_000))
    XCTAssertNotNil(Pictures.pathData(path, longest: 1_000_000))
    XCTAssertNil(
      Pictures.pathData(
        CGPath(rect: CGRect(x: 0, y: 0, width: 1, height: 1), transform: nil), longest: 0))
  }

  /// A gray picture with transparency, as SwiftUI keeps a symbol.
  private func mask(side: Int) throws -> CGImage {
    let context = try XCTUnwrap(
      CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      ))
    context.setFillColor(gray: 0, alpha: 1)
    context.fillEllipse(in: CGRect(x: 0, y: 0, width: side, height: side))
    return try XCTUnwrap(context.makeImage())
  }

  func testAPictureIsDrawnInItsTint() throws {
    let data = try XCTUnwrap(
      Pictures.png(
        mask: mask(side: 48), tint: UIColor(red: 1, green: 0, blue: 0, alpha: 1).cgColor,
        maxPixels: 72))
    let image = try XCTUnwrap(UIImage(data: data)?.cgImage)
    XCTAssertEqual(image.width, 48)
    let pixels = try XCTUnwrap(
      CGContext(
        data: nil, width: 48, height: 48, bitsPerComponent: 8, bytesPerRow: 48 * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      ))
    pixels.draw(image, in: CGRect(x: 0, y: 0, width: 48, height: 48))
    let bytes = try XCTUnwrap(pixels.data).assumingMemoryBound(to: UInt8.self)
    let middle = (24 * 48 + 24) * 4
    XCTAssertEqual(
      [bytes[middle], bytes[middle + 1], bytes[middle + 2], bytes[middle + 3]], [255, 0, 0, 255])
    // The corner is outside the circle: nothing is drawn there.
    XCTAssertEqual(bytes[3], 0)
  }

  func testAPictureIsScaledDownAndNeverUp() throws {
    let big = try XCTUnwrap(
      Pictures.png(mask: mask(side: 144), tint: UIColor.black.cgColor, maxPixels: 72))
    XCTAssertEqual(UIImage(data: big)?.cgImage?.width, 72)
    let small = try XCTUnwrap(
      Pictures.png(mask: mask(side: 20), tint: UIColor.black.cgColor, maxPixels: 72))
    XCTAssertEqual(UIImage(data: small)?.cgImage?.width, 20)
  }

  func testADataURLIsMadeOnce() throws {
    let pictures = Pictures()
    let image = try mask(side: 30)
    let first = try XCTUnwrap(
      pictures.dataURL(
        mask: image, tint: UIColor.blue.cgColor, tintHex: "#0000ff", maxPixels: 72,
        longest: 10_000))
    XCTAssertTrue(first.hasPrefix("data:image/png;base64,"))
    XCTAssertLessThanOrEqual(first.count, 10_000)
    XCTAssertEqual(
      pictures.dataURL(
        mask: image, tint: UIColor.blue.cgColor, tintHex: "#0000ff", maxPixels: 72,
        longest: 10_000),
      first)
  }

  func testColors() {
    XCTAssertEqual(Colors.hex(UIColor(red: 1, green: 0.5, blue: 0, alpha: 1)), "#ff8000")
    XCTAssertEqual(Colors.hex(UIColor(white: 0, alpha: 0.5)), "#00000080")
    XCTAssertEqual(Colors.alpha(of: "#00000080"), 128)
    XCTAssertEqual(Colors.alpha(of: "#000000"), 255)
  }
}
