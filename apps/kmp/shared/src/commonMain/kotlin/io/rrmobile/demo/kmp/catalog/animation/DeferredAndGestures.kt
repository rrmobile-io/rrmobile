package io.rrmobile.demo.kmp.catalog.animation

import androidx.compose.animation.CapturedAnimatedVisibility
import androidx.compose.animation.DeferredAnimatedContent
import androidx.compose.animation.DeferredAnimatedVisibility
import androidx.compose.animation.MutableContentTransform
import androidx.compose.animation.MutableTransform
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.DeferredTransitionState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.VectorConverter
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.rememberDeferredTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import io.rrmobile.demo.kmp.platform.systemGestureExclusion
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import io.rrmobile.demo.kmp.platform.uptimeMillis
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.rememberSliderState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.MotionDurationScale
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Block
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.DemoFrame
import io.rrmobile.demo.kmp.catalog.components.DemoRow
import io.rrmobile.demo.kmp.catalog.components.Element
import kotlin.math.roundToInt
import kotlinx.coroutines.launch

/**
 * The slider that stands in for a back gesture in ANI-08. Holding its thumb is the gesture in
 * progress, how far it is dragged is the gesture's progress, and letting go ends the gesture.
 */
@Composable
private fun GestureSlider(state: SliderState, onProgress: (Float) -> Unit, enabled: Boolean, tag: String) {
    Slider(
        state = state,
        onValueChange = {
            state.value = it
            onProgress(it)
        },
        // The slider starts close to the screen edge, where a sideways drag would begin the
        // system's own back gesture.
        modifier = Modifier
            .systemGestureExclusion()
            .semantics { contentDescription = "Progress of the stand-in back gesture" }
            .testTag(tag),
        enabled = enabled,
    )
}

/** ANI-08: the three newest animation APIs, one example each. */
@Composable
internal fun DeferredAndCaptured() {
    Element(
        id = "ANI-08",
        title = "DeferredAnimatedContent, DeferredAnimatedVisibility, CapturedAnimatedVisibility",
        note = "A deferred transition knows its target but waits: while it waits the app moves " +
            "the content by hand, as a back gesture does, and on release the animation takes " +
            "over. Here a slider stands in for the gesture: past the middle it completes, " +
            "before the middle it is cancelled.",
    ) {
        DeferredVisibility()
        DeferredContent()
        CapturedVisibility()
    }
}

/**
 * Which way content is pulled away: 1, towards the right, in a left-to-right layout and -1 in a
 * right-to-left one. The offsets of a transform and of a slide are in pixels, so they do not
 * follow the layout direction by themselves.
 */
@Composable
private fun pullSide(): Int = if (LocalLayoutDirection.current == LayoutDirection.Rtl) -1 else 1

@Composable
private fun DeferredVisibility() {
    Caption(text = "DeferredAnimatedVisibility: drag the slider to pull the card away")
    var visible by remember { mutableStateOf(true) }
    // The progress stays as it was at release, so the animation starts from where the hand left the card.
    var progress by remember { mutableFloatStateOf(0f) }
    val gesture = rememberSliderState(value = 0f)
    val dragging = gesture.isDragging
    val transitionState = remember { DeferredTransitionState(true) }
    val transition = rememberDeferredTransition(transitionState, label = "deferred visibility")
    val side = pullSide()

    LaunchedEffect(dragging) {
        if (dragging) {
            // The target is "hidden", but nothing animates yet.
            if (visible) transitionState.defer(false)
        } else {
            if (visible && gesture.value >= 0.5f) visible = false
            gesture.value = 0f
            transitionState.animateTo(visible)
        }
    }

    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(88.dp),
        contentAlignment = Alignment.CenterStart,
    ) {
        transition.DeferredAnimatedVisibility(
            visible = { it },
            enter = fadeIn(tween(SLOW)) + scaleIn(tween(SLOW)),
            exit = fadeOut(tween(SLOW)) + slideOutHorizontally(tween(SLOW)) { it * side },
            mutableTransform = MutableTransform { fullSize ->
                scale = 1f - progress * 0.2f
                offset = IntOffset((fullSize.width * progress * 0.6f).roundToInt() * side, 0)
            },
        ) {
            Surface(
                modifier = Modifier.testTag("ANI-08-visibility-card"),
                shape = MaterialTheme.shapes.medium,
                color = MaterialTheme.colorScheme.tertiaryContainer,
            ) {
                Text(
                    text = "A card that can be pulled away",
                    modifier = Modifier.padding(horizontal = 20.dp, vertical = 24.dp),
                    style = MaterialTheme.typography.titleSmall,
                )
            }
        }
    }
    GestureSlider(state = gesture, onProgress = { progress = it }, enabled = visible, tag = "ANI-08-visibility-gesture")
    OutlinedButton(
        onClick = {
            progress = 0f
            visible = true
            transitionState.animateTo(true)
        },
        modifier = Modifier.testTag("ANI-08-visibility-show"),
        enabled = !visible,
    ) {
        Text(text = "Show the card again")
    }
    StateLine(
        text = when {
            dragging && visible -> "Deferred: the target is hidden, the card follows the slider"
            visible -> "The card is shown"
            else -> "The card is hidden"
        },
        tag = "ANI-08-visibility-state",
    )
    Spacer(Modifier.height(8.dp))
}

