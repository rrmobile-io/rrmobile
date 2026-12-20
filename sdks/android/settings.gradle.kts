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

// Builds io.rrmobile.android:recorder and :uploader, which are released to Maven Central (decision 0025).
rootProject.name = "rrmobile-android"
include(":recorder")
include(":uploader")
// Not released: runs the recorder in an APK with no Compose (feature spec 007, rule 40).
include(":views-only")
