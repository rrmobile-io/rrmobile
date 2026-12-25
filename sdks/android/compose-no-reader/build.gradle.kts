plugins {
    alias(libs.plugins.android.library)
    // For the small Compose screen the test shows.
    alias(libs.plugins.compose.compiler)
}

// Not published, and not part of the SDK. Its instrumented test runs the recorder in an APK that
// has Compose and does not have the reader for it, the artifact record-compose: a Compose screen
// is then a placeholder (feature spec 007, rule 40). Nothing may be added here that brings
// record-compose.
android {
    namespace = "io.rrmobile.android.composenoreader"
    compileSdk {
        version =
            release(37) {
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
    // The Compose compiler runs on every compilation of a module and wants Compose's runtime there.
    compileOnly(platform(libs.androidx.compose.bom))
    compileOnly(libs.androidx.compose.runtime)

    androidTestImplementation(project(":record"))
    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.androidx.compose.foundation)
    // The activity the test shows its screen in, ComponentActivity, and its entry in the manifest.
    androidTestImplementation(libs.androidx.compose.ui.test.manifest)
    androidTestImplementation(libs.androidx.test.runner)
    androidTestImplementation(libs.androidx.test.ext.junit)
}
