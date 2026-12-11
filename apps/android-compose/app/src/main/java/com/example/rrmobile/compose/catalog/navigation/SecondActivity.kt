package com.example.rrmobile.compose.catalog.navigation

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.AppFrame
import com.example.rrmobile.compose.R

/**
 * Catalog row NAV-21: the app's only other activity. It is here so that a screen change that
 * happens outside Compose navigation can be tested. It renders under the same settings as the
 * main activity, and does nothing but close.
 */
class SecondActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            AppFrame {
                SecondScreen(
                    onClose = {
                        // The catalog row tells this apart from the back gesture, which reports RESULT_CANCELED.
                        setResult(RESULT_OK)
                        finish()
                    },
                )
            }
        }
    }
}

@Composable
private fun SecondScreen(onClose: () -> Unit) {
    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(text = "Second activity") },
                navigationIcon = {
                    IconButton(onClick = onClose, modifier = Modifier.testTag("NAV-21-close-icon")) {
                        Icon(painter = painterResource(R.drawable.ic_close), contentDescription = "Close")
                    }
                },
            )
        },
        containerColor = MaterialTheme.colorScheme.background,
        modifier = Modifier.testTag("NAV-21-screen"),
    ) { padding ->
        Column(
            modifier = Modifier.fillMaxSize().padding(padding).padding(24.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Text(text = "This is SecondActivity", style = MaterialTheme.typography.headlineSmall)
            Text(
                text = "A separate activity with a window of its own, started from catalog row NAV-21. " +
                    "It follows the theme, the direction and the font scale chosen in the settings.",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Button(onClick = onClose, modifier = Modifier.testTag("NAV-21-close")) {
                Text(text = "Close this activity")
            }
        }
    }
}
