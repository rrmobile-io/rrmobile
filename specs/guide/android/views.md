---
title: Views and XML on Android
sidebarTitle: Views and XML
description: Record Android screens built with Views and XML layouts, mark views for privacy in Kotlin, Java or XML, give views identifiers and image addresses, and name screens.
status: accepted
order: 3
---

# Views and XML on Android

The Android SDK records screens built with Android Views: XML layouts, views made in code, AppCompat and Material Components. A screen that mixes Views and Jetpack Compose replays as one screen. The same recorder records both, so there is nothing to turn on.

Views are recorded from 0.2.0.

## Start recording

Start the uploader once, in the app's `Application`, as in any Android app ([Start recording](/guide/android/record#start-recording)):

```kotlin
class App : Application() {
    override fun onCreate() {
        super.onCreate()
        RRMobileUpload.start(
            this,
            UploadOptions(
                serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
                publicApiKey = "public_key_...",
            ),
        )
    }
}
```

From Java:

```java
public class App extends Application {
    @Override
    public void onCreate() {
        super.onCreate();
        RRMobileUpload.start(
            this,
            new UploadOptions(
                "https://replay.example.com/recordings/{recordingId}/events/ws",
                "public_key_..."
            )
        );
    }
}
```

- The recorder walks every window the user can see from its root view: the activity, and the dialogs, bottom sheets, menus and popups over it, each a window of its own.
- An app with no Compose gets none from the SDK. The recorder and the uploader depend on neither Compose, AppCompat nor Material Components. An app that also has Compose screens adds `record-compose` ([Install on Android](/guide/android/install#add-the-sdk)).

## What a replay shows

- Layouts, cards, bars and lists, in the app's colors and shapes. Backgrounds are read from their drawing code: a shape drawable becomes a color, a border, a corner radius or a gradient.
- A `TextView` with its letters, lines, spans and style. A `ScrollView` and a `NestedScrollView` scroll as on the device, and a `RecyclerView` shows the items it has made.
- An `EditText` as an input with its kind and value, masked by default. A password input is masked whatever the options say, unless the input itself has the unmask marker.
- Check boxes, radio buttons, switches, chips, sliders, rating bars and progress indicators as controls, in their state.
- Icons that are vector drawables in one color, up to 36 points, in their colors ([Images](#images)).
- What a custom view draws in `onDraw`, as its shapes, without the text it draws in code.
- A `ComposeView` in a layout, and an `AndroidView` in a composable, in their place.

The [Android Views](/features/007-android-views) feature page lists everything a replay shows, and what it leaves out.

## Privacy

What people type is masked by default, and so is text that looks private, as in every Android app ([Privacy](/guide/android/record#privacy)). A view that Android marks as sensitive, with `setContentSensitivity` on Android 15 and newer, is masked too.

Four markers change what is recorded of a view and every view inside it, Compose included:

| Marker | What is recorded                                            |
| ------ | ----------------------------------------------------------- |
| Block  | Nothing: a placeholder of the same size takes its place     |
| Mask   | The view, with its text and the values of its inputs masked |
| Unmask | The view, with text and values as they are                  |
| Ignore | An input, but not the changes to its value                  |

Block wins over the others. Each marker can be set in three ways that mean the same.

What a custom view draws is recorded as its shapes. Block a view that draws something private, such as a signature pad.

### In Kotlin

```kotlin
accountMap.rrBlock()
cardNumber.rrMask()
cityField.rrUnmask()
searchField.rrIgnore()
```

Each takes `false` to take the marker off again: `cardNumber.rrMask(false)`.

### In Java

The same functions are static methods of `RRViews`:

```java
RRViews.rrBlock(accountMap);
RRViews.rrMask(cardNumber);
RRViews.rrMask(cardNumber, false);
```

### In XML

As a word of the view's `android:tag`. A tag can hold several words, separated by spaces:

```xml
<TextView
    android:id="@+id/card_number"
    android:layout_width="wrap_content"
    android:layout_height="wrap_content"
    android:tag="rr-mask" />
```

The words are `rr-block`, `rr-mask`, `rr-unmask` and `rr-ignore`, rrweb's class names. A view whose `android:tag` the app already uses for something else takes a keyed tag inside it instead:

```xml
<FrameLayout
    android:id="@+id/account_map"
    android:layout_width="match_parent"
    android:layout_height="200dp">

    <tag android:id="@id/rr_block" android:value="true" />
</FrameLayout>
```

The keys are `rr_block`, `rr_mask`, `rr_unmask` and `rr_ignore`. A value of `false` is no marker. `rrMask(false)` in code takes off a marker set in code or by a keyed tag. A word in `android:tag` stays a marker until the tag changes.

### What ignore covers

Ignore works on every view that takes input: editors, spinners, check boxes, switches, chips, sliders, rating bars and pickers. An ignored input replays as it looked when it was first recorded until the next full snapshot. On the editor of a Material `TextInputLayout`, ignore holds for the whole field, label and counter included.

### Identifiers and selectors

A view's identifier is the name of its `android:id`: `card_number` for `@+id/card_number`. Selectors and keywords are matched against it, so a view can be marked without touching its code:

```kotlin
RecordOptions {
    blockSelector = listOf("account_map")
    maskTextSelector = listOf("card_number", Regex("^payment_"))
    ignoreSelector = listOf("search_field")
}
```

The built-in keywords match an identifier too: a view whose ID holds a word such as `password`, `card`, `email`, `phone` or `address` has its text masked. Choose IDs with that in mind, or turn the keywords off with an empty `maskTextKeywords`.

To give a view another identifier, in code or in XML:

```kotlin
total.rrIdentifier("order_total")
```

```xml
<TextView android:id="@+id/total" ...>
    <tag android:id="@id/rr_identifier" android:value="order_total" />
</TextView>
```

It wins over the name of the `android:id`. `rrIdentifier(null)` takes it off.

## Images

The screen is never captured, and no picture is recorded as pixels, with one exception below.

A picture loaded from the network is recorded by its address when the app tells the recorder. Without it, the picture replays as an empty box of its size:

```kotlin
photo.rrImageUrl(product.imageUrl)
```

```xml
<ImageView android:id="@+id/photo" ...>
    <tag android:id="@id/rr_image_url" android:value="https://shop.example.com/logo.png" />
</ImageView>
```

`rrImageUrl(null)` takes it off. `transformImageUrlFn` can change or drop the address before it is recorded ([Images](/guide/android/record#images)). A picture inside a masked view is recorded without its address.

A vector drawable drawn in one color and no larger than 36 points, such as most icons, is recorded with its pixels, as a small PNG ([Small one-color pictures](/features/005-small-one-color-pictures)). This works in an `ImageView`, beside a text, as a background, and as the mark of a check box or a radio button. `inlineIconSize` changes the size, and `0` turns it off:

```kotlin
RecordOptions { inlineIconSize = 0 }
```

A vector drawable in several colors, or larger than that, is an empty box: Android does not let an app read a vector drawable's paths. So is a bitmap bundled in the app, such as a PNG.

## Name screens

A screen is named after the activity in front, such as `CheckoutActivity`. The SDK does not see fragments, so an app with many fragments in one activity names each screen itself, for example with the Navigation component:

```kotlin
navController.addOnDestinationChangedListener { _, destination, _ ->
    destination.label?.let { RRMobile.setScreenName(it.toString()) }
}
```

Or in each fragment:

```kotlin
override fun onResume() {
    super.onResume()
    RRMobile.setScreenName("Checkout")
}
```

The name holds until the next call or until another activity comes to the front. When the user comes back from another activity, call it again, or the screen has the activity's class name.

## Web pages

A `WebView` is recorded as a box labelled `web` unless the app records its pages. In Views, create an `RRWebView` in code, or call `RRMobile.recordWebView` on a `WebView` from a layout before it loads the page ([Web views on Android](/guide/android/web-views#in-views)).

## Limits

- Text that a view draws in code, and what it draws over its children, such as the line under a `TabLayout`'s selected tab or a badge in its overlay, are left out.
- A picture background, such as the line under an AppCompat `EditText`, is left out.
- Material's `MaterialSwitch` replays as the replay's own switch, without the icon on its thumb.
- A gradient that code puts on the letters of a text replays as one color on Android 10 and newer.
- The dimming behind a dialog is not recorded.
- Touches on a popup, such as a menu or a tooltip, are not recorded. What the popup shows is.
- A font that is not one of the system's families replays in the default font.

Next: [Web views on Android](/guide/android/web-views).
