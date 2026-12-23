import Foundation

/// Masks what was read, on the SDK's queue, before anything reaches `emit` (specs/api/privacy.md).
/// Blocking is decided while the UI is read, so that nothing of a blocked view is read at all.
struct Privacy {
    let options: RecordOptions
    private let keywords: Set<String>

    init(options: RecordOptions) {
        self.options = options
        keywords = Set(options.maskTextKeywords.map { $0.lowercased() })
    }

    func apply(to node: Node) {
        switch node.type {
        case .text: maskText(node)
        case .input: maskInput(node)
        case .image: transformImage(node)
        default: break
        }
        for child in node.children { apply(to: child) }
        // The native views inside what a guest shows are masked as any view is (feature spec 012, rule 33).
        for native in node.natives ?? [] { apply(to: native.node) }
    }

    private func maskText(_ node: Node) {
        // A text the screen cut short is matched in full. The whole text is not kept after that.
        let whole = node.wholeText
        node.wholeText = nil
        guard let text = node.text, !text.isEmpty else { return }
        if let kind = node.inputKind {
            maskToken(node, text: text, kind: kind)
            return
        }
        let masks = node.maskDecision ?? (matchesKeyword(node.identifier) || matchesKeyword(node.otherIdentifier) || matchesPattern(whole ?? text))
        let glyphs = node.glyphs
        node.glyphs = nil
        guard masks else {
            // The letters of an icon font are a drawing of their outlines, where the text is not masked:
            // the replay has no such font (feature spec 009, rule 34).
            if let glyphs { draw(glyphs, in: node) }
            return
        }
        let info = ViewInfo(kind: .text, inputKind: nil, isPassword: false, identifier: node.identifier)
        let masked = options.maskTextFn?(text, info) ?? Privacy.maskText(text)
        guard masked != text else { return }
        if masked.utf16.count != text.utf16.count {
            node.lineBreaks = nil
            node.spans = nil
            node.inline = nil
        }
        node.text = masked
        node.masked = true
        // A picture among masked letters is an empty box, as a picture in a masked view is.
        node.inline?.forEach { box in box.children.forEach { $0.src = nil } }
    }

    /// Turns a text into the image of its letters' outlines. Of the text's style only what any
    /// wireframe has is kept.
    private func draw(_ glyphs: Glyphs, in node: Node) {
        var style = Style()
        style.opacity = node.style.opacity
        style.transform = node.style.transform
        style.blur = node.style.blur
        node.type = .image
        node.frame = glyphs.frame.offsetBy(dx: node.frame.minX, dy: node.frame.minY)
        node.style = style
        node.text = nil
        node.lineBreaks = nil
        node.spans = nil
        node.inline = nil
        node.vector = glyphs.vector
        node.fit = "fill"
    }

    /// A network picture's URL can carry a token. The app's function sees it before it is recorded
    /// (specs/api/privacy.md#image-urls).
    private func transformImage(_ node: Node) {
        guard node.hasNetworkSrc, let src = node.src else { return }
        if node.maskDecision == true {
            // In a masked view a picture is an empty image box, as an icon is there. The function is not asked.
            node.src = nil
            return
        }
        guard let transform = options.transformImageUrlFn else { return }
        let info = ViewInfo(kind: .image, inputKind: nil, isPassword: false, identifier: node.identifier)
        // What the function returns is held to the same rule as the marker's URL: a network address, never pixels.
        if let url = transform(src, info), TreeReader.networkAddress(url) != nil {
            node.src = url
        } else {
            // The function kept the address back: a placeholder, and nothing about the picture.
            node.type = .placeholder
            node.label = "image"
            node.src = nil
            node.fit = nil
        }
    }

    /// The text of a search token is a part of the field's value, and is masked as the value is
    /// (specs/platforms/ios.md#inputs, rule 7).
    private func maskToken(_ node: Node, text: String, kind: InputKind) {
        guard node.maskDecision ?? (options.maskAllInputs || options.maskInputOptions[kind] == true) else { return }
        let info = ViewInfo(kind: .input, inputKind: kind, isPassword: false, identifier: node.identifier)
        let masked = options.maskInputFn?(text, info) ?? Privacy.maskInput(text)
        guard masked != text else { return }
        if masked.utf16.count != text.utf16.count {
            node.lineBreaks = nil
            node.spans = nil
        }
        // A value is masked whole, the characters that hold pictures included, so no picture is kept.
        node.inline = nil
        node.text = masked
        node.masked = true
    }

    private func maskInput(_ node: Node) {
        guard let value = node.value, !value.isEmpty else { return }
        let kind = node.inputKind ?? .text
        // A password input is masked whatever is around it. Only an unmask marker on the input itself unmasks it.
        let masks = node.isPassword
            ? !node.unmaskedItself
            : (node.maskDecision ?? (options.maskAllInputs || options.maskInputOptions[kind] == true))
        guard masks else { return }
        let info = ViewInfo(kind: .input, inputKind: node.isPassword ? nil : kind, isPassword: node.isPassword, identifier: node.identifier)
        let masked = options.maskInputFn?(value, info) ?? Privacy.maskInput(value)
        guard masked != value else { return }
        node.value = masked
        node.masked = true
    }

    func matchesKeyword(_ identifier: String?) -> Bool {
        guard let identifier, !keywords.isEmpty else { return false }
        return Privacy.words(of: identifier).contains { keywords.contains($0) }
    }

    func matchesPattern(_ text: String) -> Bool {
        let range = NSRange(text.startIndex..., in: text)
        return options.maskTextPatterns.contains { $0.firstMatch(in: text, range: range) != nil }
    }

    /// `*` for every character that is not white space. The length in UTF-16 units stays the same,
    /// so line breaks and spans still fit.
    static func maskText(_ text: String) -> String {
        var out = ""
        for character in text {
            if character.isWhitespace || character == "\u{FFFC}" {
                out.append(character)
            } else {
                out += String(repeating: "*", count: character.utf16.count)
            }
        }
        return out
    }

    /// One `*` per character.
    static func maskInput(_ value: String) -> String {
        String(repeating: "*", count: value.count)
    }

    /// The words of an identifier, in lower case: a run of letters or a run of digits, and inside a run
    /// of letters a capital after a small letter starts a new word (specs/api/privacy.md#words-of-an-identifier).
    static func words(of identifier: String) -> [String] {
        var words: [String] = []
        var current = ""
        var previous: Character?
        func end() {
            if !current.isEmpty { words.append(current.lowercased()) }
            current = ""
        }
        for character in identifier {
            if character.isLetter {
                if let previous, previous.isNumber || (previous.isLowercase && character.isUppercase) { end() }
                current.append(character)
            } else if character.isNumber {
                if let previous, previous.isLetter { end() }
                current.append(character)
            } else {
                end()
            }
            previous = character
        }
        end()
        return words
    }
}
