import CoreText
import UIKit

/// The fonts a description names, and the characters its glyphs stand for.
extension DrawnText {
  /// The weights of the system font, as the number its name carries for each, and the weight UIKit calls it.
  static let weights: [(number: CGFloat, weight: UIFont.Weight)] = [
    (30, .ultraLight), (100, .thin), (274, .light), (400, .regular), (510, .medium),
    (590, .semibold), (700, .bold), (860, .heavy), (1000, .black),
  ]

  /// The words a font's name says its weight with, when it carries no number.
  static let weightWords: [(word: String, weight: UIFont.Weight)] = [
    ("Ultralight", .ultraLight), ("Thin", .thin), ("Light", .light), ("Medium", .medium),
    ("Semibold", .semibold), ("Bold", .bold), ("Heavy", .heavy), ("Black", .black),
  ]

  /// The font a description names. The system font is named by a name of its own, which says its
  /// design and its weight, such as `.SFUI-Regular_wdth_opsz110000_GRAD_wght24E0000`: the weight is
  /// the number after `wght`, in 65,536ths. Another font of the system's is one it falls back to for a
  /// script the system font does not have. Any other name is the name an app asks for the font with.
  static func font(named name: String, size: CGFloat) -> UIFont? {
    guard name.hasPrefix(".") else { return UIFont(name: name, size: size) }
    guard name.hasPrefix(".SFUI") || name.hasPrefix(".SFNS") || name.hasPrefix(".NewYork") else {
      return fallback(named: name, size: size)
    }
    var weight = UIFont.Weight.regular
    if let range = name.range(of: "wght"),
      case let digits = name[range.upperBound...].prefix(while: \.isHexDigit), !digits.isEmpty,
      let fixed = Int(digits, radix: 16)
    {
      let number = CGFloat(fixed) / 65536
      weight = weights.min { abs($0.number - number) < abs($1.number - number) }?.weight ?? .regular
    } else if let style = name.split(separator: "-").dropFirst().first,
      let word = weightWords.first(where: { style.hasPrefix($0.word) })
    {
      weight = word.weight
    }
    var font = UIFont.systemFont(ofSize: size, weight: weight)
    let design: UIFontDescriptor.SystemDesign? =
      name.hasPrefix(".NewYork")
      ? .serif
      : name.contains("Mono") ? .monospaced : name.contains("Rounded") ? .rounded : nil
    if let design, let descriptor = font.fontDescriptor.withDesign(design) {
      font = UIFont(descriptor: descriptor, size: size)
    }
    if name.contains("Italic"),
      let descriptor = font.fontDescriptor.withSymbolicTraits(
        font.fontDescriptor.symbolicTraits.union(.traitItalic))
    {
      font = UIFont(descriptor: descriptor, size: size)
    }
    return font
  }

  /// A character of each script the SDK reads that the system font has no glyphs for. Core Text says
  /// which font iOS falls back to for it.
  static let fallbackSamples = ["中", "あ", "한", "😀"]

  /// The fonts iOS falls back to, by name.
  private static var fallbacks: [String: CTFont]?

  private static func fallback(named name: String, size: CGFloat) -> UIFont? {
    if fallbacks == nil {
      var found: [String: CTFont] = [:]
      let base = UIFont.systemFont(ofSize: 17) as CTFont
      for sample in fallbackSamples {
        let font = CTFontCreateForString(
          base, sample as CFString, CFRange(location: 0, length: sample.utf16.count))
        found[CTFontCopyPostScriptName(font) as String] = font
      }
      fallbacks = found
    }
    guard let font = fallbacks?[name] else { return nil }
    return CTFontCreateCopyWithAttributes(font, size, nil, nil) as UIFont
  }

  // MARK: Glyphs

  /// The character each glyph of a font stands for, where one character alone gives the glyph.
  private static var characters: [String: [CGGlyph: UniChar]] = [:]

