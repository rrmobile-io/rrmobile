import Foundation
import UIKit
import WebKit

/// The Objective-C face of the recorder (specs/platforms/ios.md#for-the-kotlin-multiplatform-sdk;
/// feature spec 014, rules 12 to 14). Kotlin on iOS can call Objective-C and not Swift, so rrmobile's
/// Kotlin Multiplatform SDK reaches this SDK through it. It is not part of the API for apps: it is
/// behind `@_spi(Face)`, an app that imports the module does not see it, and it changes without notice.
///
/// Each call does what the Swift call of the same name does and adds no behavior. Options and events
/// cross as the collections Objective-C has: dictionaries, arrays, strings and numbers.
@_spi(Face)
@objc(RRMobileRecordFace)
public protocol RecorderFace: NSObjectProtocol {
  /// The number of this face. It grows when a call changes in a way an older caller cannot use.
  var face: Int { get }

  /// `RRMobile.version`.
  var version: String { get }

  /// `RRMobile.record`. `options` holds the options that are data, by their names. `emit` receives each
  /// event as a dictionary with `type`, `data` and `timestamp`, and `error` what `errorHandler` would,
  /// as text. `process` is the caller's event processor (specs/api/plugins.md#event-processor): it
  /// gets each event as such a dictionary before `emit` does, on the recorder's queue, and returns
  /// the event to go on with, or nil to keep the one it was given. Returns what stops the
  /// recording, or nil when none was started.
  func record(
    _ options: [String: Any], process: (([String: Any]) -> [String: Any]?)?,
    emit: @escaping ([String: Any], Bool) -> Void, error: ((String) -> Void)?
  ) -> (() -> Void)?

  func setScreenName(_ name: String)

  func addCustomEvent(_ tag: String, payload: Any?)

  /// `type` is `caption` or `timelineMarker`.
  func addAnnotation(_ type: String, text: String?)

  func takeFullSnapshot(_ isCheckout: Bool)

  /// `RRMobile.recordWebView`. `webView` is a `WKWebView`. Returns what stops recording its pages.
  func recordWebView(_ webView: Any, options: [String: Any]) -> () -> Void

  /// `GuestHost.join`, on the main thread (specs/platforms/ios.md#a-guest). `traits` holds `label`
  /// and `hostRecordsTouches` of `GuestTraits`. The two blocks are the calls of `GuestListener`:
  /// `recordingChanged` runs on the main thread with the options of the recording that started, or
  /// nil when it stopped, and `treeWanted` on any thread. The guest that is returned holds them.
  func join(
    _ traits: [String: Any], recordingChanged: @escaping ([String: Any]?) -> Void,
    treeWanted: @escaping () -> Void
  ) -> GuestFace

  /// `GuestHost.starting`, on the main thread: a recording that `start` starts names `platform` in its
  /// meta event, with `appVersion` and `appBuild` when they are given.
  func starting(_ platform: String, appVersion: String?, appBuild: String?, start: () -> Void)
}

/// One guest that joined through the face: the calls of `Guest`, with wireframes and event data as
/// dictionaries. The web views of a guest's own, `GuestNativeView.web`, `prepareWebView` and
/// `forgetWebView`, are not on the face: its one caller records a web view with `recordWebView`.
@_spi(Face)
@objc(RRMobileGuestFace)
public protocol GuestFace: NSObjectProtocol {
  /// `Guest.idBase`.
  var idBase: Int { get }

  /// `Guest.recording`, on the main thread.
  var recording: [String: Any]? { get }

  /// `Guest.setView`, on the main thread. `view` is a `UIView`, or nil.
  func setView(_ view: Any?)

  /// `Guest.tree`. `node` is a wireframe with everything inside it, or nil.
  func tree(_ node: [String: Any]?, toolkit: String)

  /// `Guest.change`. `data` is the `data` of one incremental event.
  func change(_ data: [String: Any])

  /// `Guest.setNativeViews`, on the main thread. Each entry holds `id`, the `UIView` as `view`, `mask`
  /// when the guest's markers mask or unmask, and `ignore`.
  func setNativeViews(_ views: [[String: Any]])

  /// `Guest.plugin`.
  func plugin(_ name: String, payload: Any?)

  /// `Guest.leave`, on the main thread.
  func leave()
}

/// The one class of the face in this module. A caller finds it by its Objective-C name, makes one with
/// `new` and uses it as a `RRMobileRecordFace`: it then links no symbol of this SDK's.
@_spi(Face)
@objc(RRMobileRecordFaceImpl)
public final class RecorderFaceImpl: NSObject, RecorderFace {
  public static let number = 1

  public override init() { super.init() }

  public var face: Int { RecorderFaceImpl.number }

  public var version: String { RRMobile.version }

