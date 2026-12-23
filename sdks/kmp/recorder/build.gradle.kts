import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// io.rrmobile.kmp:recorder: `record` for each target, the common calls and the types. No Compose.
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
}

kotlin {
    explicitApi()

    android {
        namespace = "io.rrmobile.kmp"
        compileSdk {
            version = release(37) {
                minorApiLevel = 1
            }
        }
        minSdk = 24
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_17)
        }
        // Tests of what is handed to the Android SDK, on this machine and with no device.
        withHostTest {}
    }

    // On iOS the iOS SDK records and sends. Kotlin is compiled against a description of that SDK's
    // Objective-C face and links nothing of it (feature spec 014, rule 15).
    listOf(iosArm64(), iosSimulatorArm64()).forEach { target ->
        target.compilations.getByName("main").cinterops.create("RRMobileRecorderFace")
    }

    jvm {
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_17)
        }
    }

    @OptIn(org.jetbrains.kotlin.gradle.ExperimentalWasmDsl::class)
    wasmJs {
        browser()
        // The web target's tests run in Node, with no page and no display: `wasmJsNodeTest`.
        nodejs()
    }

    compilerOptions {
        // `RRMobile` is an expect object: each target adds its own `record` to it.
        freeCompilerArgs.add("-Xexpect-actual-classes")
    }

    sourceSets {
        commonMain.dependencies {
            // `recordAsFlow`, and the one background thread of the desktop.
            implementation(libs.kotlinx.coroutines.core)
        }
        commonTest.dependencies {
            implementation(kotlin("test"))
        }
        androidMain.dependencies {
            // The Android SDK records on Android. An app can call it directly too.
            api(libs.rrmobile.android.recorder)
        }
        getByName("androidHostTest").dependencies {
            implementation(kotlin("test"))
        }
        iosTest.dependencies {
            implementation(kotlin("test"))
        }
        wasmJsMain.dependencies {
            // rrweb records the page, and the converter's plugin adds the Compose canvas to it.
            implementation(npm("@rrweb/record", libs.versions.rrwebRecord.get()))
            implementation(npm("@rrmobile/converter", libs.versions.rrmobileConverter.get()))
        }
    }
}
