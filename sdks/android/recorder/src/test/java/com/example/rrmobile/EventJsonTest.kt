package com.example.rrmobile

import org.junit.Assert.assertEquals
import org.junit.Test

class EventJsonTest {
    @Test
    fun writesTheEnvelopeInOrder() {
        val event = Event(4, linkedMapOf("href" to "Checkout", "width" to 411f, "height" to 891.4f), 1765432100000)
        assertEquals(
            """{"type":4,"data":{"href":"Checkout","width":411,"height":891.4},"timestamp":1765432100000}""",
            event.toJson(),
        )
    }

    @Test
    fun escapesText() {
        val event = Event(2, mapOf("text" to "a \"b\"\n\\c\u0001"), 0)
        assertEquals("""{"type":2,"data":{"text":"a \"b\"\n\\c\u0001"},"timestamp":0}""", event.toJson())
    }

    @Test
    fun writesListsBooleansAndNull() {
        val event = Event(3, linkedMapOf("list" to listOf(1, 2.5, true), "gone" to null, "lineBreaks" to emptyList<Int>()), 0)
        assertEquals("""{"type":3,"data":{"list":[1,2.5,true],"gone":null,"lineBreaks":[]},"timestamp":0}""", event.toJson())
    }
}
