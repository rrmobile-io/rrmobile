import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// io.rrmobile.kmp:record-coil: reads the address of an image that Coil 3 shows (feature spec 013, rules
// 57 to 65). Brings `record-compose` and Coil's `coil-compose-core`. `record-compose` depends on no image
// library: an app that uses Coil adds this one.
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
    alias(libs.plugins.compose.multiplatform)
    alias(libs.plugins.compose.compiler)
    alias(libs.plugins.maven.publish)
}

mavenPublishing {
    // Published as io.rrmobile.kmp:record-coil.
    coordinates(artifactId = "record-coil")
    pom {
        name.set("rrmobile image addresses from Coil")
        description.set("Records an image that Coil 3 shows by its address, for the rrmobile reader of Compose.")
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
        namespace = "io.rrmobile.kmp.coil"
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
    }

    iosArm64()
    iosSimulatorArm64()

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
        optIn.add("io.rrmobile.kmp.RRMobileInternalApi")
    }

    sourceSets {
        commonMain.dependencies {
            api(project(":record-compose"))
            implementation(libs.coil.compose.core)
        }
        jvmTest.dependencies {
            implementation(kotlin("test"))
            implementation(libs.compose.foundation)
            implementation(libs.compose.ui)
            implementation(libs.compose.ui.test)
            implementation(libs.compose.desktop.current.os)
            implementation(libs.kotlinx.coroutines.swing)
        }
    }
}
