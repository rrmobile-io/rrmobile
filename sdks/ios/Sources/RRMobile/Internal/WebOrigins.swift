import Foundation

/// The `allowedOrigins` of a recorded web view (specs/api/web-views.md#options). A rule is
/// `scheme://host[:port]`, with `http` or `https` as its scheme. A host that starts with `*.` matches
/// its subdomains but not itself, and a rule with no port matches the scheme's default port.
struct WebOrigins: Equatable {
    struct Rule: Hashable {
        let scheme: String
        let host: String
        let subdomains: Bool
        let port: Int

        func matches(scheme: String, host: String, port: Int) -> Bool {
            self.scheme == scheme && self.port == port && (subdomains ? host.hasSuffix("." + self.host) : host == self.host)
        }

        var json: JSONValue {
            ["scheme": .string(scheme), "host": .string(host), "subdomains": .bool(subdomains), "port": .number(Double(port))]
        }
    }

    struct Invalid: Error {
        let text: String
    }

    let rules: [Rule]

    /// Whether a page at this address has a listed origin.
    func matches(_ url: URL?) -> Bool {
        guard let url, let scheme = url.scheme?.lowercased(), let host = url.host else { return false }
        return matches(scheme: scheme, host: host, port: url.port ?? 0)
    }

    /// Whether an origin is listed. WebKit gives a port of 0 for the scheme's own port.
    func matches(scheme: String, host: String, port: Int) -> Bool {
        let scheme = scheme.lowercased()
        var host = host.lowercased()
        if host.hasPrefix("["), host.hasSuffix("]") { host = String(host.dropFirst().dropLast()) }
        let port = port > 0 ? port : WebOrigins.defaultPort(scheme)
        return rules.contains { $0.matches(scheme: scheme, host: host, port: port) }
    }

    /// The rules, or the reason the list cannot be used.
    static func parse(_ origins: [String]) -> Result<WebOrigins, Invalid> {
        guard !origins.isEmpty else { return .failure(Invalid(text: "allowedOrigins must not be empty")) }
        var rules: [Rule] = []
        for origin in origins {
            if origin.trimmingCharacters(in: .whitespaces) == "*" {
                return .failure(Invalid(text: "allowedOrigins must not hold * alone; list the origins to record"))
            }
            guard let rule = rule(origin) else {
                return .failure(Invalid(text: "not an origin in allowedOrigins: \(origin). An origin is a scheme, a host and an optional port, such as https://shop.example.com"))
            }
            if !rules.contains(rule) { rules.append(rule) }
        }
        return .success(WebOrigins(rules: rules))
    }

    private static func rule(_ origin: String) -> Rule? {
        guard let separator = origin.range(of: "://"), separator.lowerBound > origin.startIndex else { return nil }
        let scheme = origin[..<separator.lowerBound].lowercased()
        guard scheme == "http" || scheme == "https" else { return nil }
        var rest = String(origin[separator.upperBound...])
        guard !rest.isEmpty, !rest.contains(where: { "/?#@".contains($0) || $0.isWhitespace }) else { return nil }
        let subdomains = rest.hasPrefix("*.")
        if subdomains { rest.removeFirst(2) }
        let host: String
        var port = defaultPort(scheme)
        if rest.hasPrefix("[") {
            guard let end = rest.firstIndex(of: "]") else { return nil }
            host = String(rest[rest.index(after: rest.startIndex)..<end])
            let after = rest[rest.index(after: end)...]
            if !after.isEmpty {
                guard after.hasPrefix(":"), let given = Int(after.dropFirst()) else { return nil }
                port = given
            }
        } else if let colon = rest.lastIndex(of: ":") {
            host = String(rest[..<colon])
            guard let given = Int(rest[rest.index(after: colon)...]) else { return nil }
            port = given
        } else {
            host = rest
        }
        guard !host.isEmpty, !host.contains("*"), (1...65535).contains(port) else { return nil }
        return Rule(scheme: scheme, host: host.lowercased(), subdomains: subdomains, port: port)
    }

    static func defaultPort(_ scheme: String) -> Int {
        switch scheme {
        case "http": return 80
        case "https": return 443
        default: return -1
        }
    }
}
