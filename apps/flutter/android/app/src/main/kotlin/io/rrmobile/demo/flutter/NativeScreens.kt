package io.rrmobile.demo.flutter

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

// The small Compose screens of the app's own: PLC-02 shows one inside a Flutter screen, and
// NAV-21 opens one as an activity in front of Flutter. They hold made-up text only.

/** Material 3 colors that follow the phone's light or dark setting. */
@Composable
fun DemoTheme(content: @Composable () -> Unit) {
  MaterialTheme(
      colorScheme = if (isSystemInDarkTheme()) darkColorScheme() else lightColorScheme(),
      content = content,
  )
}

/** A text, a field and a button with a tap count: what both screens show. */
@Composable
private fun ScreenBody(title: String, text: String, taps: Int, onTap: () -> Unit) {
  var note by rememberSaveable { mutableStateOf("") }
  Text(title, style = MaterialTheme.typography.titleLarge)
  Text(text, style = MaterialTheme.typography.bodyMedium)
  OutlinedTextField(
      value = note,
      onValueChange = { note = it },
      label = { Text("A note") },
      singleLine = true,
      modifier = Modifier.fillMaxWidth(),
  )
  Button(onClick = onTap) { Text("Tap me: $taps") }
}

/** PLC-02: the Compose screen inside a platform view. */
@Composable
fun EmbeddedScreen(title: String) {
  var taps by rememberSaveable { mutableIntStateOf(0) }
  Surface(modifier = Modifier.fillMaxSize()) {
    Column(
        modifier = Modifier.padding(12.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
      ScreenBody(title, "Drawn by Jetpack Compose in a ComposeView.", taps) { taps += 1 }
    }
  }
}

/**
 * NAV-21: an activity Flutter does not own, with a Compose screen. It hands back how many times
 * its button was tapped, whether it is closed by its Close button or by the back button.
 */
class NativeScreenActivity : ComponentActivity() {
  private var taps by mutableIntStateOf(0)

  override fun onCreate(savedInstanceState: Bundle?) {
    enableEdgeToEdge()
    super.onCreate(savedInstanceState)
    val title = intent.getStringExtra(EXTRA_TITLE) ?: "A native screen"
    taps = savedInstanceState?.getInt(EXTRA_TAPS) ?: 0
    report()
    setContent {
      DemoTheme {
        Surface(modifier = Modifier.fillMaxSize()) {
          Column(
              modifier = Modifier.safeDrawingPadding().padding(24.dp),
              verticalArrangement = Arrangement.spacedBy(12.dp),
          ) {
            ScreenBody(title, "This activity is not Flutter's: Compose draws it.", taps) {
              taps += 1
              report()
            }
            Text("A short list", style = MaterialTheme.typography.titleSmall)
            for (item in listOf("First item", "Second item", "Third item")) {
              Text(item, modifier = Modifier.padding(vertical = 8.dp))
              HorizontalDivider()
            }
            OutlinedButton(onClick = { finish() }) { Text("Close") }
          }
        }
      }
    }
  }

  override fun onSaveInstanceState(outState: Bundle) {
    super.onSaveInstanceState(outState)
    outState.putInt(EXTRA_TAPS, taps)
  }

  /** Sets the result the activity hands back, so it is right however the activity closes. */
  private fun report() {
    setResult(RESULT_OK, Intent().putExtra(EXTRA_TAPS, taps))
  }

  companion object {
    const val EXTRA_TITLE = "title"
    const val EXTRA_TAPS = "taps"
  }
}
