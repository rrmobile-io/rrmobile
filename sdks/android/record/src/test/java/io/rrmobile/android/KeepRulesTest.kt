package io.rrmobile.android

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * The names the recorder looks up in libraries it does not depend on, each of which needs a keep
 * rule: R8 renames what has none, and the recorder then no longer finds it in a shrunk app
 * (feature spec 007, rule 42, and feature spec 010, rule 40). The names are read from the source,
 * so a lookup that is added without a rule fails here.
 */
class KeepRulesTest {
    private val rules =
        File("consumer-rules.pro").readLines().filter { it.isNotBlank() && !it.startsWith("#") && !it.startsWith("-dontwarn") }
    private val kept = rules.filter { it.startsWith("-keepnames class ") }.map { it.removePrefix("-keepnames class ") }
    private val sources =
        File("src/main/java")
            .walk()
            .filter { it.extension == "kt" }
            .map { it.readText() }
            .toList()

    /** react-native-svg's own rules keep every name it has. */
    private val keptByTheLibrary = setOf("mPath", "mBitmap", "mCanvas")

    @Test
    fun everyClassLookedUpByNameHasARule() {
        val names = found(Regex(""""((?:androidx|com|expo|io\.flutter)\.[\w.$\\]*\.[A-Z][\w$\\]*)"""")).map { it.replace("\\", "") }
        assertTrue("The source has such names", names.size > 20)
        assertEquals(emptyList<String>(), names.filterNot { name -> kept.any { matches(it, name) } })
    }

    @Test
    fun everyMemberOfReactNativeLookedUpByNameHasARule() {
        val names = found(Regex("""(?:fieldNamed|method|field|named)\((?:\w+, )?"(\w+)"""")) - keptByTheLibrary
        assertTrue("The source has such names", "imageSource" in names && "shadowColor" in names)
        // The fields of a prepared layout and of the two gradient views are all kept, without their names.
        val whole =
            Regex(
                """(mColors|mLocations|mBorderRadii|m(Start|End)(Point|Pos)|mUseAngle|mAngle|mAngleCenter)|verticalOffset|maximumNumberOfLines|justificationMode""",
            )
        assertEquals(
            emptyList<String>(),
            names.filterNot { name -> whole.matches(name) || rules.any { Regex("""\b$name\b""").containsMatchIn(it) } },
        )
    }

    private fun found(pattern: Regex): List<String> = sources.flatMap { text -> pattern.findAll(text).map { it.groupValues[1] } }.distinct()

    /**
     * Whether a rule keeps the class [name]. `**` stands for anything in its pattern, and a rule for
     * the classes that extend a view is taken to keep only what is called one.
     */
    private fun matches(
        rule: String,
        name: String,
    ): Boolean {
        if (" extends android.view.View" in rule && !name.endsWith("View") && !name.endsWith("ViewGroup")) return false
        return Regex(rule.substringBefore(' ').split("**").joinToString(".*") { Regex.escape(it) }).matches(name)
    }
}
