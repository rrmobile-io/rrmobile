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
    }
}

rootProject.name = "android-compose"
include(":app")

// The Android SDK is used from this repo by local path, never a published version
// (apps/README.md). Gradle builds it with the app, so a change in sdks/android shows at once.
includeBuild("../../sdks/android") {
    dependencySubstitution {
        substitute(module("com.example.rrmobile:recorder")).using(project(":recorder"))
        substitute(module("com.example.rrmobile:uploader")).using(project(":uploader"))
    }
}
