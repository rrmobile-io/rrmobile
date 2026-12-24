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

/// One event on its way to the backend.
struct Outgoing {
    let json: String
    /// A `recording-meta` event. It is never dropped.
    let isRecordingMeta: Bool
    /// A meta event. A checkout starts with one, so sending can carry on from it after a gap.
    let isMeta: Bool
    let bytes: Int
    /// The length as a web page counts it, which is what the socket's limit is given in.
    let characters: Int

    init(json: String, isRecordingMeta: Bool = false, isMeta: Bool = false) {
        self.json = json
        self.isRecordingMeta = isRecordingMeta
        self.isMeta = isMeta
        bytes = json.utf8.count
        characters = json.utf16.count
    }
}

/// Sends one recording's events: over a WebSocket while it is open, otherwise by POST from a queue in
/// memory (specs/api/uploader.md#sending).
///
/// Every method may be called from any thread. Nothing here waits for the network.
final class Transport: @unchecked Sendable {
    private let network: Network
    private let addresses: Addresses
    private let publicApiKey: String
    private let maxQueueBytes: Int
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
        network: Network, addresses: Addresses, publicApiKey: String, maxQueueBytes: Int, timing: Timing, scheduler: Scheduler,
        log: @escaping (String) -> Void, onLoss: @escaping () -> Void, onRoom: @escaping () -> Void
    ) {
        self.network = network
        self.addresses = addresses
        self.publicApiKey = publicApiKey
        self.maxQueueBytes = maxQueueBytes
        self.timing = timing
        self.scheduler = scheduler
        self.log = log
        self.onLoss = onLoss
        self.onRoom = onRoom
        postWait = timing.postEvery
    }

    func send(_ item: Outgoing) {
        lock.lock()
        defer { lock.unlock() }
        if closed { return }
        if dropping {
            // Sending carries on from a meta event, which is how a checkout begins.
            if item.isMeta { dropping = false } else if !item.isRecordingMeta { return }
        }
        if item.characters > timing.socketLimit {
            postAlone(item)
            return
        }
        if socket == nil, !background { connect() }
        if usable, drainToSocket(), socket?.send(item.json) == true { return }
        if !queue.isEmpty, !item.isRecordingMeta, queuedBytes + item.bytes > maxQueueBytes {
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

    private func add(_ item: Outgoing) {
        queue.append(item)
        queuedBytes += item.bytes
    }

    /// True when the queue is empty afterwards.
    private func drainToSocket() -> Bool {
        guard let socket else { return false }
        var sentCount = 0
        for item in queue {
            guard socket.send(item.json) else { break }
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
        socket = network.openSocket(addresses.socket, events: SocketEvents(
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
            if !batch.isEmpty, size + separator + item.bytes > timing.batchBytes { break }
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

    /// An event too large for the socket: one request, one attempt.
    private func postAlone(_ item: Outgoing) {
        let log = log
        post(item.json) { problem in
            if let problem { log("Could not POST an oversized event: \(problem)") }
        }
    }

    /// The completion gets what went wrong, or nil.
    private func post(_ body: String, completion: @escaping (String?) -> Void) {
        network.post(
            addresses.post, publicApiKey: publicApiKey, body: Data(body.utf8), timeout: TimeInterval(timing.postTimeout) / 1000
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
        postWait = timing.postEvery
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
        log(closed ? "Could not send the last events: \(problem)" : "Could not POST events; they will be sent again: \(problem)")
        // After stop there is one attempt only.
        if closed {
            finishBackground()
            return
        }
        queue.insert(contentsOf: batch, at: 0)
        queuedBytes += batch.reduce(0) { $0 + $1.bytes }
        postWait = min(postWait * 2, timing.postEveryMax)
        if look == nil { lookIn(postWait) }
        // In the background iOS stops the app soon. What is left goes out when the app returns.
        finishBackground()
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
        guard let message = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any] else { return }
        let type = message["type"] as? String
        guard type == "error" || (type == "upstream-result" && (message["ok"] as? Bool) != true) else { return }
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
