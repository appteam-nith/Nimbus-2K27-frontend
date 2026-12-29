import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release key of the Play Store. The file is not in Git, see docs/09_BACKEND_INTEGRATION.md.
val releaseKey = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

// Without an API_URL the app shows demo data. Such a build must never reach the Play Store,
// so the release key refuses it. Flutter passes the values of config.json on like this.
if (!releaseKey.isEmpty) {
    val apiUrl = (findProperty("dart-defines") as String? ?: "").split(",")
        .map { String(Base64.getDecoder().decode(it)) }
        .firstOrNull { it.startsWith("API_URL=") }?.substringAfter("=") ?: ""
    gradle.taskGraph.whenReady {
        val release = allTasks.any { it.project == project && it.name == "compileFlutterBuildRelease" }
        if (release && !apiUrl.startsWith("https://")) {
            throw GradleException(
                "This release would show demo data, because API_URL is not the https address of the " +
                    "server. Add --dart-define-from-file=config.json and check API_URL in config.json."
            )
        }
    }
}

android {
    namespace = "in.ac.nith.nimbus"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "in.ac.nith.nimbus"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!releaseKey.isEmpty) {
            create("release") {
                storeFile = file(releaseKey.getProperty("storeFile"))
                storePassword = releaseKey.getProperty("storePassword")
                keyAlias = releaseKey.getProperty("keyAlias")
                keyPassword = releaseKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without the release key the debug key signs, so everyone can build.
            signingConfig = signingConfigs.getByName(
                if (releaseKey.isEmpty) "debug" else "release"
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
