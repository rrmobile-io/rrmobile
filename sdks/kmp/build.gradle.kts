// Top-level build file. Versions live in gradle/libs.versions.toml.
plugins {
    alias(libs.plugins.android.kotlin.multiplatform.library) apply false
    alias(libs.plugins.kotlin.multiplatform) apply false
    alias(libs.plugins.compose.multiplatform) apply false
    alias(libs.plugins.compose.compiler) apply false
    alias(libs.plugins.kotlin.serialization) apply false
    alias(libs.plugins.maven.publish) apply false
    alias(libs.plugins.ktlint) apply false
    alias(libs.plugins.detekt) apply false
}

// The group and the version are in gradle.properties, where the plugin that publishes reads them.
allprojects {
    group = providers.gradleProperty("GROUP").get()
    version = providers.gradleProperty("VERSION_NAME").get()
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
    plugins.withId("org.jetbrains.kotlin.multiplatform") {
        apply(plugin = "dev.detekt")
        extensions.configure<dev.detekt.gradle.extensions.DetektExtension> {
            buildUponDefaultConfig.set(true)
            config.setFrom(rootProject.file("detekt.yml"))
            // The Kotlin code of every target, and the tests.
            source.setFrom("src")
        }
    }
}

// The web target's tests run in Node, with the npm packages the target names: `wasmJsNodeTest`.
// Those packages are locked by kotlin-js-store/wasm/yarn.lock, which is committed, so a test run
// installs the versions that were reviewed. A build that would change the file fails;
// `./gradlew kotlinWasmUpgradeYarnLock` rewrites it after a package changed what it needs. An app
// that uses the SDK has a lock file of its own.
plugins.withType<org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnPlugin> {
    the<org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnRootExtension>().apply {
        yarnLockMismatchReportProperty.set(org.jetbrains.kotlin.gradle.targets.js.yarn.YarnLockMismatchReport.FAIL)
        reportNewYarnLockProperty.set(true)
        yarnLockAutoReplaceProperty.set(false)
    }
}

// The tests use the converter as it is in this repo, not the one on npm: they take the package from
// sdks/convert, where `pnpm --filter @rrmobile/convert pack:local` builds it as it would be
// published, as the example app does. Kotlin's Gradle plugin takes only a
// version as a yarn resolution, so the folder is written into the workspace's package.json after
// the plugin made it. The path starts at build/wasm, where the plugin installs the npm packages.
val wasmPackageJson = layout.buildDirectory.file("wasm/package.json")
val localConverter = layout.projectDirectory.dir("../convert/build/package")
tasks.matching { it.name == "wasmRootPackageJson" }.configureEach {
    doLast {
        if (!localConverter.file("package.json").asFile.exists()) {
            throw GradleException(
                "The web target's tests need the converter of this repo. Run `pnpm install` and then " +
                    "`pnpm --filter @rrmobile/convert pack:local` from the repo root, and run them again.",
            )
        }
        val file = wasmPackageJson.get().asFile
        val empty = "\"resolutions\": {}"
        val text = file.readText()
        if (empty !in text) throw GradleException("build/wasm/package.json is not as expected: the local converter cannot be named in it.")
        file.writeText(text.replace(empty, "\"resolutions\": { \"@rrmobile/convert\": \"file:../../../convert/build/package\" }"))
    }
}
