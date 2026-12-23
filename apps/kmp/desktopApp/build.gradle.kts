import org.jetbrains.compose.desktop.application.dsl.TargetFormat

plugins {
    alias(libs.plugins.kotlin.jvm)
    alias(libs.plugins.compose.multiplatform)
    alias(libs.plugins.compose.compiler)
}

kotlin {
    jvmToolchain(17)
}

dependencies {
    implementation(project(":shared"))
    // The SDK's uploader, by local path like the rest of the SDK (settings.gradle.kts).
    implementation("io.rrmobile.kmp:uploader")
    implementation(libs.compose.runtime)
    implementation(libs.compose.foundation)
    implementation(libs.compose.ui)
    implementation(libs.compose.material3)
    implementation(libs.kotlinx.coroutines.swing)
}

compose.desktop {
    application {
        mainClass = "io.rrmobile.demo.kmp.MainKt"
        nativeDistributions {
            // The uploader keeps the visitor ID in the user's preferences, which a packaged app
            // has only with this module of the JDK.
            modules("java.prefs")
            targetFormats(TargetFormat.Dmg, TargetFormat.Msi, TargetFormat.Deb)
            packageName = "rrmobile-kmp"
            packageVersion = "1.0.0"
        }
    }
}
