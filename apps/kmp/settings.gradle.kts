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

rootProject.name = "kmp"

// The SDK, used by local path: Gradle builds it from sdks/kmp in place of a published release.
// That build includes sdks/android in the same way, for the Android SDK that the SDK calls on Android.
includeBuild("../../sdks/kmp") {
    dependencySubstitution {
        substitute(module("io.rrmobile.kmp:record")).using(project(":record"))
        substitute(module("io.rrmobile.kmp:record-compose")).using(project(":record-compose"))
        substitute(module("io.rrmobile.kmp:upload")).using(project(":upload"))
        substitute(module("io.rrmobile.kmp:record-navigation")).using(project(":record-navigation"))
        substitute(module("io.rrmobile.kmp:record-coil")).using(project(":record-coil"))
    }
}

// The Compose UI and the shop's logic, written once for every target.
include(":shared")
// One small module per target that only starts the shared app.
include(":androidApp")
include(":desktopApp")
include(":webApp")
// The iOS shell is the Xcode project in iosApp/, which builds :shared as a framework.
