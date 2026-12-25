package io.rrmobile.kmp.compose

import io.rrmobile.kmp.RRMobileInternalApi
import kotlin.concurrent.Volatile

/**
 * A way to find an image's address in what a modifier says about itself, given by a module of
 * the SDK's for one image library, such as the artifact `record-coil` (feature spec 013, rule 64). It
 * is not part of the public API: `record-compose` depends on no image library, so the module that does
 * brings the reading.
 */
@RRMobileInternalApi
public interface ImageAddressSource {
    /** The names, as a modifier says its own for tools, of the modifiers this source reads. */
    public val modifierNames: Set<String>

    /**
     * The address in a modifier of one of those names, or `null`. [values] is what the modifier
     * says about itself, by name. Only an `http` or `https` address is recorded.
     */
    public fun addressOf(
        modifierName: String,
        values: Map<String, Any?>,
    ): String?
}

/** The sources the reader asks, where this SDK reads the screen. On Android nothing asks. */
@RRMobileInternalApi
public object ImageAddressSources {
    @Volatile
    private var sources: List<ImageAddressSource> = emptyList()

    /** Adds a source, once: adding it again does nothing. */
    public fun add(source: ImageAddressSource) {
        val now = sources
        if (source !in now) sources = now + source
    }

    /** Takes a source away again. The SDK's tests use it. */
    public fun remove(source: ImageAddressSource) {
        sources = sources - source
    }

    public val all: List<ImageAddressSource> get() = sources
}
