package com.example.rrmobile.uploader

import com.example.rrmobile.uploader.internal.Addresses
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AddressesTest {
    @Test
    fun theUsualForm() {
        val addresses = Addresses.of("https://host.example/recordings/{recordingId}/events/ws", "abc", "key_1")!!
        assertEquals("https://host.example/recordings/abc/events/ws?token=key_1", addresses.socket.toString())
        assertEquals("https://host.example/recordings/abc/events", addresses.post.toString())
        assertTrue(addresses.idInAddress)
    }

    @Test
    fun withoutAPlaceForTheRecordingId() {
        val addresses = Addresses.of("http://10.0.2.2:4100/ingest", "abc", "")!!
        assertEquals("http://10.0.2.2:4100/ingest?recordingId=abc", addresses.socket.toString())
        assertEquals("http://10.0.2.2:4100/ingest?recordingId=abc", addresses.post.toString())
        assertFalse(addresses.idInAddress)
    }

    @Test
    fun aWebSocketAddressIsReadAsHttp() {
        val addresses = Addresses.of("wss://host.example/r/{recordingId}/ws", "abc", "k")!!
        assertEquals("https://host.example/r/abc/ws?token=k", addresses.socket.toString())
        assertEquals("https://host.example/r/abc", addresses.post.toString())
    }

    @Test
    fun notAUrl() {
        assertNull(Addresses.of("host.example/recordings", "abc", "k"))
        assertNull(Addresses.of("ftp://host.example/{recordingId}", "abc", "k"))
    }
}
