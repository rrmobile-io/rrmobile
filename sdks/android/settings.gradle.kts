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

// Builds io.rrmobile.android:record and :upload, which are released to Maven Central (decision 0025).
rootProject.name = "rrmobile-android"
include(":record")
include(":record-compose")
include(":upload")
// One version for the three (decision 0041).
include(":bom")
// Not released: runs the recorder in an APK with no Compose (feature spec 007, rule 40).
include(":views-only")
include(":compose-no-reader")
