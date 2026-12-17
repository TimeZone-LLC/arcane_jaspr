import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dev.arcane.docs"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dev.arcane.docs"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // An explicit release request must never produce a debug-signed artifact.
    val customPath = providers.environmentVariable("ARCANE_ANDROID_KEY_PROPERTIES").orNull
    val propertiesFile = rootProject.file(customPath ?: "key.properties")
    val mode = providers.environmentVariable("ARCANE_ANDROID_SIGNING").orNull
        ?: if (customPath != null || propertiesFile.exists()) "release" else "preview"
    val signer = when (mode) {
        "preview" -> signingConfigs.getByName("debug")
        "release" -> {
            require(propertiesFile.isFile) {
                "Android release signing requires a key.properties file."
            }
            val values = Properties()
            propertiesFile.inputStream().use { values.load(it) }
            fun requiredValue(name: String): String =
                values.getProperty(name)?.takeIf { it.isNotBlank() }
                    ?: error("Missing Android signing property: $name")
            val keystore = propertiesFile.parentFile.resolve(requiredValue("storeFile"))
            require(keystore.isFile) { "Android signing storeFile does not exist." }
            signingConfigs.create("release") {
                storeFile = keystore
                storePassword = requiredValue("storePassword")
                keyAlias = requiredValue("keyAlias")
                keyPassword = requiredValue("keyPassword")
            }
        }
        else -> error("ARCANE_ANDROID_SIGNING must be preview or release.")
    }
    buildTypes {
        release {
            signingConfig = signer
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
