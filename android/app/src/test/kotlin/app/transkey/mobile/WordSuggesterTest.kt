package app.transkey.mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class WordSuggesterTest {
    // Most common first, like the bundled lists.
    private val suggester = WordSuggester(
        listOf("the", "to", "this", "that", "help", "hello", "helmet", "there", "their", "where", "x"),
    )
    private val french = WordSuggester(listOf("de", "école", "écoute", "été", "est", "être", "ça"))
    private val german = WordSuggester(listOf("die", "Haus", "hat", "Häuser", "heute", "Straße"))

    private val uzbek = WordSuggester(
        listOf(
            "va", "Oʻzbekiston", "boʻlgan", "oʻzbek", "maʼlum", "maʼlumot", "gaz", "gʻalaba", "ota",
            "olib", "oʻlib", "oz", "oʻz",
        ),
        lang = "uz",
    )

    @Test fun uzbekTypedApostropheStaysInTheSuggestion() {
        assertEquals(listOf("gʻalaba"), uzbek.suggest("g'"))
        assertEquals(listOf("oʻlib"), uzbek.suggest("o'l"))
        assertEquals(listOf("olib", "oʻlib"), uzbek.suggest("ol"))
        // "o'z" is "oʻz" typed plainly: offer that spelling, never "oz".
        assertTrue("oʻz" in uzbek.suggest("o'z", 5))
        assertTrue("oz" !in uzbek.suggest("o'z", 5))
    }

    @Test fun uzbekOneCapitalAndAnApostropheIsNotAllCaps() {
        assertEquals("Oʻzbekiston", uzbek.suggest("O'").first())
        assertEquals("Gʻalaba", uzbek.suggest("G'").first())
    }

    @Test fun uzbekQuotedWordEndsAtItsClosingQuote() {
        assertEquals("", WordSuggester.trailingWord("'dunyo'", "uz"))
        assertEquals("", WordSuggester.trailingWord("u 'bog'", "uz"))
        assertEquals("ma'", WordSuggester.trailingWord("bu ma'", "uz"))
        assertEquals(listOf("maʼlum", "maʼlumot"), uzbek.suggest("ma'"))
    }

    @Test fun uzbekCaretBeforeAnApostropheIsInsideTheWord() {
        assertTrue(WordSuggester.continuesWord("'zbek", "uz"))
        assertTrue(WordSuggester.continuesWord("zbek", "uz"))
        assertTrue(!WordSuggester.continuesWord("' deb", "uz"))
        assertTrue(!WordSuggester.continuesWord("'est", "fr"))
        assertTrue(!WordSuggester.continuesWord("", "uz"))
    }

    @Test fun uzbekRestoresTheApostropheLettersWhateverWasTyped() {
        // The more common "Oʻzbekiston" completes the same letters and ranks first.
        assertEquals(listOf("Oʻzbekiston", "oʻzbek"), uzbek.suggest("ozbek"))
        assertEquals(listOf("Oʻzbekiston", "oʻzbek"), uzbek.suggest("o'zbek"))
        assertEquals(listOf("Oʻzbekiston", "oʻzbek"), uzbek.suggest("o‘zbek"))
        assertEquals("maʼlum", uzbek.suggest("ma'lum").first())
    }

    @Test fun uzbekCompletesAcrossAnApostrophe() {
        assertEquals(listOf("Oʻzbekiston", "oʻzbek"), uzbek.suggest("o'zb"))
        assertEquals(listOf("gʻalaba"), uzbek.suggest("g'"))
        assertEquals(listOf("maʼlum", "maʼlumot"), uzbek.suggest("mal"))
    }

    @Test fun uzbekKeepsTheTypedCase() {
        assertEquals("Boʻlgan", uzbek.suggest("Bol").first())
        assertEquals("OʻZBEKISTON", uzbek.suggest("O'ZB").first())
    }

    @Test fun uzbekCorrectWordGetsNoEchoOfItself() =
        assertTrue("oʻzbek" !in uzbek.suggest("oʻzbek"))

    @Test fun uzbekTrailingWordKeepsApostrophesInsideTheWord() {
        assertEquals("o'zbek", WordSuggester.trailingWord("men o'zbek", "uz"))
        assertEquals("o'", WordSuggester.trailingWord("men o'", "uz"))
        assertEquals("maʼ", WordSuggester.trailingWord("bu maʼ", "uz"))
        assertEquals("salom", WordSuggester.trailingWord("'salom", "uz"))
        // A plain apostrophe after another letter is a closing quote.
        assertEquals("", WordSuggester.trailingWord("'salom'", "uz"))
    }

    @Test fun apostrophesStillEndAWordOutsideUzbek() {
        assertEquals("est", WordSuggester.trailingWord("c'est", "fr"))
        assertEquals("est", WordSuggester.trailingWord("c'est"))
        assertTrue(!WordSuggester.isWordToken("c'est", "fr"))
        assertTrue(WordSuggester.isWordToken("o'zbek", "uz"))
        assertTrue(!WordSuggester.isWordToken("'zbek", "uz"))
    }

    @Test fun completesByFrequency() =
        assertEquals(listOf("help", "hello"), suggester.suggest("hel"))

    @Test fun neverReturnsTheTypedWord() =
        assertEquals(listOf("this"), suggester.suggest("thi"))

    @Test fun knownWordStillGetsLongerCompletions() =
        assertEquals(listOf("there", "their"), suggester.suggest("the"))

    @Test fun correctsTypoWhenNothingCompletes() =
        assertEquals("the", suggester.suggest("teh").first())

    @Test fun correctsAdjacentSwapInLongerWord() =
        assertEquals("where", suggester.suggest("wheer").first())

    @Test fun knownWordWithoutCompletionsGetsNothing() =
        assertTrue(suggester.suggest("helmet").isEmpty())

    @Test fun keepsCapitalisation() {
        assertEquals(listOf("Help", "Hello"), suggester.suggest("Hel"))
        assertEquals(listOf("HELP", "HELLO"), suggester.suggest("HEL"))
    }

    @Test fun rejectsNonWords() {
        assertTrue(suggester.suggest("").isEmpty())
        assertTrue(suggester.suggest("he1").isEmpty())
    }

    @Test fun singleLettersAreNotInTheList() =
        assertTrue(suggester.suggest("x").isEmpty())

    @Test fun maxIsRespected() =
        assertEquals(1, suggester.suggest("t", 1).size)

    // ---- accents and case (DE/FR/ES/IT/PT lists) ----

    @Test fun restoresAccentsOfAWordTypedWithout() =
        assertEquals("école", french.suggest("ecole").first())

    @Test fun completesThroughAccents() =
        assertEquals(listOf("école", "écoute"), french.suggest("eco"))

    @Test fun accentedTypingCompletesToo() =
        assertEquals(listOf("école", "écoute"), french.suggest("éco"))

    @Test fun capitalisedTypingCapitalisesAccentedWord() =
        assertEquals("École", french.suggest("Ecole").first())

    @Test fun correctlyAccentedWordGetsNoRestoration() =
        assertTrue(french.suggest("été").isEmpty())

    @Test fun germanNounKeepsItsCapital() {
        assertEquals(listOf("Haus", "Häuser"), german.suggest("hau"))
        assertEquals("Haus", german.suggest("haus").first())
    }

    @Test fun germanUmlautAndEszettWork() {
        assertEquals("Häuser", german.suggest("hauser").first())
        assertEquals("Straße", german.suggest("stras").first())
    }

    @Test fun eszettTypedAsDoubleSRestoresIt() {
        assertEquals("Straße", german.suggest("strasse").first())
        assertEquals("STRASSE", german.suggest("STRASS").first())
        assertTrue(german.suggest("Straße").isEmpty())
    }

    @Test fun ligatureTypedAsTwoLettersRestoresIt() {
        val fr = WordSuggester(listOf("cœur", "cœurs", "sœur"))
        assertEquals(listOf("cœur", "cœurs"), fr.suggest("coeur"))
        assertEquals("sœur", fr.suggest("soeur").first())
    }

    @Test fun trailingWordReadsLettersBeforeTheCaret() {
        assertEquals("hel", WordSuggester.trailingWord("say hel"))
        assertEquals("", WordSuggester.trailingWord("say hello "))
        assertEquals("Hi", WordSuggester.trailingWord("Hi"))
        assertEquals("école", WordSuggester.trailingWord("l'école"))
        assertEquals("", WordSuggester.trailingWord(""))
    }
}
