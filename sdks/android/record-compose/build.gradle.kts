plugins {
    alias(libs.plugins.android.library)
    // For the one composable of this artifact, RecordedWebView.
    alias(libs.plugins.compose.compiler)
    // Publishes the artifact to Maven Central (decision 0025). Group, version and the
    // rest of the POM are in gradle.properties.
    alias(libs.plugins.maven.publish)
}

android {
    // The artifact's Kotlin package (decision 0040).
    namespace = "io.rrmobile.android.compose"
    // Android API 37.1, as the recorder: its instrumented tests run this artifact with Compose 1.13
    // (BOM 2026.12.00), which needs it to compile against.
    compileSdk {
        version =
            release(37) {
                minorApiLevel = 1
            }
    }

    defaultConfig {
        minSdk = 24
        // Keeps the names the reader reads of Compose, and the class the recorder finds it by,
        // when an app shrinks its code.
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
    explicitApi()

    // As the recorder: written for Kotlin 2.2 and its standard library.
    coreLibrariesVersion = "2.2.0"
    compilerOptions {
        languageVersion.set(org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_2_2)
        apiVersion.set(org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_2_2)
        // What the reader needs of the recorder is marked with this annotation there.
        optIn.add("io.rrmobile.android.internal.RRMobileInternalApi")
    }
}

mavenPublishing {
    // Published as io.rrmobile.android:record-compose.
    coordinates(artifactId = "record-compose")
    pom {
        name.set("rrmobile Android recorder for Jetpack Compose")
        description
            .set("Reads Jetpack Compose screens for the rrmobile Android recorder, and holds the Compose markers and RecordedWebView.")
    }
}

dependencies {
    // The recorder, in the same version: the reader is its part for Compose.
    api(project(":record"))
    // The lowest Compose the reader reads (feature spec 007, rule 40). It is a dependency, so
    // Gradle moves an app with an older Compose up to it, and an app with a newer one keeps its own.
    // The markers are modifiers, so Compose's UI is part of this artifact's API.
    api(libs.androidx.compose.ui.floor)

    testImplementation(libs.junit)
    // The instrumented tests of Compose screens are in the recorder's module, :record, beside those
    // of Android views: they share one base class and read the recorder's internal classes.
}
