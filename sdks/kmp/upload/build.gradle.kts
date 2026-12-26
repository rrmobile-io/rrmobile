import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// io.rrmobile.kmp:upload: sends a recording to a backend with the rrweb Cloud protocol. No
// Compose. On the desktop it is written here, with Ktor's client; on Android it is the Android SDK's
// uploader, on iOS it is the iOS SDK's, and on the web it is rrweb's browser client
// (specs/platforms/kmp.md, "Uploader").
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
    alias(libs.plugins.maven.publish)
}

mavenPublishing {
    // Published as io.rrmobile.kmp:upload.
    coordinates(artifactId = "upload")
    pom {
        name.set("rrmobile Kotlin Multiplatform uploader")
        description.set("Sends the recordings of the rrmobile recorder to a backend, by WebSocket and by POST.")
    }
}

kotlin {
    explicitApi()

    // The public API is written in api/, and `checkKotlinAbi` fails when the code no longer matches.
    // `updateKotlinAbi` writes it again after a change that is meant.
    @OptIn(org.jetbrains.kotlin.gradle.dsl.abi.ExperimentalAbiValidation::class)
    abiValidation {
        filters {
            exclude {
                annotatedWith.add("io.rrmobile.kmp.RRMobileInternalApi")
            }
        }
    }

    android {
        namespace = "io.rrmobile.kmp.upload"
        compileSdk {
            version =
                release(37) {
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
        target.compilations
            .getByName("main")
            .cinterops
            .create("RRMobileUploadFace")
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

    // `ktorMain` holds the uploader that this SDK writes itself. It is common Kotlin with Ktor
    // and nothing of the JVM in it, so that another target could use it later. Only the desktop
    // does: Android and iOS do not get Ktor.
    applyDefaultHierarchyTemplate {
        common {
            group("ktor") {
                withJvm()
            }
        }
    }

    compilerOptions {
        // `RRMobileUpload` is an expect object: each target adds its own `start` to it.
        freeCompilerArgs.add("-Xexpect-actual-classes")
        optIn.add("io.rrmobile.kmp.RRMobileInternalApi")
    }

    sourceSets {
        commonMain.dependencies {
            // The uploader brings the recorder with it.
            api(project(":record"))
        }
        getByName("ktorMain").dependencies {
            implementation(libs.kotlinx.coroutines.core)
            implementation(libs.ktor.client.core)
            implementation(libs.ktor.client.websockets)
        }
        androidMain.dependencies {
            // The Android SDK's uploader sends on Android.
            api(libs.rrmobile.android.upload)
        }
        getByName("androidHostTest").dependencies {
            implementation(kotlin("test"))
        }
        iosTest.dependencies {
            implementation(kotlin("test"))
        }
        wasmJsMain.dependencies {
            // rrweb's browser client sends on the web.
            implementation(npm("@rrweb/browser-client", libs.versions.rrwebBrowserClient.get()))
        }
        wasmJsTest.dependencies {
            implementation(kotlin("test"))
        }
        jvmMain.dependencies {
            // Ktor's engine on the desktop. It needs no module of the JDK beyond `java.base`.
            implementation(libs.ktor.client.okhttp)
        }
        jvmTest.dependencies {
            implementation(kotlin("test"))
            implementation(libs.kotlinx.coroutines.test)
            // A backend on this machine, for the tests of what is really sent.
            implementation(libs.ktor.server.cio)
            implementation(libs.ktor.server.websockets)
        }
    }
}

tasks.withType<Test>().configureEach {
    // The cases of options from data, which the tests read from the specs.
    inputs.file(rootProject.file("../../specs/conformance/options-from-data.md"))
}
