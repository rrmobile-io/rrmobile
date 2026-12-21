import Foundation
import RRMobileRecorder

/// The record plugins of JavaScript (specs/platforms/react-native.md, "Record plugins"). Their
/// observers run in JavaScript, and each payload comes back through the Turbo Module's
/// `addPluginEvent(recording, plugin, payload)`.
///
/// Each plugin is handed to the SDK as a `RecordPlugin` whose observer keeps the SDK's callback here,
/// by the JavaScript recording's number and the plugin's index. The SDK calls the observer on its own
/// queue a moment after the recording starts, so a payload that comes first waits in a short queue
/// and is added once the observer has run. The uploader's recordings come through here too: their
/// numbers are given by the same JavaScript code, and the uploader's recorder calls the observers
/// again when it starts a new recording with the same options.
///
/// Any thread. A callback is called with the lock held, so the payloads of a plugin are added in the
/// order they came; the SDK's callback only queues the event.
public final class RRMobileRNPlugins: @unchecked Sendable {
    public static let shared = RRMobileRNPlugins()

    /// The most payloads kept for a plugin whose observer has not run yet. Older ones are dropped.
    static let pendingLimit = 64

    private struct Key: Hashable {
        let recording: Int
        let index: Int
    }

    private struct Observed {
        let callback: RecordPlugin.Callback
        let generation: Int
    }

    private let lock = NSLock()
    private var observed: [Key: Observed] = [:]
    private var pending: [Key: [JSONValue]] = [:]
    private var known: Set<Key> = []
    private var nextGeneration = 1

    init() {}

    /// The `RecordPlugin` the SDK gets for plugin `index` of the recording `recording`.
    public func plugin(name: String, options: JSONValue, recording: Int, index: Int) -> RecordPlugin {
        let key = Key(recording: recording, index: index)
        lock.lock()
        known.insert(key)
        lock.unlock()
        return RecordPlugin(name: name, options: options, observer: { [weak self] callback, _, _ in
            guard let self else { return {} }
            let generation = self.observe(key, callback)
            return { [weak self] in self?.unobserve(key, generation) }
        })
    }

    /// Adds a payload of plugin `index` of the recording `recording`.
    public func add(recording: Int, index: Int, payload: JSONValue) {
        let key = Key(recording: recording, index: index)
        lock.lock()
        defer { lock.unlock() }
        if let observed = observed[key] {
            observed.callback(payload)
        } else if known.contains(key) {
            var queue = pending[key] ?? []
            queue.append(payload)
            if queue.count > Self.pendingLimit { queue.removeFirst(queue.count - Self.pendingLimit) }
            pending[key] = queue
        }
    }

    /// Forgets every plugin of the recording `recording`, when JavaScript stops it.
    public func forget(recording: Int) {
        lock.lock()
        defer { lock.unlock() }
        observed = observed.filter { $0.key.recording != recording }
        pending = pending.filter { $0.key.recording != recording }
        known = known.filter { $0.recording != recording }
    }

    private func observe(_ key: Key, _ callback: @escaping RecordPlugin.Callback) -> Int {
        lock.lock()
        defer { lock.unlock() }
        let generation = nextGeneration
        nextGeneration += 1
        // A recording JavaScript has stopped already: its observer adds nothing.
        guard known.contains(key) else { return generation }
        observed[key] = Observed(callback: callback, generation: generation)
        for payload in pending.removeValue(forKey: key) ?? [] { callback(payload) }
        return generation
    }

    /// The SDK stopped the recording the observer was called for. A newer observer of the same plugin,
    /// as when the uploader starts a new recording, is kept.
    private func unobserve(_ key: Key, _ generation: Int) {
        lock.lock()
        defer { lock.unlock() }
        if observed[key]?.generation == generation { observed[key] = nil }
    }
}
