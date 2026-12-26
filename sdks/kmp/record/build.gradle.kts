import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// io.rrmobile.kmp:record: `record` for each target, the common calls and the types. No Compose.
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
    alias(libs.plugins.maven.publish)
}

mavenPublishing {
    // Published as io.rrmobile.kmp:record.
    coordinates(artifactId = "record")
    pom {
        name.set("rrmobile Kotlin Multiplatform recorder")
        description.set(
            "Records the UI of a Kotlin Multiplatform app as structure, never as pixels, on Android, iOS, the desktop and the web. " +
                "Holds the calls and the types, and no Compose.",
        )
    }
}

// The version every recording carries is VERSION_NAME in gradle.properties. This writes it into a
// constant, which `RecordingSession.SDK_VERSION` reads.
val versionSource =
    tasks.register("generateVersionSource") {
        val version = providers.gradleProperty("VERSION_NAME")
        val folder = layout.buildDirectory.dir("generated/version")
        inputs.property("version", version)
        outputs.dir(folder)
        doLast {
            folder.get().file("Version.kt").asFile.writeText(
                """
                package io.rrmobile.kmp.internal

                internal const val VERSION_NAME: String = "${version.get()}"
                """.trimIndent() + "\n",
            )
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
        namespace = "io.rrmobile.kmp"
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
            .create("RRMobileRecordFace")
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
        // What the other modules need of the recorder is public and marked with this annotation, which
        // the recorder's own code may use freely.
        optIn.add("io.rrmobile.kmp.RRMobileInternalApi")
    }

    sourceSets {
        commonMain {
            kotlin.srcDir(versionSource)
        }
        commonMain.dependencies {
            // `recordAsFlow`, and the one background thread of the desktop.
            implementation(libs.kotlinx.coroutines.core)
            // The text that `RecordOptions.from` and `UploadOptions.from` read.
            implementation(libs.kotlinx.serialization.json)
        }
        commonTest.dependencies {
            implementation(kotlin("test"))
        }
        androidMain.dependencies {
            // The Android SDK records on Android. An app can call it directly too.
            api(libs.rrmobile.android.record)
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
            implementation(npm("@rrmobile/convert", libs.versions.rrmobileConverter.get()))
        }
    }
}

tasks.withType<Test>().configureEach {
    // The cases of options from data, which the tests read from the specs.
    inputs.file(rootProject.file("../../specs/conformance/options-from-data.md"))
}
