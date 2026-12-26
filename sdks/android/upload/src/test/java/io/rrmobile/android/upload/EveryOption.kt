package io.rrmobile.android.upload

import org.junit.Assert.assertEquals
import java.lang.reflect.Proxy

/**
 * Sets every option of [builder] to a value that is not its default, and looks for it in the
 * options and in a copy of them. An option that is left out of one of the places it is written in
 * fails here. [needed] are the options that are arguments in front of the block.
 */
internal fun assertEveryOption(
    builder: Any,
    needed: Set<String> = emptySet(),
) {
    val type = builder.javaClass
    val given =
        type.methods.filter { it.name.startsWith("set") }.associate { setter ->
            val name = setter.name.drop(3)
            val value = another(setter.parameterTypes[0], type.getMethod("get$name").invoke(builder))
            setter.invoke(builder, value)
            name to value
        }
    val options = type.getMethod("build").invoke(builder)!!
    val unchanged = { _: Any -> }
    val copy = options.javaClass.getMethod("copy", Function1::class.java).invoke(options, unchanged)!!
    for (made in listOf(options, copy)) {
        val read =
            made.javaClass.methods
                .filter { it.name.startsWith("get") && it.name != "getClass" && it.parameterCount == 0 }
                .associate { it.name.drop(3) to it.invoke(made) }
        assertEquals(given, read - needed)
    }
}

private fun another(
    type: Class<*>,
    now: Any?,
): Any =
    when {
        type == Boolean::class.java -> now != true
        type == Int::class.java || type == Int::class.javaObjectType -> (now as Int? ?: 0) + 1
        type == Long::class.java || type == Long::class.javaObjectType -> (now as Long? ?: 0L) + 1
        type == String::class.java -> "$now, changed"
        type == List::class.java -> listOf("changed")
        type == Map::class.java -> mapOf("changed" to true)
        type.isEnum -> type.enumConstants!!.first { it != now }
        type.isInterface -> stub(type)
        else -> type.getConstructor().newInstance()
    }

private fun stub(type: Class<*>): Any =
    Proxy.newProxyInstance(type.classLoader, arrayOf(type)) { proxy, method, arguments ->
        when (method.name) {
            "equals" -> proxy === arguments[0]
            "hashCode" -> System.identityHashCode(proxy)
            "toString" -> "a stub"
            else -> null
        }
    }
