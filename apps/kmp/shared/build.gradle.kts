import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
    alias(libs.plugins.compose.multiplatform)
    alias(libs.plugins.compose.compiler)
    alias(libs.plugins.kotlin.serialization)
}

kotlin {
    android {
        namespace = "io.rrmobile.demo.kmp.shared"
        // Compose 1.13 needs Android API 37.1 to compile against.
        compileSdk {
            version = release(37) {
                minorApiLevel = 1
            }
        }
        minSdk = 24
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_17)
        }
        androidResources {
            enable = true
        }
    }

    // The iOS shell, iosApp/, links this framework.
    listOf(iosArm64(), iosSimulatorArm64()).forEach { target ->
        target.binaries.framework {
            baseName = "Shared"
            isStatic = true
        }
    }

    jvm {
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_17)
        }
    }

    @OptIn(org.jetbrains.kotlin.gradle.ExperimentalWasmDsl::class)
    wasmJs {
        browser()
    }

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
        freeCompilerArgs.add("-Xexpect-actual-classes")
    }

    sourceSets {
        commonMain.dependencies {
            // The SDK: the recorder's calls, the root composable and the markers. `api`, so that
            // each target's entry point can call the SDK's record().
            api("io.rrmobile.kmp:record-compose")
            // The SDK's two optional artifacts: screen names from Navigation Compose, and the
            // address of a picture that Coil loads.
            implementation("io.rrmobile.kmp:record-navigation")
            implementation("io.rrmobile.kmp:record-coil")
            implementation(libs.compose.runtime)
            implementation(libs.compose.foundation)
            implementation(libs.compose.ui)
            implementation(libs.compose.material3)
            implementation(libs.compose.components.resources)
            // Navigation that changes form with the window (NAV-17) and the two-pane scaffolds (NAV-18).
            implementation(libs.compose.material3.adaptive.navigation.suite)
            implementation(libs.compose.material3.adaptive)
            implementation(libs.compose.material3.adaptive.layout)
            implementation(libs.compose.material3.adaptive.navigation)
            implementation(libs.androidx.lifecycle.runtime.compose)
            implementation(libs.androidx.lifecycle.viewmodel.compose)
            // Two navigation libraries on purpose, as in apps/android: the catalog uses
            // Navigation Compose, the shop uses Navigation 3.
            implementation(libs.androidx.navigation.compose)
            implementation(libs.androidx.navigation3.ui)
            // The system's back in shared code (platform/BackHandler): both navigation libraries
            // listen through this one.
            implementation(libs.androidx.navigationevent.compose)
            implementation(libs.kotlinx.coroutines.core)
            implementation(libs.kotlinx.serialization.core)
            // Network images (GFX-03), loaded through Ktor on every target.
            implementation(libs.coil.compose)
            implementation(libs.coil.network.ktor3)
            // Two libraries that draw in Compose on every target: charts (PLC-08) and the
            // order confirmation's Lottie animation (PLC-07).
            implementation(libs.vico.compose.m3)
            implementation(libs.compottie)
        }
        androidMain.dependencies {
            // The system bars and the activity's own callbacks.
            implementation(libs.androidx.activity.compose)
            // ConstraintLayout (LAY-15) and animated vector drawables (GFX-06), which only Android has.
            implementation(libs.androidx.constraintlayout.compose)
            implementation(libs.androidx.compose.animation.graphics)
            implementation(libs.ktor.client.okhttp)
            // What Android shows where Compose cannot draw: the product video (PLC-05), the
            // camera of search by photo (PLC-06) and the store map (PLC-04).
            implementation(libs.androidx.media3.exoplayer)
            implementation(libs.androidx.media3.ui.compose)
            implementation(libs.androidx.camera.camera2)
            implementation(libs.androidx.camera.lifecycle)
            implementation(libs.androidx.camera.compose)
            implementation(libs.maps.compose)
        }
        jvmMain.dependencies {
            implementation(libs.ktor.client.okhttp)
        }
        iosMain.dependencies {
            // The SDK's uploader, which starts the iOS SDK's. The iOS shell adds that SDK itself,
            // as the rrmobile Swift package.
            implementation("io.rrmobile.kmp:upload")
            implementation(libs.ktor.client.darwin)
        }
        wasmJsMain.dependencies {
            implementation(libs.ktor.client.js)
        }
    }
}

compose.resources {
    // The generated accessors: io.rrmobile.demo.kmp.resources.Res
    packageOfResClass = "io.rrmobile.demo.kmp.resources"
    // The app modules show the same icons, such as the close icon of the native screen (NAV-21).
    publicResClass = true
}
