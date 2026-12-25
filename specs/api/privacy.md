---
title: Privacy
description: The four privacy controls of the SDK API (block, ignore, mask and unmask), how a developer applies them by marker, selector, keyword and pattern, and which one wins.
status: draft
order: 3
---

# Privacy

rrweb has three privacy controls: block, ignore and mask. rrmobile keeps all three with the same meaning and adds a fourth, unmask, which [decision 0007](/architecture/decisions/0007-default-masking) requires.

## The controls

| Control | rrweb                               | What is recorded                                                                             |
| ------- | ----------------------------------- | -------------------------------------------------------------------------------------------- |
| Block   | `blockClass`, `blockSelector`       | Nothing of the view or of anything inside it. A placeholder of the same size takes its place |
| Ignore  | `ignoreClass`, `ignoreSelector`     | The input itself, but no changes to its value                                                |
| Mask    | `maskTextClass`, `maskTextSelector` | The view and everything inside it, with all text and input values masked                     |
| Unmask  | none                                | The view and everything inside it, with text and input values as they are                    |

## How a control is applied

A developer can apply a control in two ways.

**A marker on the view.** On a web page a developer gives an element a class name, such as `rr-block`. A mobile view has no class names, so each SDK offers a marker: something a developer attaches to a view in the way that is natural for the toolkit. There is a marker for each of the four controls. Each [platform page](/platforms/android) defines its markers.

**A selector in the options.** `blockSelector`, `ignoreSelector` and `maskTextSelector` apply a control to every view whose identifier matches, without touching the view's code. See [Selectors](#selectors).