  private static func characters(of font: CTFont, key: String) -> [CGGlyph: UniChar] {
    if let known = characters[key] { return known }
    // Every character that fits one unit of UTF-16. The halves of a pair are no characters.
    var units: [UniChar] = Array(0x20...0xD7FF) + Array(0xE000...0xFFFD)
    var glyphs = [CGGlyph](repeating: 0, count: units.count)
    CTFontGetGlyphsForCharacters(font, &units, &glyphs, units.count)
    var map: [CGGlyph: UniChar] = [:]
    // Where two characters give one glyph the first is kept: a space, and not a space that does not
    // break. A character that stands in for another is kept only when nothing else gives the glyph:
    // the letter mu and not the micro sign, the character for "day" and not the radical it is made of.
    for standsIn in [true, false] {
      for index in units.indices.reversed()
      where glyphs[index] != 0 && isStandIn(units[index]) == standsIn {
        map[glyphs[index]] = units[index]
      }
    }
    if characters.count > 64 { characters.removeAll() }
    characters[key] = map
    return map
  }

  /// The micro sign, the radicals of Chinese characters, and the characters kept for old encodings.
  static func isStandIn(_ unit: UniChar) -> Bool {
    unit == 0x00B5 || (0x2E80...0x2FDF).contains(unit) || (0xF900...0xFAFF).contains(unit)
  }

  /// The character a glyph's name stands for, and the glyph. A name is one of:
  /// - `uni0041` or `u1F600`, which says the character itself;
  /// - `gid208`, the number of the glyph in a font whose glyphs have no names;
  /// - a name of the font's own, such as `eacute` or `Pe.cyrl`.
  ///
  /// A name with an ending, such as `C.sc` for a small capital, that the font gives no character for is
  /// read without its ending.
  static func character(named name: String, in font: CTFont, key: String) -> (
    character: Unicode.Scalar, glyph: CGGlyph
  )? {
    let base =
      name.split(separator: ".", omittingEmptySubsequences: false).first.map(String.init) ?? name
    for prefix in ["uni", "u"] where base.hasPrefix(prefix) {
      let digits = base.dropFirst(prefix.count)
      let fits = prefix == "uni" ? digits.count == 4 : (4...6).contains(digits.count)
      if fits, digits.allSatisfy({ $0.isHexDigit && !$0.isLowercase }),
        let value = UInt32(digits, radix: 16), let scalar = Unicode.Scalar(value)
      {
        return (scalar, CTFontGetGlyphWithName(font, name as CFString))
      }
    }
    let map = characters(of: font, key: key)
    if name.hasPrefix("gid"), let number = UInt16(name.dropFirst(3)) {
      return map[number].flatMap { Unicode.Scalar($0) }.map { ($0, number) }
    }
    for candidate in name == base ? [name] : [name, base] where !candidate.isEmpty {
      let glyph = CTFontGetGlyphWithName(font, candidate as CFString)
      if glyph != 0, let unit = map[glyph], let scalar = Unicode.Scalar(unit) {
        return (scalar, candidate == name ? glyph : CTFontGetGlyphWithName(font, name as CFString))
      }
    }
    return nil
  }

  /// True for a character of a script whose glyphs are drawn one after the other, in the order of the
  /// text: Latin, Greek, Cyrillic, Armenian and Georgian, signs and symbols, Chinese, Japanese and
  /// Korean, and emoji. A script that is written from right to left, or that joins or reorders its
  /// letters, is not read: the order of its glyphs is not the order of its text.
  static func isRead(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.value {
    case 0x0020...0x007E, 0x00A0...0x02FF, 0x0370...0x058F, 0x10A0...0x10FF, 0x1E00...0x2BFF,
      0x2E80...0x9FFF, 0xAC00...0xD7AF, 0xF900...0xFAFF, 0xFF00...0xFFEF, 0x1F000...0x1FAFF,
      0x20000...0x3FFFF:
      return true
    default:
      return false
    }
  }
}