@Composable
private fun DeferredContent() {
    Caption(text = "DeferredAnimatedContent: drag the slider to go back from the detail screen")
    // 0 is the list screen and 1 the detail screen that was opened from it.
    var screen by remember { mutableIntStateOf(1) }
    var progress by remember { mutableFloatStateOf(0f) }
    val gesture = rememberSliderState(value = 0f)
    val dragging = gesture.isDragging
    val transitionState = remember { DeferredTransitionState(1) }
    val transition = rememberDeferredTransition(transitionState, label = "deferred content")
    val side = pullSide()

    LaunchedEffect(dragging) {
        if (dragging) {
            if (screen == 1) transitionState.defer(0)
        } else {
            if (screen == 1 && gesture.value >= 0.5f) screen = 0
            gesture.value = 0f
            transitionState.animateTo(screen)
        }
    }

    DemoFrame(height = 176.dp) {
        transition.DeferredAnimatedContent(
            modifier = Modifier.fillMaxSize(),
            transitionSpec = {
                if (targetState < initialState) {
                    // Back: the detail screen leaves to the side, above the list that comes in under it.
                    (slideInHorizontally(tween(SLOW)) { -it / 3 * side } togetherWith
                        slideOutHorizontally(tween(SLOW)) { it * side })
                        .apply { targetContentZIndex = -1f }
                } else {
                    slideInHorizontally(tween(SLOW)) { it * side } togetherWith
                        slideOutHorizontally(tween(SLOW)) { -it / 3 * side }
                }
            },
            mutableTransformSpec = {
                MutableContentTransform {
                    // The detail screen follows the slider. The list under it moves a third as far.
                    initialContentTransform { fullSize ->
                        offset = IntOffset((fullSize.width * progress).roundToInt() * side, 0)
                    }
                    targetContentTransform { fullSize ->
                        offset = IntOffset((-fullSize.width / 3f * (1f - progress)).roundToInt() * side, 0)
                    }
                }
            },
        ) { shown ->
            if (shown == 0) {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(MaterialTheme.colorScheme.surface)
                        .testTag("ANI-08-content-list"),
                ) {
                    DemoRow(text = "List screen: order 1041", tone = 0)
                    DemoRow(text = "List screen: order 1042", tone = 1)
                    DemoRow(text = "List screen: order 1043", tone = 2)
                }
            } else {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(MaterialTheme.colorScheme.tertiaryContainer)
                        .padding(16.dp)
                        .testTag("ANI-08-content-detail"),
                ) {
                    Text(text = "Detail screen", style = MaterialTheme.typography.titleLarge)
                    Spacer(Modifier.height(8.dp))
                    Text(
                        text = "Order 1042. Drag the slider under this frame to go back to the list.",
                        style = MaterialTheme.typography.bodyMedium,
                    )
                }
            }
        }
    }
    GestureSlider(state = gesture, onProgress = { progress = it }, enabled = screen == 1, tag = "ANI-08-content-gesture")
    OutlinedButton(
        onClick = {
            progress = 0f
            screen = 1
            transitionState.animateTo(1)
        },
        modifier = Modifier.testTag("ANI-08-content-open"),
        enabled = screen == 0,
    ) {
        Text(text = "Open the detail screen again")
    }
    StateLine(
        text = when {
            dragging && screen == 1 -> "Deferred: the target is the list, the screens follow the slider"
            screen == 1 -> "The detail screen is shown"
            else -> "The list screen is shown"
        },
        tag = "ANI-08-content-state",
    )
    Spacer(Modifier.height(8.dp))
}

@Composable
private fun CapturedVisibility() {
    Caption(
        text = "CapturedAnimatedVisibility: the block leaves the tree at once; a picture of it plays the exit",
    )
    var visible by remember { mutableStateOf(true) }
    var composed by remember { mutableStateOf(false) }
    OutlinedButton(onClick = { visible = !visible }, modifier = Modifier.testTag("ANI-08-captured-toggle")) {
        Text(text = if (visible) "Hide the block" else "Show the block")
    }
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(88.dp),
        contentAlignment = Alignment.CenterStart,
    ) {
        CapturedAnimatedVisibility(
            visible = visible,
            enter = fadeIn(tween(SLOW)) + scaleIn(tween(SLOW)),
            // A long exit, so there is time to see that the block has already left the tree.
            exit = fadeOut(tween(SLOW * 3)) + scaleOut(tween(SLOW * 3)),
        ) {
            DisposableEffect(Unit) {
                composed = true
                onDispose { composed = false }
            }
            Block(
                label = "Captured",
                modifier = Modifier
                    .size(width = 120.dp, height = 64.dp)
                    .testTag("ANI-08-captured-block"),
                tone = 2,
            )
        }
    }
    StateLine(
        text = "Asked to be ${if (visible) "shown" else "hidden"}. " +
            "The block is ${if (composed) "in" else "not in"} the tree",
        tag = "ANI-08-captured-state",
    )
}

