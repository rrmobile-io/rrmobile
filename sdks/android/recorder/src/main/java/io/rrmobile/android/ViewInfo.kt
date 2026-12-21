package io.rrmobile.android

/** The kinds of input, as specs/api/options.md lists them. They are the keys of `maskInputOptions`. */
enum class InputKind(
    /** The name the wireframe format uses for this kind. */
    val key: String,
) {
    Text("text"),
    Textarea("textarea"),
    Email("email"),
    Number("number"),
    Tel("tel"),
    Url("url"),
    Search("search"),
    Select("select"),
}

/** What a view is, for the functions that mask a value or change an image's address. */
enum class ViewKind { Input, Text, Image }

/**
 * A read-only description of the view a value belongs to. `maskInputFn`, `maskTextFn` and
 * `transformImageUrlFn` receive it where rrweb passes the DOM element. It gives no access to the
 * live view.
 */
class ViewInfo internal constructor(
    val kind: ViewKind,
    /** For an input that is not a password input, its kind. */
    val inputKind: InputKind?,
    /** True for a password input. */
    val isPassword: Boolean,
    /**
     * The view's test tag, when it has one. A React Native view may have two, its `testID` and
     * its `nativeID`: this is the first one it has, after an identifier given with the SDK.
     */
    val identifier: String?,
)
