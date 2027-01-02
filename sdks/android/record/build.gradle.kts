plugins {
    alias(libs.plugins.android.library)
    // For the instrumented tests only, which build small Compose screens to record. The recorder
    // itself has no composable and names no Compose type. The compiler still marks each of its
    // classes with an annotation of Compose's runtime, which nothing loads (consumer-rules.pro).
    alias(libs.plugins.compose.compiler)
    // Publishes the artifact to Maven Central (decision 0025). Group, version and the
    // rest of the POM are in gradle.properties.
    alias(libs.plugins.maven.publish)
}

android {
    // The artifact's Kotlin package (decision 0025).
    namespace = "io.rrmobile.android"
    // The instrumented tests run with Compose 1.13 (BOM 2026.12.00), which needs Android API 37.1
    // to compile against.
    compileSdk {
        version =
            release(37) {
                minorApiLevel = 1
            }
    }

    defaultConfig {
        minSdk = 24
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        // Keeps the names the recorder reads of AppCompat, Material and React Native when an app shrinks its code.
        consumerProguardFiles("consumer-rules.pro")
        // The version every recording carries, from gradle.properties. The code reads it from here.
        buildConfigField("String", "SDK_VERSION", "\"${providers.gradleProperty("VERSION_NAME").get()}\"")
    }

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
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
        // What the artifact record-compose needs of the recorder is public and marked with this
        // annotation, which the recorder's own code may use freely.
        optIn.add("io.rrmobile.android.internal.RRMobileInternalApi")
    }
}

mavenPublishing {
    // Published as io.rrmobile.android:record.
    coordinates(artifactId = "record")
    pom {
        name.set("rrmobile Android recorder")
        description
            .set(
                "Records the UI of an Android app as structure, never as pixels, in the wireframe format that rrmobile converts to rrweb events for replay.",
            )
    }
}

dependencies {
    // The recorder does not know Compose: its reader is the artifact record-compose, which an app
    // with Compose screens adds (feature spec 007, rule 40). It does not bring AppCompat or
    // Material Components either (rule 41): a view of theirs is told by its class name, and the
    // few classes that call their methods (internal/LibraryViews.kt) load only when such a view
    // is on the screen.
    compileOnly(libs.androidx.appcompat)
    compileOnly(libs.material)
    // Only because the Compose compiler, which the instrumented tests need, runs on every
    // compilation of a module and wants Compose's runtime there. The recorder uses none of it,
    // and neither do the unit tests.
    compileOnly(platform(libs.androidx.compose.bom))
    compileOnly(libs.androidx.compose.runtime)
    testImplementation(platform(libs.androidx.compose.bom))
    testImplementation(libs.androidx.compose.runtime)
    // Flow is part of the public API (recordAsFlow). The Android artifact brings the main dispatcher.
    api(libs.kotlinx.coroutines.core)
    implementation(libs.kotlinx.coroutines.android)
    // Records the page inside a web view (feature 004): addDocumentStartJavaScript and addWebMessageListener.
    implementation(libs.androidx.webkit)

    // The reader for Compose is used in the recorder's own version only. This brings nothing: it
    // says that an app which has record-compose gets it in this version or a newer one.
    constraints {
        api(project(":record-compose"))
    }

    testImplementation(libs.junit)
    testImplementation(libs.org.json)

    // The instrumented tests record both toolkits, with the reader for Compose beside the recorder.
    androidTestImplementation(project(":record-compose"))
    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.androidx.compose.foundation)
    // Material 3 is what apps are built with; the tests record its components.
    androidTestImplementation(libs.androidx.compose.material3)
    androidTestImplementation(libs.androidx.compose.ui.test.junit4)
    // The Views the tests record: what apps are built with.
    androidTestImplementation(libs.androidx.appcompat)
    androidTestImplementation(libs.material)
    androidTestImplementation(libs.androidx.recyclerview)
    androidTestImplementation(libs.androidx.test.runner)
    androidTestImplementation(libs.androidx.test.ext.junit)
    // The activity ComposeTestRule starts, in the test app only: a debugImplementation would come
    // along to an app that builds this module from source.
    androidTestImplementation(libs.androidx.compose.ui.test.manifest)
}

tasks.withType<Test>().configureEach {
    // The cases of options from data, which the tests read from the specs.
    inputs.file(rootProject.file("../../specs/conformance/options-from-data.md"))
    // The keep rules, which a test compares with the names the recorder looks up.
    inputs.file("consumer-rules.pro")
}