/** ANI-09: an animation that follows the finger, then finishes by itself. */
@Composable
internal fun DraggedCard() {
    Element(
        id = "ANI-09",
        title = "Gesture-driven animation",
        note = "Drag the card anywhere in the frame and let go. While it is held it follows the " +
            "finger; on release a spring carries it back to the middle.",
    ) {
        val scope = rememberCoroutineScope()
        val offset = remember { Animatable(Offset.Zero, Offset.VectorConverter) }
        var held by remember { mutableStateOf(false) }
        fun release() {
            held = false
            scope.launch {
                offset.animateTo(
                    targetValue = Offset.Zero,
                    animationSpec = spring(dampingRatio = Spring.DampingRatioMediumBouncy, stiffness = Spring.StiffnessLow),
                )
            }
        }

        DemoFrame(height = 240.dp, contentAlignment = Alignment.Center) {
            Surface(
                modifier = Modifier
                    .offset { IntOffset(offset.value.x.roundToInt(), offset.value.y.roundToInt()) }
                    .size(width = 136.dp, height = 84.dp)
                    .pointerInput(Unit) {
                        detectDragGestures(
                            onDragStart = { held = true },
                            onDragEnd = { release() },
                            onDragCancel = { release() },
                        ) { change, dragAmount ->
                            change.consume()
                            scope.launch { offset.snapTo(offset.value + dragAmount) }
                        }
                    }
                    .testTag("ANI-09-card"),
                shape = MaterialTheme.shapes.large,
                color = MaterialTheme.colorScheme.primary,
                shadowElevation = if (held) 12.dp else 2.dp,
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Text(text = "Drag me", style = MaterialTheme.typography.titleMedium)
                }
            }
        }
        StateLine(
            text = when {
                held -> "Held"
                offset.isRunning -> "Springing back"
                else -> "At rest"
            } + ". Offset: ${offset.value.x.roundToInt()}, ${offset.value.y.roundToInt()} pixels",
            tag = "ANI-09-state",
        )
    }
}

/**
 * What the system's setting for animations is now, as a line of text: Android's animator duration
 * scale, iOS's Reduce Motion. Null where the target has no such setting that an app can read.
 */
@Composable
internal expect fun systemAnimationSetting(): String?

/** ANI-10: what the animations above do when the system has animations turned off. */
@Composable
internal fun AnimationsTurnedOff() {
    Element(
        id = "ANI-10",
        title = "Animations turned off",
        note = when (currentTarget) {
            Target.Android -> "Android has one setting that scales the length of every animation. At 0 they are " +
                "off: each state change on this page happens in one step, with no frames in between. " +
                "Find it in Settings, Accessibility, Remove animations, or in the developer options " +
                "as Animator duration scale."
            Target.Ios -> "iOS has a setting that asks apps to move less: Settings, Accessibility, Motion, " +
                "Reduce Motion. The first line follows it, and the move below shows how long an " +
                "animation takes with it on."
            Target.Desktop, Target.Web -> "Compose has one value that scales the length of every animation; at 0 " +
                "they are off. On Android it follows a system setting. Here the move below shows how " +
                "long an animation takes."
        },
    ) {
        // The system's own setting, where the target has one an app can read.
        val setting = systemAnimationSetting()
        if (setting != null) {
            Text(
                text = setting,
                modifier = Modifier.testTag("ANI-10-scale"),
                style = MaterialTheme.typography.bodyMedium,
            )
        } else {
            TargetNotice(what = "A system setting that turns animations off", why = "is not one Compose reads here")
        }
        // Compose's own scale, on every target. On Android it follows the system setting while the app runs.
        val scale = rememberCoroutineScope().coroutineContext[MotionDurationScale]?.scaleFactor ?: 1f
        Text(
            text = when (scale) {
                0f -> "Animations are off"
                1f -> "Animations run at their normal length"
                else -> "Animations run at $scale times their normal length"
            },
            modifier = Modifier.testTag("ANI-10-status"),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )

        Caption(text = "A move that is written to take one second")
        var moved by remember { mutableStateOf(false) }
        var startedAt by remember { mutableLongStateOf(0L) }
        var took by remember { mutableStateOf<Long?>(null) }
        val shift by animateDpAsState(
            targetValue = if (moved) 200.dp else 0.dp,
            animationSpec = tween(1000),
            label = "one second move",
            finishedListener = { took = uptimeMillis() - startedAt },
        )
        OutlinedButton(
            onClick = {
                startedAt = uptimeMillis()
                moved = !moved
            },
            modifier = Modifier.testTag("ANI-10-move"),
        ) {
            Text(text = "Move the block")
        }
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(72.dp),
            contentAlignment = Alignment.CenterStart,
        ) {
            Block(
                label = "Block",
                modifier = Modifier
                    .offset(x = shift)
                    .size(56.dp)
                    .testTag("ANI-10-block"),
                tone = 1,
            )
        }
        StateLine(
            text = took?.let { "The last move took $it milliseconds" } ?: "The block has not moved yet",
            tag = "ANI-10-took",
        )
    }
}
