import java.util.Base64

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// What `--dart-define=…` gave the build: Flutter hands the defines to Gradle in base64, with commas
// between. The Kotlin code that starts the recording reads the collector service's address from them.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.mapNotNull { item ->
            val define = String(Base64.getDecoder().decode(item)).split("=", limit = 2)
            if (define.size == 2) define[0] to define[1] else null
        }
        ?.toMap() ?: emptyMap()
val collectorUrl = (dartDefines["COLLECTOR_URL"] ?: "http://localhost:4100").replace("\\", "\\\\").replace("\"", "\\\"")

android {
    namespace = "io.rrmobile.demo.flutter"
    // Compose 1.13 (BOM 2026.12.00), used by the app's own native screens, needs Android API
    // 37.1 to compile against.
    compileSdk {
        version = release(37) {
            minorApiLevel = 1
        }
    }
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "io.rrmobile.demo.flutter"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        buildConfigField("String", "COLLECTOR_URL", "\"$collectorUrl\"")
        buildConfigField("boolean", "START_IN_DART", "${dartDefines["RECORDING_START"] == "dart"}")
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// The app's own native views and screen: a ComposeView in a platform view (PLC-02) and a
// Compose activity in front of Flutter (NAV-21). The same releases as the repo's Android app.
dependencies {
    // The Android SDK, which the app's Kotlin code starts (DemoRecording.kt). The Flutter packages
    // bring the same artifacts; settings.gradle.kts takes them from sdks/android.
    implementation("io.rrmobile.android:recorder:0.2.0")
    implementation("io.rrmobile.android:uploader:0.2.0")

    val composeBom = platform("androidx.compose:compose-bom:2026.12.00")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.activity:activity-compose:1.13.0")
}
