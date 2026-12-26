import WebKit

/// What the pages say, and what they are answered.
extension WebViewRegistry {
  /// A document asks what to do: when it starts, and after each answer.
  func ask(_ message: WKScriptMessage, reply: @escaping Reply) {
    guard let webView = message.webView, let entry = entry(for: webView),
      listed(message.frameInfo, entry),
      let text = message.body as? String, case .object(let asked)? = JSONValue.parse(text),
      case .string(let kind)? = asked["t"], case .string(let id)? = asked["f"], !id.isEmpty,
      id.count <= 64
    else {
      reply(WebPageOptions.end, nil)
      return
    }
    switch kind {
    case "hello":
      if message.frameInfo.isMainFrame {
        hello(entry, id, reply)
      } else if around(asked["a"], entry) {
        frame(entry, id, reply)
      } else {
        reply(WebPageOptions.end, nil)
      }
    case "next":
      guard
        let frame = ([entry.top].compactMap { $0 } + entry.frames + entry.waiting).first(where: {
          $0.id == id
        })
      else {
        reply(WebPageOptions.end, nil)
        return
      }
      wait(frame, reply)
    default:
      reply(WebPageOptions.end, nil)
    }
  }

  /// An event or an error of a page.
  func receive(_ message: WKScriptMessage) {
    guard let webView = message.webView, let entry = entry(for: webView),
      listed(message.frameInfo, entry),
      let text = message.body as? String
    else { return }
    let isMainFrame = message.frameInfo.isMainFrame
    if text.hasPrefix(WebPages.eventPrefix) {
      // The bridge takes events only from the top frame (specs/platforms/ios.md#web-views, rule 3).
      if isMainFrame { pageEvent(entry, text) }
      return
    }
    guard case .object(let said)? = JSONValue.parse(text), said["t"] == .string("error") else {
      return
    }
    var reason = "A recorded page reported an error"
    if case .string(let given)? = said["m"], !given.isEmpty {
      reason = String(given.prefix(WebViewRegistry.maxErrorLength))
    }
    if entry.reported.count < WebViewRegistry.maxReported, entry.reported.insert(reason).inserted {
      report(.webView(reason))
    }
    if isMainFrame, said["left"] == .bool(true) { pageLeft(entry) }
  }

  /// WebKit tells the origin of the frame a message comes from, which a page cannot forge.
  private func listed(_ frame: WKFrameInfo, _ entry: Entry) -> Bool {
    let origin = frame.securityOrigin
    return entry.origins.matches(scheme: origin.protocol, host: origin.host, port: origin.port)
  }

  /// Whether every page around a frame is of an origin this web view lists. The script of a web view
  /// that shares its content controller lists the origins of the others too.
  private func around(_ origins: JSONValue?, _ entry: Entry) -> Bool {
    guard case .array(let list)? = origins, !list.isEmpty, list.count <= 16 else { return false }
    return list.allSatisfy { origin in
      guard case .string(let text) = origin else { return false }
      return entry.origins.matches(URL(string: text))
    }
  }

  /// A new document in the top frame. Frames of the page before it are gone.
  private func hello(_ entry: Entry, _ id: String, _ reply: @escaping Reply) {
    end(entry)
    let frame = Frame(id: id)
    frame.reply = reply
    entry.top = frame
    entry.started = false
    entry.away = false
    if let recording { send(frame, start(entry, in: recording)) }
  }

  /// A frame of another listed origin. It is recorded only while the top frame's page is.
  private func frame(_ entry: Entry, _ id: String, _ reply: @escaping Reply) {
    guard entry.frames.count + entry.waiting.count < WebViewRegistry.maxFrames else {
      reply(WebPageOptions.end, nil)
      return
    }
    let frame = Frame(id: id)
    frame.reply = reply
    if let recording, entry.started, !entry.away {
      entry.frames.append(frame)
      send(frame, start(entry, in: recording))
    } else {
      entry.waiting.append(frame)
    }
  }

  /// A document waits for what the SDK says next.
  private func wait(_ frame: Frame, _ reply: @escaping Reply) {
    frame.reply?(WebPageOptions.end, nil)
    frame.reply = nil
    if let pending = frame.pending {
      frame.pending = nil
      reply(pending, nil)
    } else {
      frame.reply = reply
    }
  }

  func send(_ frame: Frame, _ command: String) {
    if let reply = frame.reply {
      frame.reply = nil
      reply(command, nil)
    } else {
      frame.pending = command
    }
  }

  private func pageEvent(_ entry: Entry, _ text: String) {
    guard let recording, !entry.away else { return }
    if !entry.started {
      entry.started = true
      let start = start(entry, in: recording)
      for frame in entry.waiting { send(frame, start) }
      entry.frames += entry.waiting
      entry.waiting = []
    }
    switch entry.blocked {
    case nil:
      if entry.held.count < WebViewRegistry.maxHeld { entry.held.append((text, Recorder.now())) }
    case true?: break
    case false?: event(recording, entry, text, Recorder.now())
    }
  }

  /// The top frame's page stopped being recorded: its script failed.
  private func pageLeft(_ entry: Entry) {
    guard let recording else { return }
    switch entry.blocked {
    case nil:
      if entry.held.count < WebViewRegistry.maxHeld { entry.held.append((nil, Recorder.now())) }
    case true?: break
    case false?: failed(recording, entry)
    }
  }

  /// Emits `left` also when nothing of the page was shown: the script in it could not load or start.
  func failed(_ recording: Recorder.Session, _ entry: Entry) {
    guard let webView = entry.webView else { return }
    entry.id = WebViewRegistry.id(of: webView, in: recording)
    entry.shown = true
    left(recording, entry)
  }

  func event(
    _ recording: Recorder.Session, _ entry: Entry, _ message: String, _ timestamp: Int64
  ) {
    guard let webView = entry.webView else { return }
    let id = WebViewRegistry.id(of: webView, in: recording)
    entry.id = id
    entry.shown = true
    Recorder.shared.webEvent(recording, id: id, message: message, timestamp: timestamp)
  }

  /// The wireframe a web view's page events belong to: the guest's, for a web view inside what a guest
  /// shows (feature spec 012, rule 42).
  private static func id(of webView: WKWebView, in recording: Recorder.Session) -> Int {
    Guests.shared.webId(webView) ?? recording.ids.id(for: webView)
  }

  func left(_ recording: Recorder.Session, _ entry: Entry) {
    guard entry.shown, let id = entry.id else { return }
    entry.shown = false
    Recorder.shared.webLeft(recording, id: id)
  }
}
