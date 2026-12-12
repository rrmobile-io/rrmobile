plugins {
    alias(libs.plugins.android.library)
    // The uploader has no composable functions of its own. The plugin is here
    // for the instrumented tests, which record a small Compose screen.
    alias(libs.plugins.compose.compiler)
}

android {
    // Placeholder package until the final name is chosen (decision 0014).
    namespace = "com.example.rrmobile.uploader"
    compileSdk {
        version = release(37) {
            minorApiLevel = 1
        }
    }

    defaultConfig {
        minSdk = 24
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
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
    // The uploader's options hold the recorder's options, so an app that uses the uploader sees the recorder too.
    api(project(":recorder"))
    // WebSocket and HTTP. Android has no WebSocket client of its own (decision 0015).
    implementation(libs.okhttp)
    // The Compose compiler plugin, which the tests need, wants the runtime on every class path.
    // An app has it already: the recorder depends on Compose.
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.runtime)

    testImplementation(libs.junit)
    testImplementation(libs.okhttp.mockwebserver)
    testImplementation(libs.org.json)

    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.androidx.compose.foundation)
    androidTestImplementation(libs.androidx.compose.material3)
    androidTestImplementation(libs.androidx.compose.ui.test.junit4)
    androidTestImplementation(libs.androidx.test.runner)
    androidTestImplementation(libs.androidx.test.ext.junit)
    androidTestImplementation(libs.okhttp.mockwebserver)
    debugImplementation(platform(libs.androidx.compose.bom))
    debugImplementation(libs.androidx.compose.ui.test.manifest)
}
