import Foundation

/// What a WebSocket tells the uploader. Each is called on a thread of the network's own, never from
/// inside a call the uploader makes.
struct SocketEvents {
    var opened: () -> Void
    var message: (String) -> Void
    /// The socket failed, or the backend closed it.
    var lost: () -> Void
}

protocol Socket: AnyObject {
    /// Hands one text message to the socket. False when the socket can take no more.
    func send(_ text: String) -> Bool
    /// Closes the socket once what was handed to it has gone out.
    func close()
    /// Drops the socket at once.
    func cancel()
}

/// The network, as the uploader uses it. Tests put a made-up network behind it.
protocol Network: AnyObject {
    /// Which redirects are followed from now on.
    func allow(_ redirects: AllowedRedirects)
    func openSocket(_ url: URL, events: SocketEvents) -> Socket
    /// Sends `body` as NDJSON. The completion gets the HTTP status, or the error. It is called on a
    /// thread of the network's own, never from inside this call.
    func post(_ url: URL, publicApiKey: String, body: Data, timeout: TimeInterval, completion: @escaping (Result<Int, Error>) -> Void)
}

/// The network with `URLSession`. The uploader depends on no library that is not Apple's.
final class URLSessionNetwork: NSObject, Network, URLSessionWebSocketDelegate, @unchecked Sendable {
    private let callbacks: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "rrmobile.uploader.network"
        queue.maxConcurrentOperationCount = 1
        return queue
    }()
    private lazy var session: URLSession = {
        // The uploader stores and sends no cookie (specs/api/uploader.md#redirects-and-cookies).
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        return URLSession(configuration: configuration, delegate: self, delegateQueue: callbacks)
    }()
    private let lock = NSLock()
    private var sockets: [Int: URLSessionSocket] = [:]
    private var redirects = AllowedRedirects.any

    func allow(_ redirects: AllowedRedirects) {
        lock.lock()
        self.redirects = redirects
        lock.unlock()
    }

    /// True when a redirect from `from` to `to` may be followed.
    static func follows(_ redirects: AllowedRedirects, from: URL?, to: URL?) -> Bool {
        switch redirects {
        case .any: return true
        case .none: return false
        case .sameHost:
            guard let from, let to, let a = origin(of: from), let b = origin(of: to) else { return false }
            return a == b
        }
    }

    /// The request a redirect is followed with, or nil when it is not followed. `URLSession` takes the
    /// key out of every request that follows a redirect. It goes along to the scheme, host and port
    /// that were asked, and to no other (specs/api/uploader.md#redirects-and-cookies).
    static func redirected(_ request: URLRequest, from original: URLRequest?, allowed: AllowedRedirects) -> URLRequest? {
        guard follows(allowed, from: original?.url, to: request.url) else { return nil }
        var request = request
        let sameHost = follows(.sameHost, from: original?.url, to: request.url)
        request.setValue(sameHost ? original?.value(forHTTPHeaderField: "Authorization") : nil, forHTTPHeaderField: "Authorization")
        return request
    }

    /// Scheme, host and port, with a WebSocket's scheme as the HTTP one it is opened with.
    private static func origin(of url: URL) -> String? {
        guard var scheme = url.scheme?.lowercased(), let host = url.host?.lowercased() else { return nil }
        if scheme == "ws" { scheme = "http" }
        if scheme == "wss" { scheme = "https" }
        let port = url.port ?? (scheme == "https" ? 443 : 80)
        return "\(scheme)://\(host):\(port)"
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void
    ) {
        lock.lock()
        let redirects = self.redirects
        lock.unlock()
        // Handing back nothing makes the redirect itself the answer, which is not a success.
        completionHandler(URLSessionNetwork.redirected(request, from: task.originalRequest, allowed: redirects))
    }

    func openSocket(_ url: URL, events: SocketEvents) -> Socket {
        let task = session.webSocketTask(with: url)
        let socket = URLSessionSocket(task: task, events: events)
        lock.lock()
        sockets[task.taskIdentifier] = socket
        lock.unlock()
        task.resume()
        socket.listen()
        return socket
    }

    func post(_ url: URL, publicApiKey: String, body: Data, timeout: TimeInterval, completion: @escaping (Result<Int, Error>) -> Void) {
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("application/x-ndjson", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(publicApiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = body
        let task = session.dataTask(with: request) { _, response, error in
            if let error {
                completion(.failure(error))
            } else {
                completion(.success((response as? HTTPURLResponse)?.statusCode ?? 0))
            }
        }
        task.resume()
        // A request that has no answer in time has failed, however slowly its bytes still move.
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout) { task.cancel() }
    }

    private func socket(of task: URLSessionTask, remove: Bool) -> URLSessionSocket? {
        lock.lock()
        defer { lock.unlock() }
        return remove ? sockets.removeValue(forKey: task.taskIdentifier) : sockets[task.taskIdentifier]
    }

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        socket(of: webSocketTask, remove: false)?.events.opened()
    }

    func urlSession(
        _ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?
    ) {
        socket(of: webSocketTask, remove: true)?.lose()
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        socket(of: task, remove: true)?.lose()
    }
}

final class URLSessionSocket: Socket, @unchecked Sendable {
    let events: SocketEvents
    private let task: URLSessionWebSocketTask
    private let lock = NSLock()
    /// Messages handed to the task that it has not sent yet.
    private var unsent = 0
    private var closing = false
    private var ended = false
    private var lost = false

    init(task: URLSessionWebSocketTask, events: SocketEvents) {
        self.task = task
        self.events = events
    }

    func listen() {
        task.receive { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(.string(let text)):
                self.events.message(text)
                self.listen()
            case .success:
                self.listen()
            case .failure:
                // The task ends with an error of its own, which the session reports.
                break
            }
        }
    }

    func send(_ text: String) -> Bool {
        lock.lock()
        if closing || ended {
            lock.unlock()
            return false
        }
        unsent += 1
        lock.unlock()
        task.send(.string(text)) { [weak self] error in
            guard let self else { return }
            self.lock.lock()
            self.unsent -= 1
            let finish = self.closing && self.unsent == 0 && !self.ended
            if finish { self.ended = true }
            self.lock.unlock()
            if finish { self.task.cancel(with: .normalClosure, reason: nil) }
            if error != nil { self.task.cancel() }
        }
        return true
    }

    func close() {
        lock.lock()
        closing = true
        let finish = unsent == 0 && !ended
        if finish { ended = true }
        lock.unlock()
        if finish { task.cancel(with: .normalClosure, reason: nil) }
    }

    func cancel() {
        lock.lock()
        closing = true
        ended = true
        lock.unlock()
        task.cancel()
    }

    /// Tells the uploader once that the socket is gone, unless the uploader closed it itself.
    func lose() {
        lock.lock()
        let tell = !lost && !closing
        lost = true
        ended = true
        lock.unlock()
        if tell { events.lost() }
    }
}
