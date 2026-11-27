package app.transkey.mobile

import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * Which popup cell ends up under the finger. Keys are 100 wide on a 1000 wide
 * keyboard; a finger anywhere on the key (5 px inside each edge) must land on
 * the same cell, otherwise a small offset decides which letter is typed.
 */
class AccentPopupGeometryTest {
    private val cellW = 100f
    private val viewW = 1000f

    private fun cellUnder(fingerX: Float, keyCenter: Float, cells: Int, anchor: Int): Int =
        accentCellAt(fingerX, accentRowStartX(keyCenter, cellW, cells, anchor, viewW), cellW, cells)

    private fun cellsAcrossKey(keyCenter: Float, cells: Int, anchor: Int): Set<Int> =
        listOf(-45f, -20f, 0f, 20f, 45f).map { cellUnder(keyCenter + it, keyCenter, cells, anchor) }.toSet()

    @Test fun twoCellRowAnchoredOnTheVariantKeepsItUnderTheWholeKey() {
        // Uzbek s -> [s, ş] and c -> [c, ç].
        assertEquals(setOf(1), cellsAcrossKey(keyCenter = 250f, cells = 2, anchor = 1))
        assertEquals(setOf(1), cellsAcrossKey(keyCenter = 450f, cells = 2, anchor = 1))
    }

    @Test fun centredTwoCellRowSplitsUnderTheFinger() {
        // The behaviour the anchor replaces: left half base, right half variant.
        assertEquals(setOf(0, 1), cellsAcrossKey(keyCenter = 250f, cells = 2, anchor = -1))
    }

    @Test fun threeCellRowIsUnchangedByTheAnchor() {
        // Uzbek o -> [o, ö, oʻ]: centring the row and anchoring cell 1 agree.
        val centred = accentRowStartX(850f, cellW, 3, -1, viewW)
        val anchored = accentRowStartX(850f, cellW, 3, 1, viewW)
        assertEquals(centred, anchored, 0f)
        assertEquals(setOf(1), cellsAcrossKey(keyCenter = 850f, cells = 3, anchor = 1))
    }

    @Test fun punctuationAnchoredOnTheBaseKeepsTheBaseUnderTheWholeKey() {
        // Uzbek period -> [., ʼ]: a slightly long press still types a period.
        assertEquals(setOf(0), cellsAcrossKey(keyCenter = 750f, cells = 2, anchor = 0))
    }

    @Test fun rowClampedAtTheLeftEdgeReportsTheCellReallyUnderTheKey() {
        // First key of a row: the base cell cannot go left of the screen, so the
        // row shifts right and the key now sits under cell 0, not the anchor.
        assertEquals(0f, accentRowStartX(50f, cellW, 2, 1, viewW), 0f)
        assertEquals(0, cellUnder(50f, keyCenter = 50f, cells = 2, anchor = 1))
    }

    @Test fun rowClampedAtTheRightEdgeStaysInsideTheView() {
        val start = accentRowStartX(950f, cellW, 3, 0, viewW)
        assertEquals(700f, start, 0f)
        assertEquals(2, cellUnder(950f, keyCenter = 950f, cells = 3, anchor = 0))
    }
}
