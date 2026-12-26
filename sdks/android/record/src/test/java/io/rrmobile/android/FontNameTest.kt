package io.rrmobile.android

import io.rrmobile.android.internal.recorder.FontName
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.ByteArrayOutputStream
import java.io.DataOutputStream
import java.nio.ByteBuffer

/** The family name is read from a font file's `name` table. These fonts hold nothing but that table. */
class FontNameTest {
    private class Name(
        val platform: Int,
        val encoding: Int,
        val language: Int,
        val id: Int,
        val text: String,
    )

    private fun nameTable(names: List<Name>): ByteArray {
        val strings = ByteArrayOutputStream()
        val records = ByteArrayOutputStream()
        val out = DataOutputStream(records)
        for (name in names) {
            val bytes = name.text.toByteArray(if (name.platform == 1) Charsets.ISO_8859_1 else Charsets.UTF_16BE)
            for (value in listOf(name.platform, name.encoding, name.language, name.id, bytes.size, strings.size())) out.writeShort(value)
            strings.write(bytes)
        }
        val table = ByteArrayOutputStream()
        DataOutputStream(table).apply {
            writeShort(0)
            writeShort(names.size)
            writeShort(6 + 12 * names.size)
        }
        table.write(records.toByteArray())
        table.write(strings.toByteArray())
        return table.toByteArray()
    }

    /** One font: the header, a table that is not the name table, and the name table. */
    private fun font(
        names: List<Name>,
        at: Int = 0,
    ): ByteArray {
        val table = nameTable(names)
        val bytes = ByteArrayOutputStream()
        DataOutputStream(bytes).apply {
            writeInt(0x00010000)
            writeShort(2)
            writeShort(0)
            writeShort(0)
            writeShort(0)
            writeInt(0x68656164)
            writeInt(0)
            writeInt(0)
            writeInt(0) // 'head', not read
            writeInt(0x6e616d65)
            writeInt(0)
            writeInt(at + 12 + 32)
            writeInt(table.size) // 'name'
        }
        bytes.write(table)
        return bytes.toByteArray()
    }

    @Test
    fun readsTheEnglishFamilyName() {
        val bytes =
            font(
                listOf(
                    Name(3, 1, 0x407, 1, "Roboto Deutsch"),
                    Name(3, 1, 0x409, 4, "Roboto Regular"),
                    Name(3, 1, 0x409, 1, "Roboto"),
                ),
            )
        assertEquals("Roboto", FontName.read(ByteBuffer.wrap(bytes), 0))
    }

    @Test
    fun prefersTheFamilyAllWeightsShare() {
        val bytes = font(listOf(Name(3, 1, 0x409, 1, "Noto Serif Light"), Name(3, 1, 0x409, 16, "Noto Serif")))
        assertEquals("Noto Serif", FontName.read(ByteBuffer.wrap(bytes), 0))
    }

    @Test
    fun readsAnOldMacName() {
        val bytes = font(listOf(Name(1, 0, 0, 1, "Droid Sans Mono")))
        assertEquals("Droid Sans Mono", FontName.read(ByteBuffer.wrap(bytes), 0))
    }

    @Test
    fun readsOneFontOfACollection() {
        val header = ByteArrayOutputStream()
        val first = font(listOf(Name(3, 1, 0x409, 1, "First")), at = 20)
        val second = font(listOf(Name(3, 1, 0x409, 1, "Second")), at = 20 + first.size)
        DataOutputStream(header).apply {
            writeInt(0x74746366) // 'ttcf'
            writeInt(0x00010000)
            writeInt(2)
            writeInt(20)
            writeInt(20 + first.size)
        }
        val bytes = header.toByteArray() + first + second
        assertEquals("First", FontName.read(ByteBuffer.wrap(bytes), 0))
        assertEquals("Second", FontName.read(ByteBuffer.wrap(bytes), 1))
    }

    @Test
    fun aFileThatIsNotAFontHasNoName() {
        assertEquals(null, FontName.read(ByteBuffer.wrap(ByteArray(7)), 0))
        assertEquals(null, FontName.read(ByteBuffer.wrap("not a font file at all, just some text".toByteArray()), 0))
    }

    @Test
    fun theBufferIsLeftAsItWas() {
        val buffer = ByteBuffer.wrap(font(listOf(Name(3, 1, 0x409, 1, "Roboto"))))
        buffer.position(3)
        FontName.read(buffer, 0)
        assertEquals(3, buffer.position())
    }
}
