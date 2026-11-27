import Foundation

/// The rule for the automatic capital at a sentence start.
///
/// Swift port of android/.../AutoCap.kt: keep the two in sync.
enum AutoCap {
    /// Marks that open a quote or a sentence: the sentence starts after them.
    /// Square and curly brackets are left out on purpose: at a line start they
    /// mostly open a placeholder, a checkbox or code, not prose.
    static let openers: Set<Character> = [
        "'", "\"", "(", "\u{2018}", "\u{201C}", "\u{00AB}", "\u{201E}", "\u{00BF}", "\u{00A1}",
    ]

    /// True when the caret in `before` (the text left of it) sits at a
    /// sentence start: an empty field, after a newline, or after a sentence
    /// end and spaces. The caret must be at a word start, so typing inside a
    /// word never capitalises. An opening quote or bracket right before the
    /// caret is looked through ("(Hello", ". 'Twas"), while the apostrophe of
    /// "don't" is not, because the text before it is not a sentence start.
    static func isSentenceStart(_ before: String) -> Bool {
        var text = Substring(before)
        while let last = text.last, openers.contains(last) { text.removeLast() }
        guard let last = text.last else { return true }
        if last.isNewline { return true }
        if last != " " { return false } // inside a word
        while text.last == " " { text.removeLast() }
        guard let end = text.last else { return true } // only spaces back to the start
        return end == "." || end == "!" || end == "?" || end.isNewline
    }

    /// The same question asked of a text proxy, which may report nothing
    /// before the caret (`before` nil or empty). That happens in an empty
    /// field and at the very start of the text, but some hosts also report
    /// nothing for a moment while the field holds text. So "nothing before"
    /// counts as a sentence start only when something else says so:
    /// - `knownStart`: the keyboard itself just typed a line break or ". ";
    /// - the field is empty;
    /// - a selection is about to be replaced (select all, then type);
    /// - text is reported after the caret, so the caret is at its start.
    /// With text in the field and nothing reported anywhere the position is
    /// unknown, and a capital in the middle of a sentence is worse than a
    /// missing one. Text that IS reported always wins over `knownStart`: in
    /// a single-line field the return key inserts nothing.
    static func isSentenceStart(
        before: String?, after: String?, selected: String?, hasText: Bool, knownStart: Bool
    ) -> Bool {
        if let before, !before.isEmpty { return isSentenceStart(before) }
        if knownStart || !hasText { return true }
        if !(selected ?? "").isEmpty { return true }
        return !(after ?? "").isEmpty
    }

    /// True when `typed`, the text one key just inserted, is one opener.
    static func isOpener(_ typed: String) -> Bool {
        typed.count == 1 && openers.contains(typed[typed.startIndex])
    }
}
