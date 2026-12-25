import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// io.rrmobile.kmp:record-navigation: names screens from Navigation Compose (feature spec 013, rules 51
// to 56). Brings `record` and Navigation Compose. `record`, `upload` and `record-compose` do not
// depend on a navigation library: an app that uses Navigation Compose adds this one.
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
    alias(libs.plugins.compose.multiplatform)
    alias(libs.plugins.compose.compiler)
    // The tests name a destination by a class, as an app with type-safe routes does.
    alias(libs.plugins.kotlin.serialization)
    alias(libs.plugins.maven.publish)
}

mavenPublishing {
    // Published as io.rrmobile.kmp:record-navigation.
    coordinates(artifactId = "record-navigation")
    pom {
        name.set("rrmobile screen names from Navigation Compose")
        description.set("Names the screens of an rrmobile recording from the routes of Navigation Compose.")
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
        namespace = "io.rrmobile.kmp.navigation"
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

    sourceSets {
        commonMain.dependencies {
            api(project(":record"))
            api(libs.navigation.compose)
            implementation(libs.compose.runtime)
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
