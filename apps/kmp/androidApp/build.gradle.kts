import java.util.Properties

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.compose.compiler)
}

// local.properties is never committed. It may hold a Google Maps key for the store locator:
// MAPS_API_KEY=your-key. Without one the app builds and the map's place shows a notice.
val localProperties = Properties().apply {
    val file = rootProject.file("local.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val mapsApiKey: String = localProperties.getProperty("MAPS_API_KEY", "").trim()
// Where the collector service is, as the device sees it. `adb reverse tcp:4100 tcp:4100` makes
// the development machine's port the device's own localhost. local.properties may name another:
// COLLECTOR_URL=http://10.0.2.2:4100
val collectorUrl: String = localProperties.getProperty("COLLECTOR_URL", "http://localhost:4100").trim().trimEnd('/')

android {
    namespace = "io.rrmobile.demo.kmp"
    // Compose 1.13 needs Android API 37.1 to compile against.
    compileSdk {
        version = release(37) {
            minorApiLevel = 1
        }
    }

    defaultConfig {
        applicationId = "io.rrmobile.demo.kmp"
        minSdk = 24
        targetSdk = 37
        versionCode = 1
        versionName = "0.1.0"

        manifestPlaceholders["MAPS_API_KEY"] = mapsApiKey
        buildConfigField("String", "COLLECTOR_URL", "\"${collectorUrl.replace("\\", "\\\\").replace("\"", "\\\"")}\"")
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }
}

dependencies {
    implementation(project(":shared"))
    // The SDK's uploader, which on Android is the Android SDK's. It brings the recorder.
    implementation("io.rrmobile.kmp:uploader")
    implementation(libs.compose.runtime)
    implementation(libs.compose.foundation)
    implementation(libs.compose.ui)
    implementation(libs.compose.material3)
    implementation(libs.compose.components.resources)
    implementation(libs.androidx.activity.compose)
}
