// Top-level build file. Versions live in gradle/libs.versions.toml.
plugins {
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.android.kotlin.multiplatform.library) apply false
    alias(libs.plugins.kotlin.multiplatform) apply false
    alias(libs.plugins.kotlin.jvm) apply false
    alias(libs.plugins.kotlin.serialization) apply false
    alias(libs.plugins.compose.multiplatform) apply false
    alias(libs.plugins.compose.compiler) apply false
}

// The web target's npm packages are locked by kotlin-js-store/wasm/yarn.lock, which is committed.
// A build that would change the file fails; `./gradlew kotlinWasmUpgradeYarnLock` rewrites it
// after a library changed what it needs.
plugins.withType<org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnPlugin> {
    the<org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnRootExtension>().apply {
        yarnLockMismatchReportProperty.set(org.jetbrains.kotlin.gradle.targets.js.yarn.YarnLockMismatchReport.FAIL)
        reportNewYarnLockProperty.set(true)
        yarnLockAutoReplaceProperty.set(false)
    }
}

// The app uses the converter as it is in this repo, not the one on npm: the package is taken from
// sdks/convert, where `pnpm --filter @rrmobile/convert pack:local` builds it as it would be
// published. Kotlin's Gradle plugin takes only a version as a yarn
// resolution, so the folder is written into the workspace's package.json after the plugin made
// it. The path starts at build/wasm, where the plugin installs the npm packages.
val wasmPackageJson = layout.buildDirectory.file("wasm/package.json")
val localConverter = layout.projectDirectory.dir("../../sdks/convert/build/package")
tasks.matching { it.name == "wasmRootPackageJson" }.configureEach {
    doLast {
        if (!localConverter.file("package.json").asFile.exists()) {
            throw GradleException(
                "The web app needs the converter of this repo. Run `pnpm install` and then " +
                    "`pnpm --filter @rrmobile/convert pack:local` from the repo root, and build again.",
            )
        }
        val file = wasmPackageJson.get().asFile
        val empty = "\"resolutions\": {}"
        val text = file.readText()
        if (empty !in text) throw GradleException("build/wasm/package.json is not as expected: the local converter cannot be named in it.")
        // Ktor 3.6.3, the newest, asks for exactly ws 8.20.1, which has known security problems. Remove
        // the version here once Ktor asks for 8.23.0 or newer.
        val resolutions = "\"@rrmobile/convert\": \"file:../../../../sdks/convert/build/package\", \"ws\": \"^8.23.0\""
        file.writeText(text.replace(empty, "\"resolutions\": { $resolutions }"))
    }
}
