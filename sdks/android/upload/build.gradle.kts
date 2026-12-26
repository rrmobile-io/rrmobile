plugins {
    alias(libs.plugins.android.library)
    // The uploader has no composable functions of its own. The plugin is here
    // for the instrumented tests, which record a small Compose screen.
    alias(libs.plugins.compose.compiler)
    // Publishes the artifact to Maven Central (decision 0025). Group, version and the
    // rest of the POM are in gradle.properties.
    alias(libs.plugins.maven.publish)
}

android {
    // The artifact's Kotlin package (decision 0025).
    namespace = "io.rrmobile.android.upload"
    compileSdk {
        version =
            release(37) {
                minorApiLevel = 1
            }
    }

    defaultConfig {
        minSdk = 24
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
    }
}

kotlin {
    explicitApi()

    // Written for Kotlin 2.2 and its standard library, which an app compiled with Kotlin 2.2 or
    // newer can read, as React Native 0.88's apps are: the compiler is newer, the metadata is not.
    coreLibrariesVersion = "2.2.0"
    compilerOptions {
        languageVersion.set(org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_2_2)
        apiVersion.set(org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_2_2)
    }
}

mavenPublishing {
    // Published as io.rrmobile.android:upload.
    coordinates(artifactId = "upload")
    pom {
        name.set("rrmobile Android uploader")
        description.set("Starts the rrmobile recorder in an Android app and sends its events to a backend with the rrweb Cloud protocol.")
    }
}

dependencies {
    // The uploader's options hold the recorder's options, so an app that uses the uploader sees the recorder too.
    api(project(":record"))
    // WebSocket and HTTP. Android has no WebSocket client of its own (decision 0015).
    implementation(libs.okhttp)
    // The Compose compiler plugin, which the tests need, wants the runtime on the class path it
    // compiles against. The uploader does not bring Compose into an app (feature spec 007, rule 40).
    compileOnly(platform(libs.androidx.compose.bom))
    compileOnly(libs.androidx.compose.runtime)

    // The unit tests are compiled with the plugin too.
    testImplementation(platform(libs.androidx.compose.bom))
    testImplementation(libs.androidx.compose.runtime)
    testImplementation(libs.junit)
    testImplementation(libs.okhttp.mockwebserver)
    testImplementation(libs.org.json)

    // The device tests show a Compose screen, which the recorder reads with its reader for Compose.
    androidTestImplementation(project(":record-compose"))
    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.androidx.compose.foundation)
    androidTestImplementation(libs.androidx.compose.material3)
    androidTestImplementation(libs.androidx.compose.ui.test.junit4)
    androidTestImplementation(libs.androidx.test.runner)
    androidTestImplementation(libs.androidx.test.ext.junit)
    androidTestImplementation(libs.okhttp.mockwebserver)
    // The activity ComposeTestRule starts, in the test app only: a debugImplementation would come
    // along to an app that builds this module from source.
    androidTestImplementation(libs.androidx.compose.ui.test.manifest)
}

tasks.withType<Test>().configureEach {
    // The cases of options from data, which the tests read from the specs.
    inputs.file(rootProject.file("../../specs/conformance/options-from-data.md"))
}
