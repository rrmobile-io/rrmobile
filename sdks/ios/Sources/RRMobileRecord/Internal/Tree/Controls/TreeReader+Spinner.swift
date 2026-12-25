import UIKit

extension TreeReader {
  /// What a spinner shows (specs/platforms/ios.md#controls, rule 13). It is sixteen pictures that UIKit
  /// shows one after the other. The SDK reads none of them, and records one drawing in their place:
  /// eight spokes in the spinner's color, the first one strong and the ones behind it fading. Empty
  /// when the spinner keeps no picture: the replay then draws a spinner of its own.
  func spinnerParts(of spinner: UIActivityIndicatorView, node: Node, context: Context)
    -> [Node]
  {
    guard let box = TreeReader.ownPictures(in: spinner).first, box.width > 0, box.height > 0,
      let color = spinner.color
    else { return [] }
    let traits = context.appearance ?? spinner.traitCollection
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    guard color.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    else { return [] }
    let shape = TreeReader.spokes(side: min(box.width, box.height))
    let middle = CGPoint(x: box.width / 2, y: box.height / 2)
    func number(_ value: CGFloat) -> String {
      let rounded = r2(value)
      return rounded == rounded.rounded() ? String(Int(rounded)) : String(rounded)
    }
    var paths: [JSONValue] = []
    for (index, strength) in TreeReader.spokeStrengths.enumerated() {
      // From the top, clockwise. A spoke is a line with round ends.
      let angle = CGFloat(index) * 2 * .pi / CGFloat(TreeReader.spokeStrengths.count)
      let from = shape.from + shape.width / 2
      let to = shape.to - shape.width / 2
      let data =
        "M" + number(middle.x + from * sin(angle)) + " " + number(middle.y - from * cos(angle))
        + "L" + number(middle.x + to * sin(angle)) + " " + number(middle.y - to * cos(angle))
      paths.append([
        "type": "path", "d": .string(data),
        "stroke": .string(Colors.hex(red: red, green: green, blue: blue, alpha: alpha * strength)),
        "strokeWidth": .number(r2(shape.width)), "lineCap": "round",
      ])
    }
    let key = ItemKey(host: node.id, identity: 0, parent: node.id, index: 0, kind: "spokes")
    let picture = Node(id: ids.id(for: key), type: .image, frame: box)
    picture.fit = "fill"
    picture.vector = [
      "width": .number(r2(box.width)), "height": .number(r2(box.height)), "children": .array(paths),
    ]
    return [picture]
  }

  /// How strong each of a spinner's eight spokes is, from the top and clockwise: the one at the top is
  /// the strongest, and the three behind it fade. As UIKit's own pictures have them.
  static let spokeStrengths: [CGFloat] = [0.85, 0.27, 0.27, 0.27, 0.27, 0.42, 0.56, 0.71]

  /// Where a spinner's spokes begin and end, counted from its middle, and how wide they are. UIKit
  /// has three sizes of spinner, 14, 20 and 37 points, and each has numbers of its own. The SDK's own
  /// numbers, compared with the screen.
  static func spokes(side: CGFloat) -> (from: CGFloat, to: CGFloat, width: CGFloat) {
    let known: (side: CGFloat, from: CGFloat, to: CGFloat, width: CGFloat)
    switch side {
    case ..<17: known = (14, 2.9, 7, 2)
    case ..<28.5: known = (20, 3.3, 9.95, 2.65)
    default: known = (37, 5.5, 17.1, 4.1)
    }
    let scale = side / known.side
    return (known.from * scale, known.to * scale, known.width * scale)
  }
}
