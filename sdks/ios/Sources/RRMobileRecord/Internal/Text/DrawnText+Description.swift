import UIKit

/// What the description of a drawing says.
extension DrawnText {
  /// One part of a description: a list in round brackets, or a word, a text in quotes or a row of
  /// numbers in square brackets.
  indirect enum Part: Equatable {
    case list([Part])
    case word(String)

    var word: String? {
      if case .word(let word) = self { return word }
      return nil
    }

    var list: [Part]? {
      if case .list(let list) = self { return list }
      return nil
    }

    /// The first word of a list, which says what the list is.
    var name: String? { list?.first?.word }
  }

  /// The description as lists, or nil when it is not one list from its first character to its last.
  static func parts(of description: String) -> Part? {
    var at = description.unicodeScalars.makeIterator()
    var next = at.next()
    func skipSpace() {
      while let scalar = next, scalar.properties.isWhitespace { next = at.next() }
    }
    func until(_ end: Unicode.Scalar) -> String? {
      var out = String.UnicodeScalarView()
      next = at.next()
      while let scalar = next, scalar != end {
        out.append(scalar)
        next = at.next()
      }
      guard next == end else { return nil }
      next = at.next()
      return String(out)
    }
    func part(depth: Int) -> Part? {
      skipSpace()
      guard let scalar = next, depth < 32 else { return nil }
      switch scalar {
      case "(":
        next = at.next()
        var items: [Part] = []
        while true {
          skipSpace()
          guard let scalar = next else { return nil }
          if scalar == ")" {
            next = at.next()
            return .list(items)
          }
          guard let item = part(depth: depth + 1) else { return nil }
          items.append(item)
        }
      case ")":
        return nil
      case "\"":
        return until("\"").map(Part.word)
      case "[":
        return until("]").map(Part.word)
      default:
        var out = String.UnicodeScalarView()
        while let scalar = next, !scalar.properties.isWhitespace, scalar != "(", scalar != ")" {
          out.append(scalar)
          next = at.next()
        }
        return .word(String(out))
      }
    }
    guard let whole = part(depth: 0) else { return nil }
    skipSpace()
    return next == nil ? whole : nil
  }

  /// The numbers in a text such as `17 0; 0 -17; 0 16.3333` or `rgb(1, 1, 1)`, or nil when a word
  /// among them is not a number.
  static func numbers(in text: String) -> [CGFloat]? {
    var out: [CGFloat] = []
    for word in text.split(whereSeparator: { $0 == " " || $0 == ";" || $0 == "," }) {
      guard let number = Double(word), number.isFinite else { return nil }
      out.append(CGFloat(number))
    }
    return out
  }

  /// A row of glyphs in one font, as the description lists it.
  struct Run: Equatable {
    var font: String
    var size: CGFloat
    /// Where the first glyph starts, and the line it stands on.
    var x: CGFloat
    var baseline: CGFloat
    var glyphs: [String]
    /// Where each glyph starts, counted from `x` in points.
    var offsets: [CGFloat]
    var color: Tone
  }

  /// A line drawn under a text or through it.
  struct Stroke: Equatable {
    var from: CGFloat
    var to: CGFloat
    var y: CGFloat
  }

  /// A color as four numbers from 0 to 1.
  struct Tone: Hashable {
    var red: CGFloat
    var green: CGFloat
    var blue: CGFloat
    var alpha: CGFloat

    static let white = Tone(red: 1, green: 1, blue: 1, alpha: 1)

    var hex: String { Colors.hex(red: red, green: green, blue: blue, alpha: alpha) }
    var color: UIColor { UIColor(red: red, green: green, blue: blue, alpha: alpha) }
  }

  /// What a description draws, when it draws glyphs and lines under or through them and nothing else.
  static func drawn(_ description: String) -> (runs: [Run], strokes: [Stroke])? {
    guard description.utf8.count <= longest, let root = parts(of: description),
      let top = root.list, top.count == 2, top[0].word == "display-list",
      let layer = top[1].list, layer.count == 2, layer[0].word == "layer",
      let contents = layer[1].list, contents.first?.word == "contents"
    else { return nil }
    var runs: [Run] = []
    var strokes: [Stroke] = []
    for draw in contents.dropFirst() {
      guard let items = draw.list, items.first?.word == "draw" else { return nil }
      var values: [String: String] = [:]
      for item in items.dropFirst() {
        guard let pair = item.list, pair.count == 2, let key = pair[0].word,
          let value = pair[1].word,
          values.updateValue(value, forKey: key) == nil
        else { return nil }
      }
      // The glyphs or the line are placed by six numbers: a size, turned over, and a place.
      guard let matrix = values.removeValue(forKey: "CTM").flatMap(numbers), matrix.count == 6,
        matrix[0] > 0, matrix[1] == 0, matrix[2] == 0, matrix[3] == -matrix[0],
        let color = values.removeValue(forKey: "color").flatMap(tone)
      else { return nil }
      var shown = color
      if let alpha = values.removeValue(forKey: "alpha") {
        guard let number = numbers(in: alpha), number.count == 1 else { return nil }
        // Glyphs that are not drawn at all hold the place of an emoji, which is drawn as a picture.
        // They are recorded in the color of the text.
        if number[0] > 0 { shown.alpha *= number[0] }
      }
      if let path = values.removeValue(forKey: "stroked-path") {
        // A line from left to right: `0 18.8 m 45 18.8 l`.
        let words = path.split(separator: " ").map(String.init)
        guard words.count == 6, words[2] == "m", words[5] == "l", matrix[0] == 1,
          let from = numbers(in: words[0] + " " + words[1]),
          let to = numbers(in: words[3] + " " + words[4]),
          from[1] == to[1], Set(values.keys).isSubset(of: ["transform", "line-width"])
        else { return nil }
        strokes.append(
          Stroke(
            from: matrix[4] + min(from[0], to[0]), to: matrix[4] + max(from[0], to[0]), y: from[1]))
        continue
      }
      guard let font = values.removeValue(forKey: "font"), font.hasPrefix("name("),
        font.hasSuffix(")"),
        let names = values.removeValue(forKey: "glyphs"),
        let places = values.removeValue(forKey: "positions").flatMap(numbers),
        Set(values.keys).isSubset(of: ["rendering-style"])
      else { return nil }
      let glyphs = names.split(separator: " ").map(String.init)
      guard !glyphs.isEmpty, places.count == 2 * glyphs.count,
        glyphs.allSatisfy({ $0.hasPrefix("\\") && $0.count > 1 })
      else { return nil }
      var offsets: [CGFloat] = []
      for index in glyphs.indices {
        // Every glyph stands on the line.
        guard places[2 * index + 1] == 0 else { return nil }
        offsets.append(places[2 * index] * matrix[0])
      }
      runs.append(
        Run(
          font: String(font.dropFirst(5).dropLast()), size: matrix[0], x: matrix[4],
          baseline: matrix[5],
          glyphs: glyphs.map { String($0.dropFirst()) }, offsets: offsets, color: shown
        ))
    }
    return runs.isEmpty ? nil : (runs, strokes)
  }

  /// `rgb(1, 1, 1)` or `rgba(1, 1, 1, 0.5)`.
  static func tone(_ text: String) -> Tone? {
    guard text.hasPrefix("rgb"), text.hasSuffix(")"), let open = text.firstIndex(of: "("),
      let parts = numbers(in: String(text[text.index(after: open)...].dropLast())),
      parts.count == 3 || parts.count == 4
    else { return nil }
    return Tone(
      red: parts[0], green: parts[1], blue: parts[2], alpha: parts.count == 4 ? parts[3] : 1)
  }
}
