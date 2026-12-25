package io.rrmobile.android

/** The kinds of input, as specs/api/options.md lists them. They are the keys of `maskInputOptions`. */
public enum class InputKind(
    /** The name the wireframe format uses for this kind. */
    public val key: String,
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
public enum class ViewKind { Input, Text, Image }

/**
 * A read-only description of the view a value belongs to. `maskInputFn`, `maskTextFn` and
 * `transformImageUrlFn` receive it where rrweb passes the DOM element. It gives no access to the
 * live view.
 */
public class ViewInfo internal constructor(
    public val kind: ViewKind,
    /** For an input that is not a password input, its kind. */
    public val inputKind: InputKind?,
    /** True for a password input. */
    public val isPassword: Boolean,
    /**
     * The view's test tag, when it has one. A React Native view may have two, its `testID` and
     * its `nativeID`: this is the first one it has, after an identifier given with the SDK.
     */
    public val identifier: String?,
)
