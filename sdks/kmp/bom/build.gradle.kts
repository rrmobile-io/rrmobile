// io.rrmobile.kmp:bom, the bill of materials: an app names one version here and leaves it out of
// the SDK's other artifacts. It holds no code and brings nothing into an app. Each artifact's own
// Gradle metadata then names its part for each target, in the same version.
plugins {
    `java-platform`
    alias(libs.plugins.maven.publish)
}

mavenPublishing {
    // Published as io.rrmobile.kmp:bom, with the version of the artifacts it lists.
    coordinates(artifactId = "bom")
    pom {
        name.set("rrmobile Kotlin Multiplatform BOM")
        description.set("One version for the artifacts of the rrmobile Kotlin Multiplatform SDK, and the Android SDK it was released with.")
    }
}

dependencies {
    constraints {
        // Every artifact this build publishes. Add a new one here.
        api(project(":record"))
        api(project(":record-compose"))
        api(project(":upload"))
        api(project(":record-navigation"))
        api(project(":record-coil"))
        // The Android SDK, for an app that also adds one of its artifacts in Android code.
        api(libs.rrmobile.android.record)
        api(libs.rrmobile.android.record.compose)
        api(libs.rrmobile.android.upload)
    }
}
