package app.transkey.mobile

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AutoCapTest {
    @Test fun emptyFieldAndNewLineStartASentence() {
        assertTrue(AutoCap.isSentenceStart(""))
        assertTrue(AutoCap.isSentenceStart("line\n"))
        assertTrue(AutoCap.isSentenceStart("   "))
    }

    @Test fun afterASentenceEndAndASpace() {
        assertTrue(AutoCap.isSentenceStart("Hi. "))
        assertTrue(AutoCap.isSentenceStart("Hi!  "))
        assertTrue(AutoCap.isSentenceStart("Hi? "))
    }

    @Test fun neverInsideAWordOrASentence() {
        assertFalse(AutoCap.isSentenceStart("Hi"))
        assertFalse(AutoCap.isSentenceStart("Hi."))
        assertFalse(AutoCap.isSentenceStart("Hi there "))
        assertFalse(AutoCap.isSentenceStart("Hi, "))
    }

    @Test fun anOpeningQuoteOrBracketKeepsTheCapital() {
        assertTrue(AutoCap.isSentenceStart("'"))
        assertTrue(AutoCap.isSentenceStart("\""))
        assertTrue(AutoCap.isSentenceStart("("))
        assertTrue(AutoCap.isSentenceStart("“"))
        assertTrue(AutoCap.isSentenceStart("Hi. '"))
        assertTrue(AutoCap.isSentenceStart("Hi. (\""))
        assertTrue(AutoCap.isSentenceStart("line\n«"))
    }

    @Test fun spanishOpeningMarksKeepTheCapital() {
        assertTrue(AutoCap.isSentenceStart("¿"))
        assertTrue(AutoCap.isSentenceStart("Hola. ¡"))
    }

    @Test fun squareAndCurlyBracketsAreNotSentenceOpeners() {
        assertFalse(AutoCap.isSentenceStart("["))
        assertFalse(AutoCap.isSentenceStart("Hi. {"))
        assertFalse(AutoCap.isOpener("["))
        assertTrue(AutoCap.isOpener("("))
        assertFalse(AutoCap.isOpener("(("))
    }

    @Test fun aTruncatedWindowNeverProvesTheFieldStart() {
        // Only the tail of a longer text: spaces and openers all the way back.
        assertFalse(AutoCap.isSentenceStart("       (", truncated = true))
        assertFalse(AutoCap.isSentenceStart("((((((((", truncated = true))
        assertTrue(AutoCap.isSentenceStart("       (", truncated = false))
        // A sentence end inside the window still counts.
        assertTrue(AutoCap.isSentenceStart("end.   (", truncated = true))
    }

    @Test fun aWindowsLineBreakStartsASentence() {
        assertTrue(AutoCap.isSentenceStart("line\r\n"))
        assertTrue(AutoCap.isSentenceStart("line\r\n("))
    }

    @Test fun anApostropheInsideAWordIsNotASentenceStart() {
        assertFalse(AutoCap.isSentenceStart("don'"))
        assertFalse(AutoCap.isSentenceStart("o'"))
        assertFalse(AutoCap.isSentenceStart("Hi. don'"))
    }

    @Test fun aQuoteInTheMiddleOfASentenceDoesNotCapitalise() {
        assertFalse(AutoCap.isSentenceStart("he said \""))
        assertFalse(AutoCap.isSentenceStart("see ("))
        // A closing quote: the sentence has not ended with a space yet.
        assertFalse(AutoCap.isSentenceStart("\"Hi.\""))
    }
}
