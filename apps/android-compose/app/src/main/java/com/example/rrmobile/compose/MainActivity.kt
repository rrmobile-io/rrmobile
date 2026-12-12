package com.example.rrmobile.compose

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import com.example.rrmobile.compose.sdk.Recording

class MainActivity : ComponentActivity() {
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
