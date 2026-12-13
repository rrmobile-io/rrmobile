package com.example.rrmobile.compose

import android.os.Bundle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.fragment.app.FragmentActivity
import com.example.rrmobile.compose.sdk.Recording

// A FragmentActivity, so catalog row PLC-02 can show a fragment with AndroidFragment. It is a
// ComponentActivity too, so nothing else changes.
class MainActivity : FragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            RrmobileApp()
        }
    }

    override fun onResume() {
        super.onResume()
        // Another activity in front (NAV-21) gave the recorder its own name as the screen name.
        Recording.screenReturned()
    }
}
