package io.rrmobile.kmp.compose.internal

import io.rrmobile.kmp.internal.Inherited
import io.rrmobile.kmp.internal.Marker

/** What says how a node is masked: its markers, its identifier, whether Compose calls it sensitive, and the markers around it. */
internal class NodePrivacy(
    val markers: Set<Marker>,
    val identifier: String?,
    val sensitive: Boolean,
    val around: Inherited,
)
