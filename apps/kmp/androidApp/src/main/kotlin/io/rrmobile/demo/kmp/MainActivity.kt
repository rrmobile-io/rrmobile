package io.rrmobile.demo.kmp

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContracts
import io.rrmobile.demo.kmp.navigation.TestLink
import io.rrmobile.demo.kmp.platform.NativeScreen
import io.rrmobile.demo.kmp.sdk.DemoMode

/** The one window of the app on Android. Everything in it is the shared Compose app. */
class MainActivity : ComponentActivity() {
    private var onSecondClosed: ((String?) -> Unit)? = null
    private lateinit var secondActivity: ActivityResultLauncher<Intent>

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        // Catalog row NAV-21: the shared code asks for a native screen, and here that is an activity.
        secondActivity = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
            // The Close button reports RESULT_OK; the back gesture reports RESULT_CANCELED.
            onSecondClosed?.invoke(if (result.resultCode == RESULT_OK) "closed with its button" else "closed with Back")
            onSecondClosed = null
        }
        NativeScreen.open = { onClosed ->
            onSecondClosed = onClosed
            secondActivity.launch(Intent(this, SecondActivity::class.java))
        }

        // A check can name a screen: `--es rrmobileOpen catalog/TXT`, or the link rrmobiledemo-kmp://catalog/TXT.
        // The website's demo starts the app with a token, `--es rrmobileDemo <token>`, and on the
        // shop (sdk/DemoMode.kt). The recording has started by now, in KmpApplication.
        val demo = if (savedInstanceState == null) DemoMode.tokenOf(intent?.getStringExtra(DemoMode.PARAMETER)) else null
        demo?.let(DemoMode::begin)
        val link = when {
            savedInstanceState != null -> TestLink()
            demo != null -> TestLink(openShop = true)
            else -> TestLink.parse(named(intent))
        }
        setContent {
            RrmobileApp(openShop = link.openShop, openRoute = link.openRoute)
        }
    }

    override fun onDestroy() {
        NativeScreen.open = null
        super.onDestroy()
    }

    private fun named(intent: Intent?): String? {
        intent?.getStringExtra("rrmobileOpen")?.let { return it }
        val link = intent?.data ?: return null
        if (link.scheme != "rrmobiledemo-kmp") return null
        return (link.host.orEmpty() + link.path.orEmpty())
    }
}
