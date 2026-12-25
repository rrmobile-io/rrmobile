package io.rrmobile.android.internal.recorder

import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.text.TextRunShaper
import android.os.Build
import android.util.Xml
import androidx.annotation.RequiresApi
import org.xmlpull.v1.XmlPullParser
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel

/**
 * Which font the device draws each font family with: the `fonts` object of a meta event
 * (specs/format/events.md#fonts). Only names are read, never a font's shapes.
 *
 * The answer cannot change while the process lives, so it is found once.
 */
internal object DeviceFonts {
    private val FAMILIES = listOf("sans-serif", "serif", "monospace", "cursive")

    @Volatile
    private var found: Map<String, String>? = null

    fun get(): Map<String, String> {
        found?.let { return it }
        val table = LinkedHashMap<String, String>()
        val listed by lazy(LazyThreadSafetyMode.NONE) { SystemFontList.read(FAMILIES) }
        for (family in FAMILIES) {
            val name =
                try {
                    if (Build.VERSION.SDK_INT >= 31) drawn(family) else listed[family]?.let(::nameIn)
                } catch (_: Throwable) {
                    null
                }
            if (!name.isNullOrBlank()) table[family] = name
        }
        found = table
        return table
    }

    /** Asks the system which font file draws a letter of [family], and reads that file's name. */
    @RequiresApi(31)
    private fun drawn(family: String): String? {
        // The default family is what a text with no family of its own is drawn with.
        val typeface = if (family == "sans-serif") Typeface.DEFAULT else Typeface.create(family, Typeface.NORMAL)
        val paint =
            Paint().apply {
                this.typeface = typeface
                textSize = 16f
            }
        val glyphs = TextRunShaper.shapeTextRun("a", 0, 1, 0, 1, 0f, 0f, false, paint)
        if (glyphs.glyphCount() == 0) return null
        val font = glyphs.getFont(0)
        return FontName.read(font.buffer, font.ttcIndex)
    }

    private fun nameIn(font: SystemFontList.Entry): String? =
        RandomAccessFile(File(SystemFontList.FONTS, font.file), "r").use { file ->
            FontName.read(file.channel.map(FileChannel.MapMode.READ_ONLY, 0, file.length()), font.index)
        }
}

/**
 * The system's own list of fonts, for Android versions that cannot be asked which font draws a
 * text (below API 31). The list is a file every app can read; it is not a public API, so
 * anything unexpected in it means no answer.
 */
internal object SystemFontList {
    class Entry(
        val file: String,
        val index: Int,
    )

    const val FONTS = "/system/fonts"
    private const val LIST = "/system/etc/fonts.xml"

    /** The regular font of each of [families] that the list names. */
    fun read(families: List<String>): Map<String, Entry> =
        try {
            File(LIST).inputStream().use { stream ->
                val parser = Xml.newPullParser()
                parser.setInput(stream, null)
                parse(parser, families)
            }
        } catch (_: Throwable) {
            emptyMap()
        }

    fun parse(
        parser: XmlPullParser,
        families: List<String>,
    ): Map<String, Entry> {
        val result = LinkedHashMap<String, Entry>()
        var family: String? = null
        var best: Entry? = null
        var bestIsRegular = false
        var weight = 400
        var upright = true
        var index = 0
        var text: StringBuilder? = null
        var depthInFont = 0
        var event = parser.eventType
        while (event != XmlPullParser.END_DOCUMENT) {
            when (event) {
                XmlPullParser.START_TAG -> {
                    when {
                        text != null -> {
                            depthInFont++
                        }

                        parser.name == "family" -> {
                            family = parser.getAttributeValue(null, "name")?.takeIf { it in families && it !in result }
                            best = null
                            bestIsRegular = false
                        }

                        parser.name == "font" && family != null -> {
                            weight = parser.getAttributeValue(null, "weight")?.toIntOrNull() ?: 400
                            upright = parser.getAttributeValue(null, "style") != "italic"
                            index = parser.getAttributeValue(null, "index")?.toIntOrNull() ?: 0
                            text = StringBuilder()
                        }
                    }
                }

                // The file's name is the text directly inside <font>; a variable font has <axis> children.
                XmlPullParser.TEXT -> {
                    if (depthInFont == 0) text?.append(parser.text)
                }

                XmlPullParser.END_TAG -> {
                    when {
                        text != null && depthInFont > 0 -> {
                            depthInFont--
                        }

                        text != null -> {
                            val file = text.toString().trim()
                            val regular = weight == 400 && upright
                            if (file.isNotEmpty() && !file.contains('/') && (best == null || (regular && !bestIsRegular))) {
                                best = Entry(file, index)
                                bestIsRegular = regular
                            }
                            text = null
                        }

                        parser.name == "family" -> {
                            val name = family
                            val entry = best
                            if (name != null && entry != null) result[name] = entry
                            family = null
                        }
                    }
                }
            }
            event = parser.next()
        }
        return result
    }
}

/** Reads a font's family name from the font file's own `name` table. */
internal object FontName {
    private const val COLLECTION = 0x74746366 // 'ttcf'
    private const val NAME_TABLE = 0x6e616d65 // 'name'
    private const val FAMILY = 1
    private const val TYPOGRAPHIC_FAMILY = 16

    fun read(
        source: ByteBuffer,
        collectionIndex: Int,
    ): String? =
        try {
            val font = source.duplicate().order(ByteOrder.BIG_ENDIAN)
            var base = 0
            if (font.getInt(0) == COLLECTION) {
                val count = font.getInt(8)
                base = if (collectionIndex in 0 until count) font.getInt(12 + 4 * collectionIndex) else font.getInt(12)
            }
            val tables = font.u16(base + 4)
            var name: String? = null
            for (i in 0 until tables) {
                val record = base + 12 + 16 * i
                if (font.getInt(record) == NAME_TABLE) {
                    name = familyName(font, font.getInt(record + 8))
                    break
                }
            }
            name
        } catch (_: RuntimeException) {
            null
        }

    private fun familyName(
        font: ByteBuffer,
        table: Int,
    ): String? {
        val count = font.u16(table + 2)
        val strings = table + font.u16(table + 4)
        var best: String? = null
        var bestRank = 0
        for (i in 0 until count) {
            val record = table + 6 + 12 * i
            val platform = font.u16(record)
            val encoding = font.u16(record + 2)
            val language = font.u16(record + 4)
            val id = font.u16(record + 6)
            if (id != FAMILY && id != TYPOGRAPHIC_FAMILY) continue
            val charset =
                when {
                    platform == 3 && (encoding == 1 || encoding == 10) -> Charsets.UTF_16BE
                    platform == 0 -> Charsets.UTF_16BE
                    platform == 1 && encoding == 0 -> Charsets.ISO_8859_1
                    else -> continue
                }
            val english = (platform == 3 && language == 0x409) || (platform == 1 && language == 0) || platform == 0
            // English before another language; the family all weights share before the family of one weight.
            val rank = (if (english) 2 else 0) + (if (id == TYPOGRAPHIC_FAMILY) 2 else 1)
            if (rank <= bestRank) continue
            val bytes = ByteArray(font.u16(record + 8))
            val position = strings + font.u16(record + 10)
            for (b in bytes.indices) bytes[b] = font.get(position + b)
            val value = String(bytes, charset).trim()
            if (value.isNotEmpty()) {
                best = value
                bestRank = rank
            }
        }
        return best
    }

    private fun ByteBuffer.u16(at: Int): Int = getShort(at).toInt() and 0xffff
}
