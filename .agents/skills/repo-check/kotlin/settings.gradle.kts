dependencyResolutionManagement {
    repositories {
        mavenCentral()
    }
    versionCatalogs {
        // The versions of ktlint and detekt are the Android SDK's.
        create("libs") {
            from(files("../../../../sdks/android/gradle/libs.versions.toml"))
        }
    }
}

rootProject.name = "kotlin-lint"
