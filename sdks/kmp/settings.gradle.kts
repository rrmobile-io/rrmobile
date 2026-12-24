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
        substitute(module("io.rrmobile.android:recorder")).using(project(":recorder"))
        substitute(module("io.rrmobile.android:uploader")).using(project(":uploader"))
    }
}

// Builds io.rrmobile.kmp:recorder, :compose and :uploader, and the two optional artifacts
// :navigation and :coil.
rootProject.name = "rrmobile-kmp"
include(":recorder")
include(":compose")
include(":uploader")
include(":navigation")
include(":coil")
