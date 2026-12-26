package io.rrmobile.flutter.record

import io.flutter.plugin.common.StandardMessageCodec
import java.nio.ByteBuffer

/**
 * Flutter's standard codec, with maps read in the order Dart wrote them: a wireframe's
 * properties are written into an event in that order.
 */
internal class OrderedCodec : StandardMessageCodec() {
    override fun readValueOfType(
        type: Byte,
        buffer: ByteBuffer,
    ): Any? {
        if (type != MAP) return super.readValueOfType(type, buffer)
        val size = readSize(buffer)
        val map = LinkedHashMap<Any?, Any?>(size + size / 3 + 1)
        for (index in 0 until size) map[readValue(buffer)] = readValue(buffer)
        return map
    }

    companion object {
        /** The type byte of a map in the standard codec. */
        private const val MAP: Byte = 13
        val INSTANCE = OrderedCodec()
    }
}
