package io.rrmobile.demo.views.catalog.scrolling

import android.os.Parcelable
import androidx.lifecycle.ViewModel

/**
 * What the user did in the section, kept while the activity is made again after a change of
 * setting. Views with an ID keep their own state (a list's place, a pager's page); this holds the
 * rest: the rows of the lists that change, the result lines and the choices.
 */
class ScrollingState : ViewModel() {

    // SCR-02: the rows of the list, and the number the next added row gets.
    var changeItems: List<Int> = listOf(1, 2, 3, 4)
    var nextChangeItem = 5

    // SCR-03: where each shelf was scrolled to, by the shelf's name.
    val shelfPlaces = mutableMapOf<String, Parcelable?>()

    // SCR-09: the first item on screen of each carousel, by the carousel's ID.
    val carouselPlaces = mutableMapOf<Int, Int>()

    // SCR-10: how many times the list was refreshed.
    var refreshes = 0

    // SCR-11: the rows that were not swiped away, what happened last, and whether the card is gone.
    var swipeRows: List<String> = SwipeRows
    var swipeLast = NothingSwiped
    var cardThrownAway = false

    // SCR-13: the chosen overscroll effect and fling.
    var overscroll = 0
    var fling = 0

    // SCR-V01: whether the list was cleared, and the row that was tapped last.
    var listCleared = false
    var listTapped: String? = null

    // SCR-V02: the product that was tapped last.
    var expandableTapped: String? = null

    // SCR-V07: whether the ten more rows are in the list.
    var moreLoaded = false

    companion object {
        val SwipeRows = listOf("Order 1042", "Order 1043", "Order 1044", "Order 1045")
        const val NothingSwiped = "Nothing swiped yet"
    }
}
