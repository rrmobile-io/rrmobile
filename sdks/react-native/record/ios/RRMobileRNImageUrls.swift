import Foundation

/// Takes query parameters out of an image URL, as the option `imageUrlParamsToRemove` asks
/// (specs/platforms/react-native.md, "Options in TypeScript", rule 4). The SDK calls it from the iOS
/// SDK's `transformImageUrlFn`, on the main thread, without JavaScript.
enum RRMobileRNImageUrls {
    /// `url` without the query parameters named in `names`, which match whatever their case. `*`
    /// takes out the whole query and fragment. Only an http or https address is changed; the rest of
    /// it, and the parameters kept, stay as they were written.
    static func removeParams(_ url: String, names: [String]) -> String {
        let lower = url.lowercased()
        guard !names.isEmpty, lower.hasPrefix("http://") || lower.hasPrefix("https://") else { return url }
        let fragmentAt = url.firstIndex(of: "#") ?? url.endIndex
        guard let queryAt = url[..<fragmentAt].firstIndex(of: "?") else { return url }
        let base = String(url[..<queryAt])
        if names.contains("*") { return base }
        let removed = Set(names.map { $0.lowercased() })
        let kept = url[url.index(after: queryAt)..<fragmentAt].split(separator: "&").filter { pair in
            let raw = String(pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).first ?? "")
            let name = (raw.replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? raw).lowercased()
            return !removed.contains(name)
        }
        let query = kept.isEmpty ? "" : "?" + kept.joined(separator: "&")
        return base + query + String(url[fragmentAt...])
    }
}
