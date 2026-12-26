// Checks the Kotlin code of the Flutter and React Native SDKs with ktlint and detekt, both with their
// defaults. That code is built only inside an app that uses the package, so it has no build of its own
// to hold the two tools, as sdks/android and sdks/kmp have. This one builds nothing and is not released.
// From the repo root, with the Gradle of the Android SDK:
//
//   sdks/android/gradlew -p .agents/skills/repo-check/kotlin ktlintCheck detekt
//   sdks/android/gradlew -p .agents/skills/repo-check/kotlin ktlintFormat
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
