import Foundation

/// The waits of specs/api/uploader.md, "Sending", that are not options, in milliseconds. They are rrweb's; tests use
/// shorter times.
struct Timing {
  /// The first wait before the WebSocket is opened again.
  var reconnectFirst = 500 + Int.random(in: 0...1_000)
  /// The wait doubles this many times at most.
  var reconnectDoublings = 6
}

/// Something that was asked to happen later and can be called off.
protocol Scheduled: AnyObject {
  func cancel()
}

/// Runs the uploader's timers, on one queue of its own. Tests put a clock they move by hand behind it.
protocol Scheduler: AnyObject {
  func after(_ milliseconds: Int, _ work: @escaping () -> Void) -> Scheduled
  func soon(_ work: @escaping () -> Void)
}

final class QueueScheduler: Scheduler {
  private let queue = DispatchQueue(label: "rrmobile.uploader", qos: .utility)

  private final class Item: Scheduled {
    var work: DispatchWorkItem?
    func cancel() { work?.cancel() }
  }

  func after(_ milliseconds: Int, _ work: @escaping () -> Void) -> Scheduled {
    let item = Item()
    let task = DispatchWorkItem(block: work)
    item.work = task
    queue.asyncAfter(deadline: .now() + .milliseconds(milliseconds), execute: task)
    return item
  }

  func soon(_ work: @escaping () -> Void) {
    queue.async(execute: work)
  }
}
