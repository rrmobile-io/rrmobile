import UIKit

extension TextReader {
  /// The texts that were laid out last, so that a text that stays on the screen is laid out once.
  /// Used on the main thread only.
  final class Cache {
    private struct Key: Hashable {
      let string: NSAttributedString
      let width: Int
      let height: Int
      let lineLimit: Int?
      let fit: Fit
    }

    /// The option `maxDrawingLength`: an icon with more path data than this keeps its letters.
    private let longestDrawing: Int

    init(longestDrawing: Int) { self.longestDrawing = longestDrawing }

    private var entries: [Key: Shown] = [:]
    private let limit = 512

    private struct ScaleKey: Hashable {
      let string: NSAttributedString
      let width: Int
      let height: Int
      let lineLimit: Int?
      let leastSize: Int
    }

    private var scales: [ScaleKey: CGFloat?] = [:]

    /// `TextReader.fittingScale`, found once for a text that stays on the screen.
    func fittingScale(
      _ string: NSAttributedString, size: CGSize, lineLimit: Int?, leastSize: CGFloat
    ) -> CGFloat? {
      guard size.width.isFinite, size.height.isFinite, leastSize.isFinite else { return nil }
      let tenths = { (value: CGFloat) in Int((value * 10).rounded()) }
      let key = ScaleKey(
        string: string, width: tenths(size.width), height: tenths(size.height),
        lineLimit: lineLimit, leastSize: tenths(leastSize))
      if let found = scales[key] { return found }
      let scale = TextReader.fittingScale(
        string, size: size, lineLimit: lineLimit, leastSize: leastSize)
      if scales.count >= limit { scales.removeAll(keepingCapacity: true) }
      scales[
        ScaleKey(
          string: NSAttributedString(attributedString: string), width: key.width,
          height: key.height, lineLimit: lineLimit, leastSize: key.leastSize)] = scale
      return scale
    }

    private struct GlyphsKey: Hashable {
      let string: NSAttributedString
      let width: Int
      let height: Int
      let side: String?
      let middle: Bool
      let clipped: Bool
      /// A color with a light and a dark value is read in the appearance of the moment.
      let appearance: Int
    }

    private var drawings: [GlyphsKey: Glyphs?] = [:]

    /// `TextReader.glyphs`, made once for an icon that stays on the screen.
    func glyphs(
      of string: NSAttributedString, in size: CGSize, side: String?, middle: Bool, clipped: Bool
    ) -> Glyphs? {
      guard size.width.isFinite, size.height.isFinite else { return nil }
      let tenths = { (value: CGFloat) in Int((value * 10).rounded()) }
      let appearance = UITraitCollection.current.userInterfaceStyle.rawValue
      let key = GlyphsKey(
        string: string, width: tenths(size.width), height: tenths(size.height), side: side,
        middle: middle, clipped: clipped, appearance: appearance)
      if let found = drawings[key] { return found }
      let made = TextReader.glyphs(
        of: string, in: size, side: side, middle: middle, clipped: clipped,
        longest: longestDrawing)
      if drawings.count >= limit { drawings.removeAll(keepingCapacity: true) }
      drawings[
        GlyphsKey(
          string: NSAttributedString(attributedString: string), width: key.width,
          height: key.height, side: side, middle: middle, clipped: clipped, appearance: appearance)] =
        made
      return made
    }

    func shown(
      _ string: NSAttributedString, width: CGFloat, height: CGFloat, lineLimit: Int?, fit: Fit
    ) -> Shown {
      guard width.isFinite, height.isFinite else {
        return TextReader.shown(
          string, width: width, height: height, lineLimit: lineLimit, fit: fit)
      }
      let tenths = { (value: CGFloat) in Int((value * 10).rounded()) }
      let key = Key(
        string: string, width: tenths(width), height: tenths(height), lineLimit: lineLimit, fit: fit
      )
      if let found = entries[key] { return found }
      let shown = TextReader.shown(
        string, width: width, height: height, lineLimit: lineLimit, fit: fit)
      if entries.count >= limit { entries.removeAll(keepingCapacity: true) }
      // The string may be one that its owner changes later. The key is a copy that does not change.
      entries[
        Key(
          string: NSAttributedString(attributedString: string), width: key.width,
          height: key.height, lineLimit: lineLimit, fit: fit)] = shown
      return shown
    }
  }
}
