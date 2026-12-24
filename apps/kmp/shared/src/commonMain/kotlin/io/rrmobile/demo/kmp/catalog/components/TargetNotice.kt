package io.rrmobile.demo.kmp.catalog.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.platform.currentTarget

/**
 * Stands where an element would be on a target that does not have it, and says why. A row keeps
 * its place and its ID on every target, so the catalogs can be compared.
 *
 * @param what the element, such as "ConstraintLayout"
 * @param why why this target has none, such as "is an Android library"
 */
@Composable
fun TargetNotice(what: String, why: String, modifier: Modifier = Modifier) {
    Surface(
        modifier = modifier.fillMaxWidth().testTag("target-notice"),
        shape = MaterialTheme.shapes.small,
        color = MaterialTheme.colorScheme.surfaceContainerHigh,
    ) {
        Text(
            text = "Not on ${currentTarget.label}: $what $why.",
            modifier = Modifier.padding(12.dp),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}
