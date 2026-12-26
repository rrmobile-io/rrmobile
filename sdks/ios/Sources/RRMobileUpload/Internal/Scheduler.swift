import Foundation

/// The numbers of specs/api/uploader.md, "Sending", in milliseconds and bytes. They are rrweb's; tests use shorter times.
struct Timing {
  /// How long an event waits in the queue before the queue is looked at.
  var postEvery = 5_000
  /// The longest wait after requests that failed.
  var postEveryMax = 60_000
  /// A request that has no answer after this long has failed.
  var postTimeout = 30_000
  /// The first wait before the WebSocket is opened again.
  var reconnectFirst = 500 + Int.random(in: 0...1_000)
  /// The wait doubles this many times at most.
  var reconnectDoublings = 6
  /// The most one request carries, unless a single event is larger.
  var batchBytes = 65_000
  /// An event with more characters than this never goes over the WebSocket.
  var socketLimit = 1_000_000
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
