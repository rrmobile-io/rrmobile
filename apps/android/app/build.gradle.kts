import java.util.Properties

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.compose.compiler)
    // Navigation 3 saves the shop's back stack, so its keys are @Serializable.
    alias(libs.plugins.kotlin.serialization)
}

// local.properties is never committed. It may hold two things for this app. A Gradle property of the
// same name, such as -PMAPS_API_KEY=, wins over the file, so a build for others can leave out what
// this machine has.
val localProperties = Properties().apply {
    val file = rootProject.file("local.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

fun setting(name: String, fallback: String): String =
    (providers.gradleProperty(name).orNull ?: localProperties.getProperty(name, fallback)).trim()

// Google Maps key (decision 17). Without it the store locator shows a "no map key" notice
// instead of the map.
val mapsApiKey: String = setting("MAPS_API_KEY", "")

// Where recordings are sent: the collector service of this repo. `adb reverse tcp:4100 tcp:4100`
// makes the development machine's port 4100 the device's own localhost.
val collectorUrl: String = setting("COLLECTOR_URL", "http://localhost:4100").trimEnd('/')

android {
    namespace = "io.rrmobile.demo"
    // Compose 1.13 (BOM 2026.12.00) needs Android API 37.1 to compile against.
    compileSdk {
        version = release(37) {
            minorApiLevel = 1
        }
    }

    defaultConfig {
        applicationId = "io.rrmobile.demo"
        minSdk = 24
        targetSdk = 37
        versionCode = 1
        versionName = "0.1.0"

        manifestPlaceholders["MAPS_API_KEY"] = mapsApiKey
        buildConfigField("boolean", "HAS_MAPS_KEY", mapsApiKey.isNotEmpty().toString())
        buildConfigField("String", "COLLECTOR_URL", "\"$collectorUrl\"")
    }

    buildTypes {
        // Release is shrunk and optimized by R8, as a real app is, so the SDK is tried the way
        // apps ship it. It is signed with the machine's debug key so it installs anywhere; the
        // app is never published, and a build for a store would bring its own key.
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
        buildConfig = true
        // Catalog row PLC-02 inflates an XML layout with AndroidViewBinding.
        viewBinding = true
    }
}

kotlin {
    compilerOptions {
        // The catalog shows experimental Compose APIs on purpose, so opt in once here.
        optIn.addAll(
            "androidx.compose.material3.ExperimentalMaterial3Api",
            "androidx.compose.material3.ExperimentalMaterial3ExpressiveApi",
            "androidx.compose.foundation.ExperimentalFoundationApi",
            "androidx.compose.foundation.layout.ExperimentalLayoutApi",
            "androidx.compose.ui.ExperimentalComposeUiApi",
            "androidx.compose.material3.adaptive.ExperimentalMaterial3AdaptiveApi",
        )
    }
}

dependencies {
    // The Android SDK under test, built from sdks/android (see settings.gradle.kts).
    // The uploader brings the recorder with it; the recorder is named for the markers.
    implementation("io.rrmobile.android:record")
    // The recorder's reader of Compose, with the Compose markers and RecordedWebView.
    implementation("io.rrmobile.android:record-compose")
    implementation("io.rrmobile.android:upload")

    val composeBom = platform(libs.androidx.compose.bom)
    implementation(composeBom)

    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.foundation)
    implementation(libs.androidx.compose.material3)
    // Batch 4: navigation that changes form with the window (NAV-17) and the two-pane
    // scaffolds (NAV-18). Their versions come from the Compose BOM.
    implementation(libs.androidx.compose.material3.adaptive.navigation.suite)
    implementation(libs.androidx.compose.material3.adaptive)
    implementation(libs.androidx.compose.material3.adaptive.layout)
    implementation(libs.androidx.compose.material3.adaptive.navigation)
    // Batch 5: animated vector drawables (GFX-06). Its version comes from the Compose BOM.
    implementation(libs.androidx.compose.animation.graphics)
    implementation(libs.androidx.compose.ui.tooling.preview)
    debugImplementation(libs.androidx.compose.ui.tooling)

    implementation(libs.androidx.activity.compose)

    // Two navigation libraries on purpose (decision 12):
    // the catalog uses Navigation Compose, the shop uses Navigation 3.
    implementation(libs.androidx.navigation.compose)
    implementation(libs.androidx.navigation3.runtime)
    implementation(libs.androidx.navigation3.ui)

    // Network images (GFX-03) and the product video (PLC-05).
    implementation(libs.coil.compose)
    implementation(libs.coil.network.okhttp)
    implementation(libs.androidx.media3.exoplayer)
    implementation(libs.androidx.media3.ui.compose)

    // Batch 2: the camera for search by photo (PLC-06), the checkout's confirmation
    // animation (PLC-07), a ConstraintLayout screen (LAY-15) and the store map (PLC-04).
    implementation(libs.androidx.camera.camera2)
    implementation(libs.androidx.camera.lifecycle)
    implementation(libs.androidx.camera.compose)
    implementation(libs.lottie.compose)
    implementation(libs.androidx.constraintlayout.compose)
    implementation(libs.maps.compose)

    // Batch 6: classic Views inside Compose (PLC-02: AndroidViewBinding and AndroidFragment), and
    // two chart libraries (PLC-08): Vico draws in Compose, MPAndroidChart is a View.
    implementation(libs.androidx.compose.ui.viewbinding)
    implementation(libs.androidx.fragment.compose)
    implementation(libs.vico.compose.m3)
    implementation(libs.mpandroidchart)

    // The recorded web page (PLC-03): WebViewAssetLoader serves bundled pages from an https origin.
    implementation(libs.androidx.webkit)

    // The Views side of the app: the same shop and catalog built with XML layouts, AppCompat and
    // Material Components, as most View apps are. The catalog shows every widget of these libraries.
    implementation(libs.androidx.appcompat)
    implementation(libs.material)
    implementation(libs.androidx.fragment.ktx)
    implementation(libs.androidx.constraintlayout)
    implementation(libs.androidx.recyclerview)
    implementation(libs.androidx.viewpager2)
    implementation(libs.androidx.viewpager)
    implementation(libs.androidx.coordinatorlayout)
    implementation(libs.androidx.swiperefreshlayout)
    implementation(libs.androidx.cardview)
    implementation(libs.androidx.drawerlayout)
    implementation(libs.androidx.slidingpanelayout)
    implementation(libs.androidx.gridlayout)
    implementation(libs.androidx.transition)
    implementation(libs.androidx.dynamicanimation)
    implementation(libs.androidx.preference.ktx)
    implementation(libs.androidx.vectordrawable.animated)
    implementation(libs.flexbox)
    // The View counterparts of libraries the Compose side already uses: Coil's ImageView loader,
    // Media3's PlayerView, CameraX's PreviewView and Lottie's LottieAnimationView. The map is
    // Google's MapView, which Maps for Compose brings with it.
    implementation(libs.coil)
    implementation(libs.androidx.media3.ui)
    implementation(libs.androidx.camera.view)
    implementation(libs.lottie)
}
