import Foundation

/// Where one recording's events go (specs/api/uploader.md#addresses).
struct Addresses: Equatable {
    /// The WebSocket address, with the key as `token`.
    let socket: URL
    let post: URL
    /// False when the recording ID travels as a query parameter, because `serverUrl` had no place for it.
    let idInAddress: Bool

    /// Nil when `serverUrl` is not an http, https, ws or wss URL.
    init?(serverUrl: String, recordingId: String, publicApiKey: String) {
        var text = serverUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        text = text.replacingOccurrences(of: "{recordingId}", with: recordingId)
            .replacingOccurrences(of: "%7BrecordingId%7D", with: recordingId)
        idInAddress = text.contains(recordingId)

        guard var parts = URLComponents(string: text), let host = parts.host, !host.isEmpty else { return nil }
        let secure: Bool
        switch parts.scheme?.lowercased() {
        case "http", "ws": secure = false
        case "https", "wss": secure = true
        default: return nil
        }

        var items = parts.percentEncodedQueryItems ?? []
        items.removeAll { $0.name == "token" }
        if !idInAddress {
            items.removeAll { $0.name == "recordingId" }
            items.append(URLQueryItem(name: "recordingId", value: recordingId))
        }

        var postParts = parts
        postParts.scheme = secure ? "https" : "http"
        var path = postParts.percentEncodedPath
        if path.hasSuffix("/ws") { path.removeLast(3) }
        postParts.percentEncodedPath = path.isEmpty ? "/" : path
        postParts.percentEncodedQueryItems = items.isEmpty ? nil : items

        parts.scheme = secure ? "wss" : "ws"
        if !publicApiKey.isEmpty {
            items.append(URLQueryItem(name: "token", value: Addresses.encoded(publicApiKey)))
        }
        parts.percentEncodedQueryItems = items.isEmpty ? nil : items

        guard let socket = parts.url, let post = postParts.url else { return nil }
        self.socket = socket
        self.post = post
    }

    /// A value as it is written in a query.
    private static func encoded(_ value: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}
