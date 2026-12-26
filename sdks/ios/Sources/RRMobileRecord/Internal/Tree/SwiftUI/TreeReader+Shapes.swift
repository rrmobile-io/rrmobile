import SwiftUI
import UIKit

/// Shapes.
extension TreeReader {
  func shape(_ inner: Any, frame: CGRect, id: () -> Int) -> Node? {
    guard let path = Reflect.child(inner, ".0") as? Path, !path.isEmpty,
      let paint = Reflect.child(inner, ".1").flatMap({ Reflect.child($0, "paint") }),
      let fill = Paint(paint)
    else { return nil }
    let storage = Reflect.child(path, "storage").map { Reflect.enumCase($0) }

    func box(_ rect: CGRect, radius: CGFloat) -> Node? {
      guard rect.width > 0, rect.height > 0 else { return nil }
      let node = Node(id: id(), type: .view, frame: rect.offsetBy(dx: frame.minX, dy: frame.minY))
      fill.apply(to: &node.style)
      if radius > 0 { node.style.borderRadius = [min(radius, min(rect.width, rect.height) / 2)] }
      return node
    }

    switch storage?.name {
    case "rect":
      if let rect = storage?.payload as? CGRect { return box(rect, radius: 0) }
    case "roundedRect":
      if let rounded = storage?.payload, let rect = Reflect.child(rounded, "rect") as? CGRect,
        let corner = Reflect.child(rounded, "cornerSize") as? CGSize
      {
        return box(rect, radius: min(corner.width, corner.height))
      }
    case "ellipse":
      if let rect = storage?.payload as? CGRect, abs(rect.width - rect.height) < 0.5 {
        return box(rect, radius: rect.width / 2)
      }
    default:
      break
    }

    // Any other shape is recorded by its path.
    let bounds = path.boundingRect
    guard bounds.width > 0 || bounds.height > 0, bounds.width.isFinite, bounds.height.isFinite
    else { return nil }
    let space = CGRect(origin: .zero, size: frame.size).union(bounds)
    let node = Node(id: id(), type: .image, frame: space.offsetBy(dx: frame.minX, dy: frame.minY))
    node.fit = "fill"
    guard let data = Pictures.pathData(path.cgPath, longest: options.maxDrawingLength) else {
      return node
    }
    var drawn: [String: JSONValue] = [
      "type": "path", "d": .string(data), "fill": .string(fill.firstColor),
    ]
    if (Reflect.value(inner, ".2", "isEOFilled") as? Bool) == true { drawn["fillRule"] = "evenodd" }
    var children: [JSONValue] = [.object(drawn)]
    if space.minX != 0 || space.minY != 0 {
      children = [
        [
          "type": "group",
          "transform": [1, 0, 0, 1, .number(r2(-space.minX)), .number(r2(-space.minY))],
          "children": .array(children),
        ]
      ]
    }
    node.vector = [
      "width": .number(r2(space.width)), "height": .number(r2(space.height)),
      "children": .array(children),
    ]
    return node
  }
}

/// What a shape is filled with.
struct Paint {
  var color: String?
  var gradient: Gradient?

  init?(_ paint: Any) {
    let name = Reflect.typeName(paint)
    if let stops = Reflect.value(paint, "gradient", "stops") {
      let read: [GradientStop] = Mirror(reflecting: stops).children.compactMap { stop in
        guard let color = Colors.resolved(Reflect.child(stop.value, "color")),
          let location = Reflect.child(stop.value, "location") as? CGFloat
        else { return nil }
        return GradientStop(offset: location, color: Colors.hex(color))
      }
      guard let first = read.first else { return nil }
      if read.count >= 2, name.contains("LinearGradient"),
        let from = Reflect.child(paint, "startPoint") as? UnitPoint,
        let to = Reflect.child(paint, "endPoint") as? UnitPoint
      {
        gradient = Gradient(
          linear: true, stops: read, from: CGPoint(x: from.x, y: from.y),
          to: CGPoint(x: to.x, y: to.y))
      } else if read.count >= 2, name.contains("RadialGradient"),
        let center = Reflect.child(paint, "center") as? UnitPoint,
        let radius = Reflect.child(paint, "endRadius") as? CGFloat
      {
        gradient = Gradient(
          linear: false, stops: read, center: CGPoint(x: center.x, y: center.y), radius: radius)
      } else {
        // A gradient of any other kind is recorded with its first color.
        color = first.color
      }
    } else if let resolved = Colors.resolved(paint) {
      guard resolved.opacity > 0 else { return nil }
      color = Colors.hex(resolved)
    } else {
      return nil
    }
  }

  var firstColor: String { color ?? gradient?.stops.first?.color ?? "#000000" }

  func apply(to style: inout Style) {
    if let gradient { style.backgroundGradient = gradient } else { style.backgroundColor = color }
  }
}
