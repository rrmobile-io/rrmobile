import UIKit

/// Views that a guest's toolkit draws in, and the native views inside what a guest shows.
extension TreeReader {
  /// Reads the view that a guest's toolkit draws in, which `guest` shows or nothing does.
  func guestView(
    _ view: UIView, of guest: Guest?, toolkit: String, node: Node, context: Context
  ) throws {
    // A mask or an ignore of this SDK's does not reach what the guest reads. Until it does, a
    // guest's view under one shows nothing of the guest (rule 20).
    let hidden = context.mask == true || context.ignore
    if let guest {
      // The places of the guest's touches are measured in its view (rule 23).
      let inWindow = view.convert(CGPoint.zero, to: nil)
      let place =
        view.window.map { WindowPlace.point(inWindow, of: $0) }
        ?? CGPoint(x: inWindow.x + keyOrigin.x, y: inWindow.y + keyOrigin.y)
      Guests.shared.place(
        guest,
        origin: CGPoint(x: place.x - keyOrigin.x, y: place.y - keyOrigin.y),
        hidden: hidden)
      // The pages of the web views inside it are not recorded while it is hidden.
      Guests.shared.readWebs(guest, hidden: hidden, into: &webViews)
    }
    if let guest, !hidden {
      node.guestKey = guest
      node.natives = try natives(of: guest)
    } else {
      node.type = .placeholder
      node.label = toolkit
      if hidden { Guests.shared.warnHidden(toolkit) } else { Guests.shared.warnNoGuest(toolkit) }
    }
  }

  /// Reads the native views inside what `guest` shows, each by the rules of any view, from the mask and
  /// the ignore the guest's own markers gave it (feature spec 012, rules 33 and 35). A web view to
  /// record is left out: its wireframe is the guest's, and has nothing inside it.
  private func natives(of guest: Guest) throws -> [NativeNode]? {
    var list: [NativeNode] = []
    for native in guest.natives where native.web == nil {
      let view = native.view
      guard view.window != nil else { continue }
      var context = Context()
      context.mask = native.mask
      context.ignore = native.ignore
      // At the start of the guest's wireframe, which has the native view's box.
      guard let read = try self.view(view, at: .zero, context: context, collapse: false) else {
        continue
      }
      if read.passes {
        // A scrolling view and what lies over it: the view that holds them is one wireframe here,
        // since a native view is one wireframe under the guest's.
        read.id = ids.id(for: view.layer)
        read.passes = false
      }
      list.append(NativeNode(anchor: native.id, node: read))
    }
    return list.isEmpty ? nil : list
  }
}
