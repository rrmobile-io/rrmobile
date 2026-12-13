plugins {
    alias(libs.plugins.android.library)
    // The recorder has no composable functions of its own. The plugin is here
    // for the instrumented tests, which build small Compose screens to record.
    alias(libs.plugins.compose.compiler)
}

android {
    // Placeholder package until the final name is chosen (decision 0014).
    namespace = "com.example.rrmobile"
    // Compose 1.13 (BOM 2026.12.00) needs Android API 37.1 to compile against.
    compileSdk {
        version = release(37) {
            minorApiLevel = 1
        }
    }

    defaultConfig {
        minSdk = 24
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        // Keeps the Compose field names the recorder reads when an app shrinks its code.
        consumerProguardFiles("consumer-rules.pro")
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
    }
}

dependencies {
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.ui)
    // Flow is part of the public API (recordAsFlow). The Android artifact brings the main dispatcher.
    api(libs.kotlinx.coroutines.core)
    implementation(libs.kotlinx.coroutines.android)
    // Records the page inside a web view (feature 004): addDocumentStartJavaScript and addWebMessageListener.
    implementation(libs.androidx.webkit)

    testImplementation(libs.junit)

    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.androidx.compose.foundation)
    // Material 3 is what apps are built with; the tests record its components.
    androidTestImplementation(libs.androidx.compose.material3)
    androidTestImplementation(libs.androidx.compose.ui.test.junit4)
    androidTestImplementation(libs.androidx.test.runner)
    androidTestImplementation(libs.androidx.test.ext.junit)
    debugImplementation(platform(libs.androidx.compose.bom))
    debugImplementation(libs.androidx.compose.ui.test.manifest)
}
