import Foundation

extension Uploader {
  /// The least a wait or a time limit among the options may be, in milliseconds.
  static let leastWait = 1_000

  /// A number below the least it may be is replaced by the option's default, and named
  /// (specs/api/uploader.md#options).
  static func valid(_ given: UploadOptions) -> (UploadOptions, invalid: [String]) {
    var options = given
    var invalid: [String] = []
    let defaults = UploadOptions(serverUrl: given.serverUrl, publicApiKey: given.publicApiKey)
    func check(_ name: String, _ key: WritableKeyPath<UploadOptions, Int>, least: Int) {
      guard options[keyPath: key] < least else { return }
      invalid.append(
        "\(name) must be \(least) or more, but is \(options[keyPath: key]); using the default")
      options[keyPath: key] = defaults[keyPath: key]
    }
    check("sessionTimeout", \.sessionTimeout, least: 0)
    check("maxQueueBytes", \.maxQueueBytes, least: 1)
    check("sendInterval", \.sendInterval, least: leastWait)
    check("maxRetryInterval", \.maxRetryInterval, least: leastWait)
    check("requestTimeout", \.requestTimeout, least: leastWait)
    check("maxRequestBytes", \.maxRequestBytes, least: 1)
    check("maxSocketMessageBytes", \.maxSocketMessageBytes, least: 1)
    return (options, invalid)
  }
}
