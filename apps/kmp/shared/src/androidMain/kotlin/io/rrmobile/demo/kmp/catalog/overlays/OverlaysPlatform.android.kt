package io.rrmobile.demo.kmp.catalog.overlays

import android.Manifest
import android.content.Intent
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag

@Composable
internal actual fun SystemOverlayButtons(onResult: (String) -> Unit) {
    val context = LocalContext.current
    val askForCamera = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        onResult(if (granted) "Camera permission: granted" else "Camera permission: not granted")
    }

    OutlinedButton(
        onClick = {
            Toast.makeText(context, "A toast from the system", Toast.LENGTH_SHORT).show()
            onResult("A toast was asked for")
        },
        modifier = Modifier.testTag("OVL-14-toast"),
    ) {
        Text(text = "Show a toast")
    }
    OutlinedButton(
        onClick = { askForCamera.launch(Manifest.permission.CAMERA) },
        modifier = Modifier.testTag("OVL-14-permission"),
    ) {
        Text(text = "Ask for the camera")
    }
    OutlinedButton(
        onClick = {
            val send = Intent(Intent.ACTION_SEND)
                .setType("text/plain")
                .putExtra(Intent.EXTRA_TEXT, "Linen Button Midi, from the demo shop")
            context.startActivity(Intent.createChooser(send, "Share a product"))
            onResult("The share sheet was asked for")
        },
        modifier = Modifier.testTag("OVL-14-share"),
    ) {
        Text(text = "Open the share sheet")
    }
}

@Composable
internal actual fun ContextMenuAreaDemo(onResult: (String) -> Unit) {
}

@Composable
internal actual fun TooltipAreaDemo() {
}
