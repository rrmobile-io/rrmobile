package io.rrmobile.android

import io.rrmobile.android.internal.ComposeReader
import io.rrmobile.android.internal.RECORD_VERSION
import io.rrmobile.android.internal.Toolkits
import io.rrmobile.android.internal.recorder.Recorder
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** How the recorder finds the reader of the artifact `record-compose` (feature spec 007, rule 40). */
class ReaderLookupTest {
    @Test
    fun aReaderOfAnotherVersionIsNotUsed() {
        // The stand-in beside this test has the name the recorder looks up, and another version.
        val found = Class.forName(ComposeReader.CLASS_NAME).getDeclaredConstructor().newInstance() as ComposeReader
        assertNotEquals(Recorder.SDK_VERSION, found.version)
        assertNull(Toolkits.composeReader)
    }

    @Test
    fun theVersionAReaderIsBuiltWithIsTheRecorders() {
        assertEquals(Recorder.SDK_VERSION, RECORD_VERSION)
    }
}
