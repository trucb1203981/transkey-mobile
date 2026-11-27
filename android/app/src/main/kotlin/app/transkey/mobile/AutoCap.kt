package app.transkey.mobile

/**
 * The rule for the automatic capital at a sentence start.
 *
 * Mirrored by ios/TransKeyKeyboard/AutoCap.swift: keep the two in sync.
 */
internal object AutoCap {
    /**
     * Marks that open a quote or a sentence: the sentence starts after them.
     * Square and curly brackets are left out on purpose: at a line start they
     * mostly open a placeholder, a checkbox or code, not prose.
     */
    const val OPENERS = "'\"(‘“«„¿¡"

    /** How much text before the caret the keyboard reads for [isSentenceStart]. */
    const val LOOKBEHIND = 32

    /**
     * True when the caret in [before] (the text left of it) sits at a sentence
     * start: an empty field, after a newline, or after a sentence end and
     * spaces. The caret must be at a word start, so typing inside a word never
     * capitalises. An opening quote or bracket right before the caret is
     * looked through ("(Hello", ". 'Twas"), while the apostrophe of "don't"
     * is not, because the text before it is not a sentence start.
     *
     * [truncated] says [before] is only the tail of a longer text: running out
     * of it then proves nothing about the start of the field.
     */
    fun isSentenceStart(before: CharSequence, truncated: Boolean = false): Boolean {
        val text = before.trimEnd { it in OPENERS }
        if (text.isEmpty()) return !truncated
        val last = text.last()
        if (last == '\n' || last == '\r') return true
        if (last != ' ') return false // inside a word
        val trimmed = text.trimEnd(' ')
        if (trimmed.isEmpty()) return !truncated // only spaces back to the start
        val c = trimmed.last()
        return c == '.' || c == '!' || c == '?' || c == '\n' || c == '\r'
    }

    /** True when [typed], the text one key just inserted, is one opener. */
    fun isOpener(typed: CharSequence): Boolean = typed.length == 1 && typed[0] in OPENERS
}
