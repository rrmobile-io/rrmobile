package io.rrmobile.demo.kmp.catalog.layout

import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.constraintlayout.compose.ChainStyle
import androidx.constraintlayout.compose.ConstraintLayout
import androidx.constraintlayout.compose.Dimension
import io.rrmobile.demo.kmp.catalog.components.Block
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.outlined

@Composable
internal actual fun ConstraintSample() {
    Caption(text = "Every child is a direct child of the layout. No rows or columns")
    ConstraintLayout(
        modifier = Modifier.fillMaxWidth().outlined().padding(16.dp).testTag("LAY-15-screen"),
    ) {
        val (avatar, name, email, ordersLabel, ordersValue, sinceLabel, sinceValue) = createRefs()
        val (startHalf, endHalf, edit, share, signOut) = createRefs()
        val half = createGuidelineFromStart(0.5f)
        val afterLabels = createEndBarrier(ordersLabel, sinceLabel, margin = 16.dp)
        createHorizontalChain(edit, share, signOut, chainStyle = ChainStyle.SpreadInside)

        Block(
            label = "AL",
            tone = 3,
            modifier = Modifier
                .constrainAs(avatar) {
                    top.linkTo(parent.top)
                    start.linkTo(parent.start)
                }
                .size(56.dp),
        )
        Text(
            text = "Amara Lind",
            style = MaterialTheme.typography.titleMedium,
            modifier = Modifier.constrainAs(name) {
                top.linkTo(avatar.top, margin = 4.dp)
                start.linkTo(avatar.end, margin = 12.dp)
                end.linkTo(parent.end)
                width = Dimension.fillToConstraints
            },
        )
        Text(
            text = "amara.lind@example.com",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.constrainAs(email) {
                bottom.linkTo(avatar.bottom, margin = 4.dp)
                start.linkTo(name.start)
                end.linkTo(parent.end)
                width = Dimension.fillToConstraints
            },
        )

        Text(
            text = "Orders",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.constrainAs(ordersLabel) {
                top.linkTo(avatar.bottom, margin = 16.dp)
                start.linkTo(parent.start)
            },
        )
        Text(
            text = "Member since",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.constrainAs(sinceLabel) {
                top.linkTo(ordersLabel.bottom, margin = 8.dp)
                start.linkTo(parent.start)
            },
        )
        Text(
            text = "12",
            style = MaterialTheme.typography.bodyMedium,
            modifier = Modifier.constrainAs(ordersValue) {
                baseline.linkTo(ordersLabel.baseline)
                start.linkTo(afterLabels)
            },
        )
        Text(
            text = "March 2024",
            style = MaterialTheme.typography.bodyMedium,
            modifier = Modifier.constrainAs(sinceValue) {
                baseline.linkTo(sinceLabel.baseline)
                start.linkTo(afterLabels)
            },
        )

        Block(
            label = "Up to the guideline",
            tone = 0,
            modifier = Modifier.constrainAs(startHalf) {
                top.linkTo(sinceLabel.bottom, margin = 16.dp)
                start.linkTo(parent.start)
                end.linkTo(half, margin = 4.dp)
                width = Dimension.fillToConstraints
                height = Dimension.value(48.dp)
            },
        )
        Block(
            label = "From the guideline",
            tone = 1,
            modifier = Modifier.constrainAs(endHalf) {
                top.linkTo(startHalf.top)
                start.linkTo(half, margin = 4.dp)
                end.linkTo(parent.end)
                width = Dimension.fillToConstraints
                height = Dimension.value(48.dp)
            },
        )

        OutlinedButton(
            onClick = {},
            modifier = Modifier.constrainAs(edit) { top.linkTo(startHalf.bottom, margin = 16.dp) },
        ) {
            Text(text = "Edit")
        }
        OutlinedButton(
            onClick = {},
            modifier = Modifier.constrainAs(share) { top.linkTo(edit.top) },
        ) {
            Text(text = "Share")
        }
        OutlinedButton(
            onClick = {},
            modifier = Modifier.constrainAs(signOut) { top.linkTo(edit.top) },
        ) {
            Text(text = "Sign out")
        }
    }
    Spacer(Modifier.height(4.dp))
}
