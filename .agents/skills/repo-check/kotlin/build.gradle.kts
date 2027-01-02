// Checks the Kotlin code of the Flutter and React Native SDKs with ktlint and detekt. That code is built only inside an app that uses the package, so it has no build of its own
// to hold the two tools, as sdks/android and sdks/kmp have. This one builds nothing and is not released.
// From the repo root, with the Gradle of the Android SDK:
//
//   sdks/android/gradlew -p .agents/skills/repo-check/kotlin ktlintCheck detekt
//   sdks/android/gradlew -p .agents/skills/repo-check/kotlin ktlintFormat
//
// `detektSizes` measures the functions of every SDK, for ../scripts/complex-functions.mjs.
//
// With -PlintFiles they read only the files it names, by their full paths with a `:` between them, as
// the check before a commit does.
plugins {
    `jvm-ecosystem`
}

// What a published library has for a program on the JVM, among its other variants.
fun tool(name: String) =
    configurations.create(name) {
        attributes {
            attribute(Category.CATEGORY_ATTRIBUTE, objects.named(Category.LIBRARY))
            attribute(Usage.USAGE_ATTRIBUTE, objects.named(Usage.JAVA_RUNTIME))
            attribute(Bundling.BUNDLING_ATTRIBUTE, objects.named(Bundling.EXTERNAL))
            attribute(TargetJvmEnvironment.TARGET_JVM_ENVIRONMENT_ATTRIBUTE, objects.named(TargetJvmEnvironment.STANDARD_JVM))
        }
    }

val ktlint = tool("ktlint")
val detekt = tool("detekt")

dependencies {
    "ktlint"("io.github.ktlint.core:ktlint-cli:${libs.versions.ktlint.get()}")
    "detekt"("dev.detekt:detekt-cli:${libs.versions.detekt.get()}")
}

val repo = file("../../../..")
val lintFiles =
    providers
        .gradleProperty("lintFiles")
        .orNull
        ?.split(File.pathSeparator)
        ?.map(::File)
        ?.toSet()

// Gradle's build scripts in Groovy are left out: neither tool reads them.
val code =
    fileTree(repo.resolve("sdks")) {
        include("flutter/rrmobile_*/android/**/*.kt", "flutter/rrmobile_*/android/**/*.kts")
        include("react-native/*/android/**/*.kt", "react-native/*/android/**/*.kts")
        exclude("**/build/**", "**/.gradle/**", "**/node_modules/**")
    }.filter { lintFiles == null || it in lintFiles }

fun registerKtlint(
    name: String,
    about: String,
    vararg options: String,
) = tasks.register<JavaExec>(name) {
    description = about
    classpath = ktlint
    mainClass = "io.github.ktlint.core.Main"
    // ktlint looks for what an app may set in .editorconfig from here up.
    workingDir = repo
    // With no file named it would read every Kotlin file of the repo.
    onlyIf { !code.isEmpty }
    args(*options, "--relative", *code.map { it.path }.toTypedArray())
}

registerKtlint("ktlintCheck", "Checks how the code is laid out.")
registerKtlint("ktlintFormat", "Lays the code out.", "--format")

fun registerDetekt(
    name: String,
    about: String,
    vararg options: String,
) = tasks.register<JavaExec>(name) {
    description = about
    classpath = detekt
    mainClass = "dev.detekt.cli.Main"
    workingDir = repo
    // The Kotlin code only, not the build scripts, as in sdks/android.
    val sources = code.filter { it.extension == "kt" }
    onlyIf { !sources.isEmpty }
    args("--build-upon-default-config", "--config", file("detekt.yml").path)
    // What was there when the check came. Only what is new fails.
    args("--baseline", file("detekt-baseline.xml").path, *options)
    args("--input", sources.joinToString(File.pathSeparator) { it.path })
}

registerDetekt("detekt", "Finds what is known to go wrong in Kotlin code.")
registerDetekt("detektBaseline", "Writes what detekt finds now to detekt-baseline.xml.", "--create-baseline")

// Every function over the limits of detekt.yml, listed or not, in the Kotlin code of all SDKs. The other
// two tasks leave out what is in a baseline, which names a function and does not say how large it is.
tasks.register<JavaExec>("detektSizes") {
    description = "Writes what is over a limit in the Kotlin code of all SDKs to build/sizes.xml."
    classpath = detekt
    mainClass = "dev.detekt.cli.Main"
    workingDir = repo
    val report = layout.buildDirectory.file("sizes.xml").get().asFile
    val sources =
        fileTree(repo.resolve("sdks")) {
            include("**/src/**/*.kt")
            exclude("**/build/**", "**/.gradle/**", "**/node_modules/**")
        }.filter { lintFiles == null || it in lintFiles }
    args("--build-upon-default-config", "--config", file("detekt.yml").path)
    args("--report", "checkstyle:${report.path}")
    args("--input", sources.joinToString(File.pathSeparator) { it.path })
    // What it finds is in the report, and is not for whoever runs this to read.
    standardOutput = java.io.ByteArrayOutputStream()
    errorOutput = standardOutput
    isIgnoreExitValue = true
    doFirst { report.delete() }
    doLast {
        // 2 says that there are findings. Anything else is a failure of detekt itself.
        val code = executionResult.get().exitValue
        if (code != 0 && code != 2) throw GradleException("detekt ended with $code:\n$standardOutput")
    }
}
