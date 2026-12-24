plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.compose.multiplatform)
    alias(libs.plugins.compose.compiler)
}

kotlin {
    @OptIn(org.jetbrains.kotlin.gradle.ExperimentalWasmDsl::class)
    wasmJs {
        browser {
            commonWebpackConfig {
                outputFileName = "kmp.js"
            }
        }
        binaries.executable()
    }

    sourceSets {
        wasmJsMain.dependencies {
            implementation(project(":shared"))
            // The uploader brings the recorder with it. On the web it starts rrweb's browser client.
            implementation("io.rrmobile.kmp:uploader")
            implementation(libs.compose.runtime)
            implementation(libs.compose.ui)
        }
    }
}
