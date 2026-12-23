pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.5.3" apply false
    id("org.jetbrains.kotlin.android") version "2.4.20" apply false
    // The Compose compiler for the app's own Compose screens (PLC-02, NAV-21): Kotlin's version.
    id("org.jetbrains.kotlin.plugin.compose") version "2.4.20" apply false
}

include(":app")

// The rrmobile packages depend on io.rrmobile.android:recorder and :uploader. In this repo they
// come from the SDK's sources, so a change Flutter needs in the SDK is built with the app.
includeBuild("../../../sdks/android") {
    dependencySubstitution {
        substitute(module("io.rrmobile.android:recorder")).using(project(":recorder"))
        substitute(module("io.rrmobile.android:uploader")).using(project(":uploader"))
    }
}
