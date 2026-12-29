import org.jetbrains.kotlin.gradle.ExperimentalKotlinGradlePluginApi
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.AbstractKotlinCompile
import org.jetbrains.kotlin.gradle.tasks.KotlinNativeCompile

// io.rrmobile.kmp:record-compose: the Compose reader and the markers. Brings `record`.
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kotlin.multiplatform.library)
    alias(libs.plugins.compose.multiplatform)
    alias(libs.plugins.compose.compiler)
    alias(libs.plugins.maven.publish)
}

mavenPublishing {
    // Published as io.rrmobile.kmp:record-compose.
    coordinates(artifactId = "record-compose")
    pom {
        name.set("rrmobile Kotlin Multiplatform reader of Compose")
        description.set("Reads Compose Multiplatform screens for the rrmobile recorder, with the markers that block, mask and ignore.")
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
        namespace = "io.rrmobile.kmp.compose"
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

    // `skikoMain` holds the reader: the targets where Compose draws with Skia and no other SDK
    // reads the screen. On Android the Android SDK reads, and the reader is not built.
    @OptIn(ExperimentalKotlinGradlePluginApi::class)
    applyDefaultHierarchyTemplate {
        common {
            group("skiko") {
                withJvm()
                group("ios")
                withWasmJs()
            }
        }
    }

    compilerOptions {
        freeCompilerArgs.add("-Xexpect-actual-classes")
        optIn.add("io.rrmobile.kmp.RRMobileInternalApi")
    }

    sourceSets {
        commonMain.dependencies {
            api(project(":record"))
            implementation(libs.compose.runtime)
            implementation(libs.compose.ui)
            implementation(libs.compose.foundation)
            implementation(libs.kotlinx.coroutines.core)
        }
        androidMain.dependencies {
            // On Android the Android SDK reads Compose, from its artifact for Compose: its reader,
            // and the markers that this module's markers call.
            api(libs.rrmobile.android.record.compose)
        }
        iosTest.dependencies {
            implementation(kotlin("test"))
        }
        jvmTest.dependencies {
            implementation(kotlin("test"))
            implementation(libs.compose.material3)
            implementation(libs.compose.ui.test)
            implementation(libs.compose.desktop.current.os)
            implementation(libs.kotlinx.coroutines.swing)
        }
    }
}

// The reader uses declarations that Compose marks `internal`: the order nodes are drawn in, what
// a node says for accessibility, a gradient's colors, the keyboard a text field asks for (feature
// spec 013, rule 3). Compose's `ui` modules and `foundation` are named as friend modules of this
// one, the compiler option that lets a module's tests use the module's internal declarations. No
// source file turns the compiler's visibility check off. All of those uses are in one file,
// `internal/ComposeInternals.kt`.
fun isComposeFriend(file: File): Boolean =
    file.path.contains("org.jetbrains.compose.ui") || file.path.contains("androidx.compose.ui") ||
        file.path.contains("org.jetbrains.compose.foundation") || file.path.contains("androidx.compose.foundation")

tasks.withType<AbstractKotlinCompile<*>>().configureEach {
    if (!name.contains("Android")) friendPaths.from(libraries.filter { isComposeFriend(it) })
}
tasks.withType<KotlinNativeCompile>().configureEach {
    // A native test has this module as its own friend, which the option would take the place of.
    if (name.startsWith("compileTest")) return@configureEach
    val friends = libraries.filter { isComposeFriend(it) }
    compilerOptions.freeCompilerArgs.addAll(
        provider { listOf("-friend-modules=" + friends.files.joinToString(File.pathSeparator)) },
    )
}
