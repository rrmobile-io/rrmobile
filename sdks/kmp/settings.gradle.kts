pluginManagement {
    repositories {
        google {
            content {
                includeGroupByRegex("com\\.android.*")
                includeGroupByRegex("com\\.google.*")
                includeGroupByRegex("androidx.*")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositories {
        google {
            content {
                includeGroupByRegex("com\\.android.*")
                includeGroupByRegex("com\\.google.*")
                includeGroupByRegex("androidx.*")
            }
        }
        mavenCentral()
    }
}

// On Android this SDK calls the Android SDK, which it names by its published address. In this
// repo Gradle builds it from sdks/android in place of a release.
includeBuild("../android") {
    dependencySubstitution {
        substitute(module("io.rrmobile.android:record")).using(project(":record"))
        substitute(module("io.rrmobile.android:record-compose")).using(project(":record-compose"))
        substitute(module("io.rrmobile.android:upload")).using(project(":upload"))
    }
}

// Builds io.rrmobile.kmp:record, :record-compose and :upload, and the two optional artifacts
// :record-navigation and :record-coil.
rootProject.name = "rrmobile-kmp"
include(":record")
include(":record-compose")
include(":upload")
include(":record-navigation")
include(":record-coil")
// One version for all of them (decision 0041).
include(":bom")
