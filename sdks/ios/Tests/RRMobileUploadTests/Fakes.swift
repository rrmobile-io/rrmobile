import Foundation
import RRMobileRecord

@testable import RRMobileUpload

/// A recorder that emits what a test tells it to.
final class FakeRecorder: RecorderPort {
  var options: RecordOptions?
  var emit: ((Event, Bool) -> Void)?
  var starts = 0
  var stops = 0
  var snapshots = 0
  var clock: () -> Int64 = { 0 }

  func record(_ options: RecordOptions, emit: @escaping @Sendable (Event, Bool) -> Void) -> () ->
    Void
  {
    self.options = options
    self.emit = emit
    starts += 1
    return { [weak self] in
      self?.stops += 1
      self?.emit = nil
    }
  }

  func addCustomEvent(_ tag: String, payload: JSONValue) {
    emit?(
      Event(type: 5, data: ["tag": .string(tag), "payload": payload], timestamp: clock()), false)
  }

  func addAnnotation(_ annotation: Annotation) {
    guard case .timelineMarker(let text) = annotation else { return }
    emit?(
      Event(type: 8, data: ["type": "timelineMarker", "text": .string(text)], timestamp: clock()),
      false)
  }

  func takeFullSnapshot() {
    snapshots += 1
  }

  /// A meta event and a full snapshot, as a checkout is.
  func emitSnapshot(at time: Int64, isCheckout: Bool = false) {
    emit?(
      Event(type: 4, data: ["href": "home", "width": 390, "height": 844], timestamp: time),
      isCheckout)
    emit?(Event(type: 2, data: ["wireframes": []], timestamp: time), isCheckout)
  }

  func emitChange(at time: Int64, text: String = "") {
    emit?(Event(type: 3, data: ["source": 0, "text": .string(text)], timestamp: time), false)
  }

  func emitLifecycle(_ state: String, at time: Int64) {
    emit?(
      Event(
        type: 6, data: ["plugin": "rrmobile/lifecycle@1", "payload": ["state": .string(state)]],
        timestamp: time), false)
  }
}

final class FakeSocket: Socket {
  let url: URL
  let events: SocketEvents
  var sent: [String] = []
  var closed = false
  var cancelled = false
  /// The socket takes no more messages.
  var full = false

  init(url: URL, events: SocketEvents) {
    self.url = url
    self.events = events
  }

  func send(_ text: String) -> Bool {
    if full || closed || cancelled { return false }
    sent.append(text)
    return true
  }

  func close() { closed = true }
  func cancel() { cancelled = true }
}

/// A network whose sockets open, and whose requests are answered, when a test says so.
final class FakeNetwork: Network {
  struct Post {
    let url: URL
    let publicApiKey: String
    let body: String
    let compressed: Bool
    let timeout: TimeInterval
    let completion: (Result<Int, Error>) -> Void

    var lines: [String] { body.split(separator: "\n").map(String.init) }
  }

  var sockets: [FakeSocket] = []
  var posts: [Post] = []
  var redirects: AllowedRedirects?

  func allow(_ redirects: AllowedRedirects) {
    self.redirects = redirects
  }
  /// Requests that have no answer yet.
  var pending: [Post] = []

  func openSocket(_ url: URL, events: SocketEvents) -> Socket {
    let socket = FakeSocket(url: url, events: events)
    sockets.append(socket)
    return socket
  }

  func post(
    _ url: URL, publicApiKey: String, body: Data, compressed: Bool, timeout: TimeInterval,
    completion: @escaping (Result<Int, Error>) -> Void
  ) {
    let post = Post(
      url: url, publicApiKey: publicApiKey,
      body: String(decoding: compressed ? unpacked(body) : body, as: UTF8.self),
      compressed: compressed, timeout: timeout, completion: completion)
    posts.append(post)
    pending.append(post)
  }

  /// Answers the oldest request that has no answer yet.
  func answer(_ status: Int = 200) {
    pending.removeFirst().completion(.success(status))
  }

  func fail() {
    pending.removeFirst().completion(.failure(URLError(.notConnectedToInternet)))
  }
}

/// What is inside a gzip file with a header of 10 bytes and no name, or nothing.
func unpacked(_ data: Data) -> Data {
  let inside = data.dropFirst(10).dropLast(8)
  return ((try? (Data(inside) as NSData).decompressed(using: .zlib)) ?? NSData()) as Data
}

/// A clock a test moves by hand.
final class ManualScheduler: Scheduler {
  private final class Item: Scheduled {
    let due: Int
    let work: () -> Void
    var cancelled = false

    init(due: Int, work: @escaping () -> Void) {
      self.due = due
      self.work = work
    }

    func cancel() { cancelled = true }
  }

  private(set) var time = 0
  private var items: [Item] = []
  private var soonWork: [() -> Void] = []

  func after(_ milliseconds: Int, _ work: @escaping () -> Void) -> Scheduled {
    let item = Item(due: time + milliseconds, work: work)
    items.append(item)
    return item
  }

  func soon(_ work: @escaping () -> Void) {
    soonWork.append(work)
  }

  /// Runs what was asked to run soon.
  func flush() {
    while !soonWork.isEmpty { soonWork.removeFirst()() }
  }

  /// Moves the clock, and runs what falls due on the way, in order.
  func advance(_ milliseconds: Int) {
    let end = time + milliseconds
    flush()
    while let next = items.filter({ !$0.cancelled && $0.due <= end }).min(by: { $0.due < $1.due }) {
      items.removeAll { $0 === next }
      time = max(time, next.due)
      next.work()
      flush()
    }
    items.removeAll { $0.cancelled }
    time = end
  }
}

/// A fixed-size box for what a `@Sendable` closure collects in a test.
final class Box<Value>: @unchecked Sendable {
  var value: Value
  init(_ value: Value) { self.value = value }
}

/// One line of NDJSON, or one WebSocket message, read back.
func parsed(_ json: String) -> [String: Any] {
  (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any] ?? [:]
}

func tag(_ json: String) -> String? {
  (parsed(json)["data"] as? [String: Any])?["tag"] as? String
}

func payload(_ json: String) -> [String: Any] {
  (parsed(json)["data"] as? [String: Any])?["payload"] as? [String: Any] ?? [:]
}

func sequenceId(_ json: String) -> Int? {
  parsed(json)["sequenceId"] as? Int
}
