import XCTest

@testable import RRMobileRecord

/// What counts as the language of the keyboard (feature spec 017, rules 27 to 29).
final class KeyboardLanguageTests: XCTestCase {
  func testALanguageTagIsTheLanguage() {
    for tag in ["ar", "fr-FR", "en-US", "zh-Hans", "fil", "es-419"] {
      XCTAssertEqual(KeyboardLanguage.next(after: "de-DE", mode: tag), tag)
    }
  }

  func testAnythingElseIsNoLanguage() {
    for name in ["", "my keyboard", "en_US", "en-", "-en", "français"] {
      XCTAssertNil(KeyboardLanguage.next(after: "de-DE", mode: name), name)
    }
    XCTAssertNil(KeyboardLanguage.next(after: "de-DE", mode: nil))
  }

  func testTheEmojiPageAndDictationKeepTheLanguageBeforeThem() {
    for name in ["emoji", "dictation"] {
      XCTAssertEqual(KeyboardLanguage.next(after: "ar", mode: name), "ar")
      XCTAssertNil(KeyboardLanguage.next(after: nil, mode: name))
    }
  }
}
