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
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        // MPAndroidChart (catalog row PLC-08) is published on JitPack only. Nothing else is
        // looked up there.
        maven("https://jitpack.io") {
            content { includeGroup("com.github.PhilJay.MPAndroidChart") }
        }
    }
}

rootProject.name = "android"
include(":app")

// The Android SDK is used from this repo by local path, never a published version
// (apps/README.md). Gradle builds it with the app, so a change in sdks/android shows at once.
includeBuild("../../sdks/android") {
    dependencySubstitution {
        substitute(module("io.rrmobile.android:record")).using(project(":record"))
        substitute(module("io.rrmobile.android:record-compose")).using(project(":record-compose"))
        substitute(module("io.rrmobile.android:upload")).using(project(":upload"))
    }
}
