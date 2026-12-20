package io.rrmobile.demo

import android.os.Bundle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.fragment.app.FragmentActivity
import io.rrmobile.demo.sdk.DemoMode
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.ViewsLink

// A FragmentActivity, so catalog row PLC-02 can show a fragment with AndroidFragment. It is a
// ComponentActivity too, so nothing else changes.
class MainActivity : FragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        // The website's live demo starts the app with a token in its launch intent.
        val demo = DemoMode.begin(intent)
        // A test can name a section of the Compose catalog in the launch intent.
        val route = if (savedInstanceState == null && !demo) ViewsLink.composeRoute(intent) else null
        setContent {
            RrmobileApp(openShop = demo, openRoute = route)
        }
        // A test can name a screen of the Views side in the launch intent.
        if (savedInstanceState == null) ViewsLink.open(this, intent)
    }

    override fun onResume() {
        super.onResume()
        // Another activity in front (NAV-21) gave the recorder its own name as the screen name.
        Recording.screenReturned()
    }
}