  public func record(
    _ options: [String: Any], process: (([String: Any]) -> [String: Any]?)?,
    emit: @escaping ([String: Any], Bool) -> Void, error: ((String) -> Void)?
  ) -> (() -> Void)? {
    guard Thread.isMainThread else {
      error?(RRMobileError.notOnMainThread.description)
      return nil
    }
    let emit = FaceBlock(emit)
    var options = FaceValues.recordOptions(options, error: error)
    if let process { options.plugins.append(FaceValues.processor(process)) }
    let handle = MainActor.assumeIsolated {
      RRMobile.record(options) { event, isCheckout in
        emit.block(FaceValues.event(event), isCheckout)
      }
    }
    // No recording was started, as when one is active already: the error was reported.
    guard handle.token != 0 else { return nil }
    return { handle.stop() }
  }

  public func setScreenName(_ name: String) {
    RRMobile.setScreenName(name)
  }

  public func addCustomEvent(_ tag: String, payload: Any?) {
    RRMobile.addCustomEvent(tag, payload: FaceValues.json(payload))
  }

  public func addAnnotation(_ type: String, text: String?) {
    guard let annotation = FaceValues.annotation(type, text: text) else { return }
    RRMobile.addAnnotation(annotation)
  }

  public func takeFullSnapshot(_ isCheckout: Bool) {
    RRMobile.takeFullSnapshot(isCheckout: isCheckout)
  }

  public func recordWebView(_ webView: Any, options: [String: Any]) -> () -> Void {
    guard let webView = webView as? WKWebView else { return {} }
    let options = FaceValues.webViewOptions(options)
    let record: @MainActor () -> WebViewHandle = {
      RRMobile.recordWebView(webView, options: options)
    }
    let handle =
      Thread.isMainThread
      ? MainActor.assumeIsolated(record)
      : DispatchQueue.main.sync { MainActor.assumeIsolated(record) }
    return { handle.stop() }
  }

  public func join(
    _ traits: [String: Any], recordingChanged: @escaping ([String: Any]?) -> Void,
    treeWanted: @escaping () -> Void
  ) -> GuestFace {
    GuestFaceImpl(
      traits: GuestTraits(
        label: traits["label"] as? String ?? GuestTraits().label,
        hostRecordsTouches: FaceValues.bool(traits["hostRecordsTouches"]) ?? false
      ),
      listener: GuestFaceListener(recordingChanged: recordingChanged, treeWanted: treeWanted)
    )
  }

  public func starting(
    _ platform: String, appVersion: String?, appBuild: String?, start: () -> Void
  ) {
    GuestHost.starting(platform: platform, appVersion: appVersion, appBuild: appBuild, start)
  }
}

/// The two blocks of a guest that joined through the face, as the listener the host calls.
final class GuestFaceListener: GuestListener {
  private let changed: FaceBlock<([String: Any]?) -> Void>
  private let wanted: FaceBlock<() -> Void>

  init(recordingChanged: @escaping ([String: Any]?) -> Void, treeWanted: @escaping () -> Void) {
    changed = FaceBlock(recordingChanged)
    wanted = FaceBlock(treeWanted)
  }

  func recordingChanged(_ options: [String: Any]?) {
    changed.block(options.map(FaceValues.objects))
  }

  func treeWanted() {
    wanted.block()
  }
}

final class GuestFaceImpl: NSObject, GuestFace {
  private let guest: Guest
  /// The host holds its listener weakly, so the guest's face keeps it.
  private let listener: GuestFaceListener

  init(traits: GuestTraits, listener: GuestFaceListener) {
    self.listener = listener
    guest = GuestHost.join(listener, traits: traits)
    super.init()
  }

  var idBase: Int { guest.idBase }

  var recording: [String: Any]? { guest.recording.map(FaceValues.objects) }

  func setView(_ view: Any?) {
    guest.setView(view as? UIView)
  }

  func tree(_ node: [String: Any]?, toolkit: String) {
    guest.tree(node.map { FaceValues.json($0) }, toolkit: toolkit)
  }

  func change(_ data: [String: Any]) {
    guest.change(FaceValues.json(data))
  }

  func setNativeViews(_ views: [[String: Any]]) {
    guest.setNativeViews(
      views.compactMap { entry in
        guard let id = FaceValues.int(entry["id"]), let view = entry["view"] as? UIView else {
          return nil
        }
        return GuestNativeView(
          id: id, view: view, mask: FaceValues.bool(entry["mask"]),
          ignore: FaceValues.bool(entry["ignore"]) ?? false)
      })
  }

  func plugin(_ name: String, payload: Any?) {
    guest.plugin(name, payload: FaceValues.json(payload))
  }

  func leave() {
    guest.leave()
  }
}
