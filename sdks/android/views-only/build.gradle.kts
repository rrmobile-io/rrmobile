plugins {
    alias(libs.plugins.android.library)
}

// Not published, and not part of the SDK. Its instrumented tests run the recorder and the
// uploader in an APK that has no Compose, no AppCompat and no Material Components, and record
// plain Android views there (feature spec 007, rules 40 and 41). Nothing may be added here that
// brings one of them.
android {
    namespace = "io.rrmobile.android.viewsonly"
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
}

dependencies {
    androidTestImplementation(project(":record"))
    androidTestImplementation(project(":upload"))
    androidTestImplementation(libs.okhttp.mockwebserver)
    androidTestImplementation(libs.androidx.test.runner)
    androidTestImplementation(libs.androidx.test.ext.junit)
}
