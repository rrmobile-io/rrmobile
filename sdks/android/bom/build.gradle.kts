// io.rrmobile.android:bom, the bill of materials: an app names one version here and leaves it out
// of the SDK's other artifacts. It holds no code and brings nothing into an app.
plugins {
    `java-platform`
    alias(libs.plugins.maven.publish)
}

mavenPublishing {
    // Published as io.rrmobile.android:bom, with the version of the artifacts it lists.
    coordinates(artifactId = "bom")
    pom {
        name.set("rrmobile Android BOM")
        description.set("One version for the artifacts of the rrmobile Android SDK.")
    }
}

dependencies {
    constraints {
        // Every artifact this build publishes. Add a new one here.
        api(project(":record"))
        api(project(":record-compose"))
        api(project(":upload"))
    }
}
