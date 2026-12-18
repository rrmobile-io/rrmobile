// Top-level build file. Versions live in gradle/libs.versions.toml.
//
// Kotlin is built into the Android Gradle plugin (AGP 9 and newer), so the
// org.jetbrains.kotlin.android plugin is not applied anywhere.
plugins {
    alias(libs.plugins.android.library) apply false
    alias(libs.plugins.compose.compiler) apply false
    alias(libs.plugins.maven.publish) apply false
}
