import Foundation

/// Whether requests are compressed, from one `start` to the next
/// (specs/api/uploader.md#compressed-requests).
final class Compression: @unchecked Sendable {
  /// A shorter body is sent as it is.
  static let leastBytes = 1_024

  private let lock = NSLock()
  private var on: Bool
  /// Called once, when the backend turns out not to read compressed requests.
  private let report: (String) -> Void

  init(wanted: Bool, report: @escaping (String) -> Void) {
    on = wanted
    self.report = report
  }

  func applies(to body: Data) -> Bool {
    lock.lock()
    defer { lock.unlock() }
    return on && body.count >= Compression.leastBytes
  }

  /// The backend answered a compressed request with `status`. True when it is to be sent again
  /// uncompressed.
  func refused(_ status: Int) -> Bool {
    // Bad Request and Unsupported Media Type.
    guard status == 400 || status == 415 else { return false }
    lock.lock()
    let first = on
    on = false
    lock.unlock()
    if first {
      report(
        "compressRequests: the backend answered a compressed request with \(status). Requests are sent uncompressed"
      )
    }
    return true
  }
}

enum Gzip {
  /// `data` as a gzip file (RFC 1952), or nil when it cannot be compressed. Foundation makes the
  /// compressed part, and has no call for what goes around it.
  static func pack(_ data: Data) -> Data? {
    guard let deflated = try? (data as NSData).compressed(using: .zlib) else { return nil }
    // The mark of gzip, deflate, no flags, no time, no word on the level or the system.
    var out = Data([0x1f, 0x8b, 8, 0, 0, 0, 0, 0, 0, 0xff])
    out.reserveCapacity(out.count + deflated.length + 8)
    out.append(deflated as Data)
    for number in [crc32(data), UInt32(truncatingIfNeeded: data.count)] {
      withUnsafeBytes(of: number.littleEndian) { out.append(contentsOf: $0) }
    }
    return out
  }

  static func crc32(_ data: Data) -> UInt32 {
    ~data.reduce(~UInt32(0)) { sum, byte in
      table[Int(UInt8(truncatingIfNeeded: sum) ^ byte)] ^ sum >> 8
    }
  }

  private static let table: [UInt32] = (0..<256).map { index in
    (0..<8).reduce(UInt32(index)) { value, _ in
      value & 1 == 1 ? 0xedb8_8320 ^ value >> 1 : value >> 1
    }
  }
}

/// Sends the requests of one recording.
final class Poster: @unchecked Sendable {
  private let network: Network
  private let scheduler: Scheduler
  private let addresses: Addresses
  private let options: UploadOptions
  private let compression: Compression

  init(
    network: Network, scheduler: Scheduler, addresses: Addresses, options: UploadOptions,
    compression: Compression
  ) {
    self.network = network
    self.scheduler = scheduler
    self.addresses = addresses
    self.options = options
    self.compression = compression
  }

  /// Sends `events` in one request. The completion gets what went wrong, or nil. It is never called
  /// from inside this call.
  func send(_ events: [Outgoing], completion: @escaping (String?) -> Void) {
    let body = Data(events.map(\.json).joined(separator: "\n").utf8)
    guard compression.applies(to: body) else {
      sendPlain(body, completion)
      return
    }
    // On the uploader's own queue: an event can be handed over on the main thread.
    scheduler.soon { [self] in
      guard let packed = Gzip.pack(body) else {
        sendPlain(body, completion)
        return
      }
      send(packed, compressed: true) { [self] result in
        // A backend that does not read gzip gets the same events again at once.
        if case .success(let status) = result, compression.refused(status) {
          sendPlain(body, completion)
        } else {
          completion(Poster.problem(result))
        }
      }
    }
  }

  private func sendPlain(_ body: Data, _ completion: @escaping (String?) -> Void) {
    send(body, compressed: false) { completion(Poster.problem($0)) }
  }

  private func send(
    _ body: Data, compressed: Bool, completion: @escaping (Result<Int, Error>) -> Void
  ) {
    network.post(
      addresses.post, publicApiKey: options.publicApiKey, body: body, compressed: compressed,
      timeout: TimeInterval(options.requestTimeout) / 1000, completion: completion)
  }

  private static func problem(_ result: Result<Int, Error>) -> String? {
    switch result {
    case .success(let status) where (200..<300).contains(status): return nil
    case .success(let status): return "the answer was \(status)"
    case .failure(let error): return error.localizedDescription
    }
  }
}
