import java.io.FileInputStream
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

fun signingProp(propName: String, envName: String): String? {
    val fromFile = keystoreProperties.getProperty(propName)?.trim()
    if (!fromFile.isNullOrEmpty()) return fromFile
    val fromEnv = System.getenv(envName)?.trim()
    return if (!fromEnv.isNullOrEmpty()) fromEnv else null
}

val releaseStorePath = signingProp("storeFile", "ROPVATIKA_RELEASE_STORE_FILE")
val releaseStorePassword = signingProp("storePassword", "ROPVATIKA_RELEASE_STORE_PASSWORD")
val releaseKeyAlias = signingProp("keyAlias", "ROPVATIKA_RELEASE_KEY_ALIAS")
val releaseKeyPassword = signingProp("keyPassword", "ROPVATIKA_RELEASE_KEY_PASSWORD")

val releaseStoreFile = releaseStorePath?.let { path ->
    val direct = file(path)
    if (direct.isAbsolute) direct else rootProject.file(path)
}

val hasValidReleaseSigning =
    releaseStoreFile != null &&
    releaseStoreFile.exists() &&
    releaseStoreFile.isFile &&
    !releaseStorePassword.isNullOrBlank() &&
    !releaseKeyAlias.isNullOrBlank() &&
    !releaseKeyPassword.isNullOrBlank() &&
    !releaseKeyAlias.equals("androiddebugkey", ignoreCase = true)

android {
    namespace = "com.example.ropvatika_consultant"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Note: Production package ID change from com.example.* requires release-manager coordination.
        applicationId = "com.example.ropvatika_consultant"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasValidReleaseSigning) {
            create("release") {
                storeFile = releaseStoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            if (hasValidReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

gradle.taskGraph.whenReady {
    val buildingRelease = allTasks.any { task ->
        task.name.contains("Release", ignoreCase = true)
    }
    if (buildingRelease && !hasValidReleaseSigning) {
        throw GradleException(
            "Release build blocked: missing or invalid release signing configuration. " +
                "Provide apps/consultant/android/key.properties (storeFile, storePassword, keyAlias, keyPassword) " +
                "pointing to a real non-debug keystore or set ROPVATIKA_RELEASE_* environment variables. " +
                "Falling back to debug signing is disabled."
        )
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
