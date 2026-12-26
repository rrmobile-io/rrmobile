import Foundation

/// Sends one recording's events: over a WebSocket while it is open, otherwise by POST from a queue in
/// memory (specs/api/uploader.md#sending).
///
/// Every method may be called from any thread. Nothing here waits for the network.
final class Transport: @unchecked Sendable {
  private let network: Network
  private let addresses: Addresses
  private let options: UploadOptions
  private let timing: Timing
  private let scheduler: Scheduler
  private let log: (String) -> Void
  /// The queue is full and events are being dropped. Called on the scheduler's queue.
  private let onLoss: () -> Void
  /// The queue has been sent after a loss. Called on the scheduler's queue.
  private let onRoom: () -> Void

  private let lock = NSLock()
  private var queue: [Outgoing] = []
  private var queuedBytes = 0

  private var socket: Socket?
  /// Tells the socket in use from one that was dropped and still calls back.
  private var socketNumber = 0
  private var open = false
  /// The backend answered with an error. Nothing more goes over the socket until the app returns from the background.
  private var rejected = false
  private var failures = 0
  private var reconnect: Scheduled?

  private var posting = false
  private var postWait: Int
  private var look: Scheduled?

  private var background = false
  /// Ends the time iOS gives the app to send in the background.
  private var backgroundDone: (() -> Void)?
  private var closed = false
  private var dropping = false
  /// The loss was reported, and nothing was sent since.
  private var lossReported = false
  /// `onRoom` was called for the current loss.
  private var askedForRoom = false

  init(
    network: Network, addresses: Addresses, options: UploadOptions,
    timing: Timing, scheduler: Scheduler,
    log: @escaping (String) -> Void, onLoss: @escaping () -> Void, onRoom: @escaping () -> Void
  ) {
    self.network = network
    self.addresses = addresses
    self.options = options
    self.timing = timing
    self.scheduler = scheduler
    self.log = log
    self.onLoss = onLoss
    self.onRoom = onRoom
    postWait = options.sendInterval
  }

  func send(_ item: Outgoing) {
    lock.lock()
    defer { lock.unlock() }
    if closed { return }
    if dropping {
      // Sending carries on from a meta event, which is how a checkout begins.
      if item.isMeta { dropping = false } else if !item.isRecordingMeta { return }
    }
    if oversized(item) {
      postAlone(item)
      return
    }
    if socket == nil, !background { connect() }
    if usable, drainToSocket(), socket?.send(item.json) == true { return }
    if !queue.isEmpty, !item.isRecordingMeta, queuedBytes + item.bytes > options.maxQueueBytes {
      dropping = true
      askedForRoom = false
      if !lossReported {
        lossReported = true
        scheduler.soon(onLoss)
      }
      return
    }
    add(item)
    if look == nil, !posting { lookIn(postWait) }
  }

  /// The app went to the background: send what waits, and hold no socket. `done` is called when
  /// nothing is left to send, or when sending failed.
  func enterBackground(done: (() -> Void)? = nil) {
    lock.lock()
    defer { lock.unlock() }
    if closed {
      done?()
      return
    }
    background = true
    // Time asked for an earlier trip to the background is given back before more is taken.
    finishBackground()
    backgroundDone = done
    reconnect?.cancel()
    reconnect = nil
    if usable { _ = drainToSocket() }
    dropSocket()
    rejected = false
    if !queue.isEmpty, !posting {
      look?.cancel()
      look = nil
      postNext()
    }
    finishBackgroundIfIdle()
  }

  /// The app returned. The socket is opened by the next event.
  func enterForeground() {
    lock.lock()
    defer { lock.unlock() }
    background = false
    finishBackground()
  }

  /// Ends this transport. With `closing`, that event is sent last and what the queue still holds is
  /// sent once. Without it the queue is thrown away: the recorder never emitted.
  func close(_ closing: Outgoing?) {
    lock.lock()
    defer { lock.unlock() }
    if closed { return }
    closed = true
    look?.cancel()
    look = nil
    reconnect?.cancel()
    reconnect = nil
    if let closing {
      if !(usable && drainToSocket() && socket?.send(closing.json) == true) { add(closing) }
    } else {
      queue.removeAll()
      queuedBytes = 0
    }
    dropSocket()
    if !queue.isEmpty, !posting { postNext() }
    finishBackgroundIfIdle()
  }

  // Everything below runs with the lock held.

  private var usable: Bool { open && !rejected && socket != nil }

  /// An event this large never goes over the WebSocket.
  private func oversized(_ item: Outgoing) -> Bool { item.bytes > options.maxSocketMessageBytes }

  private func add(_ item: Outgoing) {
    queue.append(item)
    queuedBytes += item.bytes
  }

  /// True when the queue is empty afterwards.
  private func drainToSocket() -> Bool {
    guard let socket else { return false }
    var sentCount = 0
    for item in queue {
      guard !oversized(item), socket.send(item.json) else { break }
      sentCount += 1
      queuedBytes -= item.bytes
    }
    queue.removeFirst(sentCount)
    guard queue.isEmpty else { return false }
    sent()
    return true
  }

  /// The queue is empty because it was sent.
  private func sent() {
    lossReported = false
    if dropping, !askedForRoom, !closed {
      askedForRoom = true
      scheduler.soon(onRoom)
    }
  }

  private func dropSocket() {
    // Messages already handed to an open socket go out before it closes.
    if open { socket?.close() } else { socket?.cancel() }
    socket = nil
    socketNumber += 1
    open = false
  }

