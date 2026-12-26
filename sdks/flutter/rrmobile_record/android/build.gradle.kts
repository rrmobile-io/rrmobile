// The Android side of rrmobile_record: the guest of the Android SDK's recorder (feature spec
// 012, rule 1). It is built by the app that uses the package, with the app's Flutter.
group = "io.rrmobile.flutter.record"
version = "0.2.0"

buildscript {
    val kotlinVersion = "2.4.20"
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.3.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
}

// The native SDK this package was released with. In this repo the app's settings.gradle.kts
// includes sdks/android as a build, which takes the artifact's place.
val rrmobileAndroidVersion = "0.2.1"

android {
    namespace = "io.rrmobile.flutter.record"

    // Android 37.1 or newer, as the Android SDK asks of everything that depends on it.
    compileSdk {
        version =
            release(37) {
                minorApiLevel = 1
            }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
    }

    defaultConfig {
        minSdk = 24
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // api: the uploader package reads the recorder's options from its own module.
    api("io.rrmobile.android:record:$rrmobileAndroidVersion")
    // The Android SDK's reader of Jetpack Compose, which brings Compose UI. A Flutter app has no
    // Compose of its own, so it is added only for an app that says its Android code has Compose
    // screens, with rrmobile.compose=true in android/gradle.properties
    // (specs/platforms/flutter.md, "Name and package", rule 4).
    if (project.findProperty("rrmobile.compose")?.toString() == "true") {
        api("io.rrmobile.android:record-compose:$rrmobileAndroidVersion")
    }
}
