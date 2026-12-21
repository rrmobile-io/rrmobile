plugins {
    alias(libs.plugins.android.library)
    // For the one composable the recorder has, RecordedWebView, and for the instrumented
    // tests, which build small Compose screens to record.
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
        // Keeps the names the recorder reads of Compose, AppCompat and Material when an app shrinks its code.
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

kotlin {
    // Written for Kotlin 2.2 and its standard library, which an app compiled with Kotlin 2.2 or
    // newer can read, as React Native 0.88's apps are: the compiler is newer, the metadata is not.
    coreLibrariesVersion = "2.2.0"
    compilerOptions {
        languageVersion.set(org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_2_2)
        apiVersion.set(org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_2_2)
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
    // Compose is read only in an app that has it (feature spec 007, rule 40): the recorder is
    // built against it and does not bring it. The same holds for AppCompat and Material
    // Components (rule 41): a view of theirs is told by its class name, and the few classes that
    // call their methods (internal/LibraryViews.kt) load only when such a view is on the screen.
    compileOnly(platform(libs.androidx.compose.bom))
    compileOnly(libs.androidx.compose.ui)
    compileOnly(libs.androidx.appcompat)
    compileOnly(libs.material)
    // Flow is part of the public API (recordAsFlow). The Android artifact brings the main dispatcher.
    api(libs.kotlinx.coroutines.core)
    implementation(libs.kotlinx.coroutines.android)
    // Records the page inside a web view (feature 004): addDocumentStartJavaScript and addWebMessageListener.
    implementation(libs.androidx.webkit)

    testImplementation(libs.junit)
    // The unit tests build Compose's path commands.
    testImplementation(platform(libs.androidx.compose.bom))
    testImplementation(libs.androidx.compose.ui)

    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.androidx.compose.foundation)
    // Material 3 is what apps are built with; the tests record its components.
    androidTestImplementation(libs.androidx.compose.material3)
    androidTestImplementation(libs.androidx.compose.ui.test.junit4)
    // The Views the tests record: what apps are built with.
    androidTestImplementation(libs.androidx.appcompat)
    androidTestImplementation(libs.material)
    androidTestImplementation(libs.androidx.recyclerview)
    androidTestImplementation(libs.androidx.test.runner)
    androidTestImplementation(libs.androidx.test.ext.junit)
    // The activity ComposeTestRule starts, in the test app only: a debugImplementation would come
    // along to an app that builds this module from source.
    androidTestImplementation(libs.androidx.compose.ui.test.manifest)
}