  private func connect() {
    socketNumber += 1
    let number = socketNumber
    socket = network.openSocket(
      addresses.socket,
      events: SocketEvents(
        opened: { [weak self] in self?.opened(number) },
        message: { [weak self] text in self?.received(text, number) },
        lost: { [weak self] in self?.lost(number) }
      ))
  }

  private func lookIn(_ wait: Int) {
    look = scheduler.after(wait) { [weak self] in self?.lookNow() }
  }

  /// Sends the front of the queue in one request, and the rest in the requests after it.
  private func postNext() {
    var batch: [Outgoing] = []
    var size = 0
    while let item = queue.first {
      let separator = batch.isEmpty ? 0 : 1
      if !batch.isEmpty, size + separator + item.bytes > options.maxRequestBytes { break }
      batch.append(queue.removeFirst())
      queuedBytes -= item.bytes
      size += separator + item.bytes
    }
    guard !batch.isEmpty else { return }
    posting = true
    post(batch.map(\.json).joined(separator: "\n")) { [weak self] problem in
      if let problem { self?.failed(batch, problem) } else { self?.posted() }
    }
  }

  /// An event too large for the socket: a request of its own, at once. When that fails it waits in the queue.
  private func postAlone(_ item: Outgoing) {
    post(item.json) { [weak self] problem in
      if let problem { self?.failedAlone(item, problem) }
    }
  }

  private func putBack(_ items: [Outgoing]) {
    queue.insert(contentsOf: items, at: 0)
    queuedBytes += items.reduce(0) { $0 + $1.bytes }
  }

  /// The completion gets what went wrong, or nil.
  private func post(_ body: String, completion: @escaping (String?) -> Void) {
    network.post(
      addresses.post, publicApiKey: options.publicApiKey, body: Data(body.utf8),
      timeout: TimeInterval(options.requestTimeout) / 1000
    ) { result in
      switch result {
      case .success(let status) where (200..<300).contains(status): completion(nil)
      case .success(let status): completion("the answer was \(status)")
      case .failure(let error): completion(error.localizedDescription)
      }
    }
  }

  private func finishBackgroundIfIdle() {
    if queue.isEmpty, !posting { finishBackground() }
  }

  private func finishBackground() {
    guard let done = backgroundDone else { return }
    backgroundDone = nil
    scheduler.soon(done)
  }

  // Everything below is called by the scheduler or the network, and takes the lock itself.

  private func lookNow() {
    lock.lock()
    defer { lock.unlock() }
    look = nil
    if closed || posting || queue.isEmpty { return }
    if usable, drainToSocket() { return }
    postNext()
  }

  private func posted() {
    lock.lock()
    defer { lock.unlock() }
    posting = false
    postWait = options.sendInterval
    if queue.isEmpty {
      sent()
    } else if closed || !(usable && drainToSocket()) {
      postNext()
    }
    finishBackgroundIfIdle()
  }

  private func failed(_ batch: [Outgoing], _ problem: String) {
    lock.lock()
    defer { lock.unlock() }
    posting = false
    log(
      closed
        ? "Could not send the last events: \(problem)"
        : "Could not POST events; they will be sent again: \(problem)")
    // After stop there is one attempt only.
    if closed {
      finishBackground()
      return
    }
    putBack(batch)
    let most = max(options.maxRetryInterval, options.sendInterval)
    postWait = postWait > most - postWait ? most : postWait * 2
    if look == nil { lookIn(postWait) }
    // In the background iOS stops the app soon. What is left goes out when the app returns.
    finishBackground()
  }

  private func failedAlone(_ item: Outgoing, _ problem: String) {
    lock.lock()
    defer { lock.unlock() }
    log(
      closed
        ? "Could not send an oversized event: \(problem)"
        : "Could not POST an oversized event; it will be sent again: \(problem)")
    if closed { return }
    putBack([item])
    if look == nil, !posting { lookIn(postWait) }
  }

  private func opened(_ number: Int) {
    lock.lock()
    defer { lock.unlock() }
    guard number == socketNumber, socket != nil else { return }
    open = true
    failures = 0
    if !rejected { _ = drainToSocket() }
  }

  private func received(_ text: String, _ number: Int) {
    guard let message = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any]
    else { return }
    let type = message["type"] as? String
    guard type == "error" || (type == "upstream-result" && (message["ok"] as? Bool) != true) else {
      return
    }
    lock.lock()
    defer { lock.unlock() }
    guard number == socketNumber, socket != nil else { return }
    log("The backend refused the WebSocket; sending by POST instead")
    rejected = true
    if !queue.isEmpty, look == nil, !posting { lookIn(postWait) }
  }

  /// The socket failed or the backend closed it. Opens it again after a wait that doubles.
  private func lost(_ number: Int) {
    lock.lock()
    defer { lock.unlock() }
    guard number == socketNumber, socket != nil else { return }
    socket = nil
    open = false
    if closed || background { return }
    let wait = timing.reconnectFirst << min(failures, timing.reconnectDoublings)
    failures += 1
    reconnect = scheduler.after(wait) { [weak self] in
      guard let self else { return }
      self.lock.lock()
      defer { self.lock.unlock() }
      self.reconnect = nil
      if !self.closed, !self.background, self.socket == nil { self.connect() }
    }
    // What was waiting for the socket goes by POST in the meantime.
    if !queue.isEmpty, look == nil, !posting { lookIn(postWait) }
  }
}
