// Top-level build file. Versions live in gradle/libs.versions.toml.
//
// Kotlin is built into the Android Gradle plugin (AGP 9 and newer), so the
// org.jetbrains.kotlin.android plugin is not applied anywhere.
plugins {
    alias(libs.plugins.android.library) apply false
    alias(libs.plugins.compose.compiler) apply false
    alias(libs.plugins.maven.publish) apply false
    alias(libs.plugins.binary.compatibility.validator) apply false
    alias(libs.plugins.ktlint) apply false
    alias(libs.plugins.detekt) apply false
}

// How the code is laid out, and what is known to go wrong in Kotlin code: ktlint and detekt, both with
// their defaults (README.md, "Lint and format"). With -PlintFiles they read only the files it names, by
// their full paths with a `:` between them, as the check before a commit does.
val lintFiles =
    providers
        .gradleProperty("lintFiles")
        .orNull
        ?.split(File.pathSeparator)
        ?.map(::File)
        ?.toSet()

fun PatternFilterable.onlyLintFiles() {
    if (lintFiles != null) exclude { !it.isDirectory && it.file !in lintFiles }
}

allprojects {
    apply(plugin = "org.jlleitschuh.gradle.ktlint")
    extensions.configure<org.jlleitschuh.gradle.ktlint.KtlintExtension> {
        version.set(rootProject.libs.versions.ktlint)
        filter { onlyLintFiles() }
    }
    // Always reads every file. When it reads only what changed, it goes on failing for a file that was
    // deleted or renamed.
    tasks.withType<org.jlleitschuh.gradle.ktlint.tasks.BaseKtLintCheckTask>().configureEach { outputs.upToDateWhen { false } }
    tasks.withType<dev.detekt.gradle.Detekt>().configureEach { onlyLintFiles() }
    plugins.withId("com.android.library") {
        apply(plugin = "dev.detekt")
        extensions.configure<dev.detekt.gradle.extensions.DetektExtension> {
            buildUponDefaultConfig.set(true)
            config.setFrom(rootProject.file("detekt.yml"))
            // The Kotlin code of every source set, the instrumented tests included.
            source.setFrom("src")
        }
    }
}

// The public API of each released artifact is written in its api/ folder. `checkKotlinAbi` fails when
// the code no longer matches it, and `updateKotlinAbi` writes it again after a change that is meant.
//
// sdks/kmp has the same two tasks from Kotlin's own plugin, `abiValidation`. That one finds nothing in
// an Android library whose Kotlin is built into the Android Gradle plugin: it was tried with Kotlin
// 2.4.10, 2.4.21 and 2.5.0. So JetBrains' older validator is given the classes here. Its own plugin does
// not know such a library either (github.com/Kotlin/binary-compatibility-validator/issues/312), so only
// its two task types are used. When Kotlin's own works, this block goes and the task names stay.
val validatorLibraries = listOf(libs.asm.asProvider(), libs.asm.tree, libs.kotlin.metadata.jvm)
subprojects {
    val released = this
    plugins.withId("com.vanniktech.maven.publish") {
        plugins.withId("com.android.library") {
            val validatorClasspath =
                configurations.detachedConfiguration(
                    *validatorLibraries.map { dependencies.create(it.get()) }.toTypedArray(),
                )
            val written = layout.projectDirectory.file("api/${released.name}.api")
            val dump =
                tasks.register<kotlinx.validation.KotlinApiBuildTask>("dumpKotlinAbi") {
                    // What an app gets: the release build, Kotlin and Java.
                    inputClassesDirs.from(
                        tasks.named("compileReleaseKotlin"),
                        tasks.named<JavaCompile>("compileReleaseJavaWithJavac").flatMap { it.destinationDirectory },
                    )
                    outputApiFile.set(layout.buildDirectory.file("abi/${released.name}.api"))
                    runtimeClasspath.from(validatorClasspath)
                    // What only the SDK's own artifacts use, always in one version, is not the API.
                    nonPublicMarkers.add("io.rrmobile.android.internal.RRMobileInternalApi")
                    // The Android Gradle plugin makes it.
                    ignoredClasses.add("io.rrmobile.android.BuildConfig")
                    doLast {
                        val found = outputApiFile.get().asFile.length() > 0
                        if (!found) {
                            throw GradleException("No public API was found in ${released.path}: its classes were not read.")
                        }
                    }
                }
            val check =
                tasks.register<kotlinx.validation.KotlinApiCompareTask>("checkKotlinAbi") {
                    group = "verification"
                    description = "Compares the public API with the one written in api/."
                    projectApiFile.set(written)
                    generatedApiFile.set(dump.flatMap { it.outputApiFile })
                }
            val update =
                tasks.register<Copy>("updateKotlinAbi") {
                    group = "other"
                    description = "Writes the public API to api/."
                    from(dump.flatMap { it.outputApiFile })
                    into(written.asFile.parentFile)
                }
            check.configure { mustRunAfter(update) }
            tasks.matching { it.name == "check" }.configureEach { dependsOn(check) }
        }
    }
}
