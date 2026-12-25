@file:JvmName("RRViews")

package io.rrmobile.android

import android.view.View

// The markers of an Android view (feature spec 007, rules 35 to 38). Each one is a keyed tag on
// the view, so the same marker can be set in a layout:
//     <tag android:id="@id/rr_mask" android:value="true" />
// or as a word of the view's own tag: android:tag="rr-mask".

/**
 * Blocks this view: a placeholder of the same size is recorded in its place, and nothing inside it.
 * Pass `false` to take the marker off again. A marker set in a layout as a word of `android:tag`
 * stays until the tag changes.
 */
@JvmOverloads
public fun View.rrBlock(on: Boolean = true): Unit = setTag(R.id.rr_block, if (on) true else null)

/**
 * Ignores this input: it is recorded, but changes to its value are not. It has no effect on a
 * view that is no input. Pass `false` to take the marker off again.
 */
@JvmOverloads
public fun View.rrIgnore(on: Boolean = true): Unit = setTag(R.id.rr_ignore, if (on) true else null)

/**
 * Masks all text and input values in this view and in every view inside it, Compose included.
 * Pass `false` to take the marker off again.
 */
@JvmOverloads
public fun View.rrMask(on: Boolean = true): Unit = setTag(R.id.rr_mask, if (on) true else null)

/**
 * Records text and input values in this view, and in every view inside it, as they are. A
 * password input is unmasked only by a marker on the input itself. Pass `false` to take the
 * marker off again.
 */
@JvmOverloads
public fun View.rrUnmask(on: Boolean = true): Unit = setTag(R.id.rr_unmask, if (on) true else null)

/**
 * Tells the recorder the address of the network image this `ImageView` shows. The recorder never
 * records pixels, so without this an image is an empty box in the replay. A null [url] takes the
 * marker off.
 */
public fun View.rrImageUrl(url: String?): Unit = setTag(R.id.rr_image_url, url)

/**
 * Gives this view the identifier that selectors and keywords are matched against. It wins over
 * the name of the view's `android:id`. A null [name] takes it off, and the view has the name of
 * its `android:id` again.
 */
public fun View.rrIdentifier(name: String?): Unit = setTag(R.id.rr_identifier, name)