Text outside inputs can also be masked by keyword and by pattern. See [Keywords and patterns](#keywords-and-patterns).

**A mark from the toolkit.** Some toolkits let a developer mark a view as sensitive for reasons that have nothing to do with recording. An SDK MUST treat such a view as if it carried the mask marker. Each [platform page](/platforms/android) says which mark that is.

## Block

1. A blocked view MUST be recorded as a placeholder with the view's position and size. Nothing else about the view, and nothing about the views inside it, is recorded.
2. Changes inside a blocked view MUST NOT produce events.
3. Touches on a blocked view are still recorded, with the placeholder as their target.
4. Block wins over every other control.

## Ignore

1. Ignore applies to inputs. On any other view it has no effect.
2. Changes to the value of an ignored input MUST NOT be recorded.
3. The input itself is recorded like any other. The value it holds when a snapshot is taken follows the masking rules below.
4. Where a toolkit cannot tell an input from a view around it, a platform page MAY let ignore on a view hold for every input inside it ([iOS](/platforms/ios#markers)). It still has no effect on a view that is no input.
5. An input shows its value in more than its value: a slider's thumb sits where the value puts it, a switch's thumb and a check box's mark change with it, a hint goes when something is typed. So once an ignored input has been recorded, nothing about it changes in the recording, also not what it holds, until the next full snapshot. Only its place and size follow the view.

## Mask and unmask

1. A masked text is replaced by the result of `maskTextFn`. A masked input value is replaced by the result of `maskInputFn`. Both are in [Options](/api/options#privacy). One text goes through neither: a text inside an input that repeats what was typed there, on a platform whose page masks such a text ([Android](/platforms/android#inputs)). It always gets the built-in mask, because the functions are written for a whole value.
2. The real value MUST NOT leave the recorder. Masking happens before the event reaches a plugin or `emit`.
3. A masked value MUST be marked as masked in the event, so a replay can show that something was hidden ([wireframe format](/format/)).
4. Mask and unmask apply to their view and to every view inside it.
5. There is no unmask selector. Unmasking is always a marker on a view.

## Password inputs

1. A password input MUST be masked, whatever `maskAllInputs` and `maskInputOptions` say. rrweb lets `maskInputOptions` turn this off; rrmobile does not.
2. An unmask marker on a view around a password input MUST NOT unmask it.
3. Only an unmask marker on the password input itself unmasks it.

## Selectors

1. A view's identifier is the name a developer gives it for testing. Each [platform page](/platforms/android) says which property that is.
2. A selector is a list of matchers. A string matches an identifier that is exactly equal to it. A regular expression matches an identifier it finds a match in.
3. A view with no identifier matches no selector.
4. A view that matches a selector is treated as if it carried that control's marker.

## Keywords and patterns

[Decision 0007](/architecture/decisions/0007-default-masking) masks text outside inputs when it matches certain keywords. rrmobile matches in two ways, and a text is masked when either one matches.

1. **Keywords** are matched against the view's identifier. A text is masked when one of the words of its view's identifier is one of the words in `maskTextKeywords`, ignoring upper and lower case.
2. **Patterns** are matched against the text itself. A text is masked when part of it matches one of the expressions in `maskTextPatterns`. A text that the device cut short, for example with an ellipsis, is matched in full: an email address does not get past a pattern because its end was not on the screen.
3. A match masks the whole text of that view, not only the part that matched.
4. A developer who sets either option replaces its built-in list. An empty list turns that kind of matching off.

### Words of an identifier

An identifier is split into words before it is compared.

1. A word is a run of letters or a run of digits. Every other character ends a word.
2. Inside a run of letters, a capital letter after a small letter starts a new word.

`card_number`, `cardNumber` and `card-number-2` all contain the word `card`. `discard_button` and `shopping_cart` contain neither `card` nor `pin`.

### Built-in keywords

`password`, `passwd`, `pwd`, `passcode`, `pin`, `secret`, `token`, `otp`, `cvv`, `cvc`, `card`, `iban`, `ssn`, `email`, `phone`, `address`, `birth`, `dob`, `account`, `balance`

### Built-in patterns

| Finds                | Expression                                            |
| -------------------- | ----------------------------------------------------- |
| Email addresses      | `[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+` |
| Payment card numbers | `\b\d(?:[ -]?\d){12,18}\b`                            |
| Phone numbers        | `\+?\(?\d(?:[ ()-]{0,2}\d){6,14}(?!\d)`               |

1. The card expression finds 13 to 19 digits, alone or separated by single spaces or hyphens.
2. The phone expression finds 7 to 15 digits, with an optional `+` in front and spaces, hyphens or brackets between them.
3. The phone expression also finds other long numbers, such as an order number or a date written `2026-12-11`. A developer who needs those shown sets `maskTextPatterns` or puts an unmask marker on the view.

## Image URLs

1. A network image is recorded with its full URL ([decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths)).
2. If `transformImageUrlFn` is set, the recorder MUST call it for every network image and record the URL it returns.
3. If it returns nothing, the image MUST be recorded as a placeholder and its URL MUST NOT be recorded.
4. An image inside a blocked view is never recorded, and the function is not called for it.
5. The function is also called for the image addresses of a recorded web page ([Web views](/api/web-views#privacy-in-a-page)).

### Where the URL comes from

An image library usually hands the view a decoded picture, not its address. An SDK learns the URL in two ways.

1. **The image URL marker.** A developer puts the marker on the image and gives it the URL. It works with any image library.
2. **An image library module.** An optional module, separate from the recorder, reads the URL from one image library's views, so the app needs no change. Each [platform page](/platforms/android) lists the modules that exist.
3. When both give a URL, the marker wins.
4. An image with no URL from either is recorded without one. The replay shows an empty image box.
5. The recorder itself MUST NOT depend on an image library.
6. In a React Native app, the Android and iOS SDKs read the URL of React Native's own `Image` and of expo-image's `Image` from their views, which they find by their class names. They depend on neither, so rule 5 holds, and the app needs no change. The marker wins over a URL read this way ([React Native](/platforms/react-native#image-urls)).

## Which control wins

For each view, the first rule that matches decides:

1. The view or a view around it is blocked, by marker or by `blockSelector`: nothing is recorded.
2. The view is a password input: it is masked, unless it carries an unmask marker itself.
3. The view carries a mask or unmask marker: the marker decides.
4. The view matches `maskTextSelector`, or the toolkit marks it as sensitive: it is masked.
5. A view around it carries a marker, matches `maskTextSelector` or is marked as sensitive: the nearest one decides.
6. The view is an input: `maskAllInputs` and `maskInputOptions` decide.
7. The view is other text: it is masked if a keyword or a pattern matches, and recorded as it is otherwise.

## Web pages

The four controls apply in a recorded web page too, with class names as markers and an element's `data-testid` or `id` as its identifier. [Privacy in a page](/api/web-views#privacy-in-a-page) has the rules. `maskInputFn` and `maskTextFn` are not called for a web page, which masks with the defaults.

## The node passed to functions

`maskInputFn`, `maskTextFn` and `transformImageUrlFn` receive a description of the view the value belongs to. In rrweb this is the DOM element. In rrmobile it is a read-only description that carries at least:

- whether the view is an input, other text or an image;
- for an input, its [input kind](/api/options#input-kinds), or that it is a password input;
- the view's identifier, when it has one.

The description MUST NOT give access to the live view.
