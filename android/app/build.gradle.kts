import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Crash reporting. Both plugins need android/app/google-services.json, which
// comes from the Firebase console (`flutterfire configure`) and is kept out of
// a fresh clone. Applying them only when that file exists means the app still
// builds without it — Crashlytics simply stays off at runtime (see
// lib/core/error/crash_reporter.dart). The Crashlytics plugin also uploads the
// R8 mapping file, so release stack traces are readable.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}

// Release signing is read from android/key.properties, which is kept out of
// version control (see android/key.properties.example for the format).
//
// Without it a release build FAILS rather than quietly falling back to the
// debug keys: a debug-signed artifact is rejected by Play, and one that slips
// through cannot be updated by the real key afterwards. Debug and profile
// builds are unaffected, so a fresh clone still runs.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseSigning = keystorePropertiesFile.exists()
if (hasReleaseSigning) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
} else {
    gradle.taskGraph.whenReady {
        val buildsRelease = allTasks.any { task ->
            val name = task.name
            (name.startsWith("assemble") || name.startsWith("bundle") || name.startsWith("package")) &&
                name.contains("Release")
        }
        if (buildsRelease) {
            throw GradleException(
                "Release signing is not configured: android/key.properties is missing.\n" +
                    "Copy android/key.properties.example, point it at your upload keystore, " +
                    "and build again (see README > Releasing).",
            )
        }
    }
}

android {
    namespace = "com.codrax.roomtemp"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.codrax.roomtemp"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Only ever the real upload key. When it is missing the build has
            // already failed above, so there is no debug-signed fallback.
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

flutter {
    source = "../.."
}
