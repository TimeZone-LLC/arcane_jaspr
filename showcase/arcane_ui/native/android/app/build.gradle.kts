import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dev.arcane.arcane_native"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.arcane.arcane_native"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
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
