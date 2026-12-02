import java.util.Properties
import java.io.FileInputStream

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.sevanest.worker.sevanest_worker_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.sevanest.worker.sevanest_worker_app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                val keyAliasProp = (keystoreProperties["keyAlias"] as? String)?.trim()
                val keyPasswordProp = keystoreProperties["keyPassword"] as? String
                val storePasswordProp = keystoreProperties["storePassword"] as? String
                val storeFilePath = (keystoreProperties["storeFile"] as? String)?.trim()

                val resolvedStoreFile = storeFilePath?.let { path ->
                    when {
                        file(path).exists() -> file(path)
                        rootProject.file(path).exists() -> rootProject.file(path)
                        else -> null
                    }
                }

                if (keyAliasProp != "sevanest_release" ||
                    keyPasswordProp.isNullOrBlank() ||
                    storePasswordProp.isNullOrBlank() ||
                    resolvedStoreFile == null ||
                    resolvedStoreFile.name != "sevanest-release-key.jks"
                ) {
                    throw GradleException(
                        "Release signing configuration in '${keystorePropertiesFile.name}' is invalid. " +
                        "Release builds require keyAlias='sevanest_release', storeFile pointing to 'sevanest-release-key.jks', " +
                        "and non-blank storePassword/keyPassword."
                    )
                }

                keyAlias = keyAliasProp
                keyPassword = keyPasswordProp
                storeFile = resolvedStoreFile
                storePassword = storePasswordProp
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
                enableV4Signing = true
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

tasks.matching {
    it.name.endsWith("Release") && (
        it.name.startsWith("assemble") ||
            it.name.startsWith("package") ||
            it.name.startsWith("bundle") ||
            it.name.startsWith("install") ||
            it.name.startsWith("validateSigning")
        )
}.configureEach {
    doFirst {
        if (!keystorePropertiesFile.exists()) {
            throw GradleException(
                "Release build failed: '${keystorePropertiesFile.name}' was not found at ${keystorePropertiesFile.absolutePath}. " +
                "Release builds require the configured SevaNest release keystore (android/app/sevanest-release-key.jks) and must not fall back to debug or unsigned builds."
            )
        }
        val releaseSigning = android.signingConfigs.findByName("release")
        val releaseBuildSigning = android.buildTypes.getByName("release").signingConfig
        if (releaseBuildSigning?.name != "release" ||
            releaseSigning?.storeFile == null ||
            !releaseSigning.storeFile!!.exists() ||
            releaseSigning.keyAlias != "sevanest_release" ||
            releaseSigning.storePassword.isNullOrBlank() ||
            releaseSigning.keyPassword.isNullOrBlank()
        ) {
            throw GradleException(
                "Release build failed: release signingConfig must reference existing keystore 'sevanest-release-key.jks' " +
                "with alias 'sevanest_release'. Refusing to build with debug or incomplete signing."
            )
        }
    }
}


