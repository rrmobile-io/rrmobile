import SwiftUI
import UIKit
import WebKit

struct ReadFailure: Error {
  /// True when the UI is kept in a form the SDK does not know, which reading again cannot change.
  let unreadable: Bool
  let text: String
}

/// Reads the app's windows into wireframes: the tree of UIKit views, and inside each SwiftUI hosting
/// view the list of what SwiftUI last drew (specs/platforms/ios.md#how-a-screen-is-read).
/// Used on the main thread only. It reads no pixels but those of a small one-color picture.
final class TreeReader {
  struct Context {
    /// What the nearest marker, selector or sensitivity mark around the view says.
    var mask: Bool?
    /// Inside a text input, where no text is read: the input's value must not come out as a text.
    var insideInput = false
    /// Inside a search field that holds tokens: the kind of its input. The texts of its tokens are
    /// masked as its value is (specs/platforms/ios.md#inputs, rule 7). Nil everywhere else.
    var tokens: InputKind?
    /// Inside an ignore marker, or a view that `ignoreSelector` matches.
    var ignore = false
    /// True while the one view an unmask marker is on is read: the marker decides before a selector
    /// or SwiftUI's own mark on that view does. Not true for the views inside it.
    var unmaskedItself = false
    /// Inside glass of a bar: the appearance its glyphs are drawn in, which is the window's and not the view's.
    var appearance: UITraitCollection?
    /// Inside a control of UIKit's own that draws parts of itself with pictures: those are left out,
    /// and the control's reader records what they show.
    var leavesPicturesOut = false
    /// Inside a wheel: its rows are read where they are on the screen, and fade as the wheel fades them.
    var wheel: UIPickerView?
    /// Inside one of UIKit's controls, pickers or bars, and not in a view of the app's inside it: a
    /// plain view there is UIKit's, and so are its layers (specs/feature-specs/009-uikit.md, rule 12).
    var insideUIKitPart = false
    /// Inside effects of SwiftUI's that change the color of what is drawn in them, from the outside in.
    var filters: [DrawnText.Filter] = []
  }

  let options: RecordOptions
  let ids: IDStore
  let pictures: Pictures
  /// The texts laid out so far.
  let texts: TextReader.Cache
  /// The texts and pictures SwiftUI hands over as drawings.
  let drawings: DrawingReader
  /// The shapes of react-native-svg.
  let svgs: SvgReader
  /// Where the children of scrolling views were, to know those that do not scroll.
  let keptPlaces = KeptPlaces()
  var listPath: [String]?
  private(set) var rightToLeft = false
  private(set) var screenScale: CGFloat = 3
  /// Where the area that is recorded starts in the scene, in this reading.
  private(set) var keyOrigin = CGPoint.zero
  /// Whether the hosting view that is being read is in the dark appearance.
  var dark = false
  /// The hosting views of the app's SwiftUI that the last reading met: the meta event's toolkit
  /// (specs/feature-specs/009-uikit.md, rule 22). Held weakly, so a screen that has gone is not kept.
  let swiftUIHosts = NSHashTable<UIView>.weakObjects()
  /// The view that hosts a UIKit view in SwiftUI, while it is read from SwiftUI's display list, which
  /// says how it is turned, scaled and moved.
  var placedByDisplayList: ObjectIdentifier?
  /// The recorded web views the last reading found, and whether each one is in a blocked view. A web
  /// view's `id` is the one its `web` wireframe has, and its page's events carry.
  var webViews: [ObjectIdentifier: Bool] = [:]

  /// Whether the last reading met a hosting view of the app's SwiftUI.
  var sawSwiftUI: Bool { swiftUIHosts.anyObject != nil }

  /// Whether the last reading met a hosting view of the app's SwiftUI inside a view, or anywhere
  /// when there is no view.
  func sawSwiftUI(inside view: UIView?) -> Bool {
    guard let view else { return sawSwiftUI }
    return swiftUIHosts.allObjects.contains { $0.isDescendant(of: view) }
  }

  init(options: RecordOptions, ids: IDStore, pictures: Pictures) {
    self.options = options
    self.ids = ids
    self.pictures = pictures
    texts = TextReader.Cache(longestDrawing: options.maxDrawingLength)
    drawings = DrawingReader(longest: options.maxDrawingLength)
    svgs = SvgReader(longest: options.maxDrawingLength)
  }

  // MARK: Windows

  /// The app's own windows in the scene in front, from back to front, and the key one among them.
  static func windows() -> (key: UIWindow, all: [UIWindow])? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    guard
      let scene = scenes.first(where: { $0.activationState == .foregroundActive })
        ?? scenes.first(where: { $0.activationState == .foregroundInactive })
        ?? scenes.first
    else { return nil }
    let own = scene.windows.filter {
      !$0.isHidden && $0.alpha > 0.01 && $0.bounds.width > 0 && $0.bounds.height > 0
        && !isSystemWindow($0)
    }
    guard let key = own.first(where: \.isKeyWindow) ?? own.first else { return nil }
    let ordered = own.enumerated().sorted {
      ($0.element.windowLevel.rawValue, $0.offset) < ($1.element.windowLevel.rawValue, $1.offset)
    }.map(\.element)
    return (key, ordered)
  }

  /// Windows that iOS puts up itself, such as the keyboard's, are not recorded.
  static func isSystemWindow(_ window: UIWindow) -> Bool {
    let name = String(describing: type(of: window))
    return name.hasPrefix("UITextEffects") || name.hasPrefix("UIRemoteKeyboard")
      || name.hasPrefix("UIInputWindow")
  }

  func read(key: UIWindow, windows: [UIWindow]) throws -> Node {
    rightToLeft = key.effectiveUserInterfaceLayoutDirection == .rightToLeft
    screenScale = key.screen.scale
    keyOrigin = WindowPlace.area(of: key)
    let root = Node(
      id: IDStore.root, type: .root, frame: CGRect(origin: .zero, size: key.bounds.size))
    keptPlaces.startReading()
    swiftUIHosts.removeAllObjects()
    webViews.removeAll(keepingCapacity: true)
    defer {
      ids.endReading()
      keptPlaces.endReading()
    }
    for window in windows {
      let box = WindowPlace.box(of: window)
      let origin = CGPoint(x: box.x - keyOrigin.x, y: box.y - keyOrigin.y)
      if let node = try view(window, at: origin, context: Context(), collapse: false) {
        root.children.append(node)
      }
    }
    return root
  }
}
