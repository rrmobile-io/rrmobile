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

// The Compose UI and the shop's logic, written once for every target.
include(":shared")
// One small module per target that only starts the shared app.
include(":androidApp")
include(":desktopApp")
include(":webApp")
// The iOS shell is the Xcode project in iosApp/, which builds :shared as a framework.
