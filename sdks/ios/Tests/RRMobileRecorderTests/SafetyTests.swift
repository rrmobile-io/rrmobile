import UIKit
import XCTest
@testable import RRMobileRecorder

/// Values an app can hand the SDK that must not stop the app (specs/principles.md).
@MainActor
final class SafetyTests: XCTestCase {
    func testAColorPartThatIsNoNumberDoesNotStopTheApp() {
        XCTAssertEqual(Colors.hex(red: .nan, green: 1, blue: 0, alpha: 1), "#00ff00")
        XCTAssertEqual(Colors.hex(red: 0, green: 0, blue: 0, alpha: .nan), "#00000000")
        XCTAssertEqual(Colors.hex(red: .infinity, green: -.infinity, blue: 2, alpha: 1), "#ff00ff")
    }

    func testAnIconSizeOutOfAllReasonDoesNotStopTheApp() throws {
        var options = RecordOptions()
        options.inlineIconSize = .max
        let reader = TreeReader(options: options, ids: IDStore(), pictures: Pictures())
        let view = UIImageView(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
        view.image = UIImage(systemName: "star.fill")
        let node = try XCTUnwrap(reader.view(view, at: .zero, context: .init(), collapse: false))
        XCTAssertEqual(node.type, .image)
    }

    func testAPictureIsKeptWhileItsEntryIs() throws {
        let pictures = Pictures()
        weak var freed: CGImage?
        var first: String?
        try autoreleasepool {
            let image = try XCTUnwrap(UIImage(systemName: "star.fill")?.cgImage?.copy())
            freed = image
            first = pictures.dataURL(mask: image, tint: UIColor.red.cgColor, tintHex: "#ff0000", maxPixels: 48)
        }
        XCTAssertNotNil(first)
        // Another picture can only get the first one's identity once the first one is gone.
        XCTAssertNotNil(freed, "the entry does not hold its picture")
    }

    func testTheLanguageIsInEveryMetaEventAndTheDeviceModelOnlyWithIncludePii() {
        func rrmobile(includePii: Bool) -> [String: JSONValue] {
            guard case .object(let data) = Meta.data(screenName: "home", size: CGSize(width: 390, height: 844), window: nil, includePii: includePii),
                  case .object(let inner)? = data["rrmobile"] else { return [:] }
            return inner
        }
        XCTAssertNotNil(rrmobile(includePii: false)["locale"])
        XCTAssertNil(rrmobile(includePii: false)["deviceModel"])
        XCTAssertNotNil(rrmobile(includePii: true)["locale"])
        XCTAssertNotNil(rrmobile(includePii: true)["deviceModel"])
    }
}
