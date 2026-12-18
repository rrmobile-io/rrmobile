plugins {
    alias(libs.plugins.android.library)
    // The recorder has no composable functions of its own. The plugin is here
    // for the instrumented tests, which build small Compose screens to record.
    alias(libs.plugins.compose.compiler)
    // Publishes the artifact to Maven Central (decision 0025). Group, version and the
    // rest of the POM are in gradle.properties.
    alias(libs.plugins.maven.publish)
}

android {
    // The artifact's Kotlin package (decision 0025).
    namespace = "io.rrmobile.android"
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

mavenPublishing {
    // Published as io.rrmobile.android:recorder.
    coordinates(artifactId = "recorder")
    pom {
        name.set("rrmobile Android recorder")
        description.set("Records the UI of an Android app as structure, never as pixels, in the wireframe format that rrmobile converts to rrweb events for replay.")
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
