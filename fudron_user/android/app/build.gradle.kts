import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.appzeto.food_user_application"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.user.fudron"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName


        // Google Maps SDK key for live order tracking. Provide via env var
        manifestPlaceholders["MAPS_API_KEY"] = "[GCP_API_KEY]"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlin {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }


    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { rootProject.file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            // Keep rules for Razorpay checkout (R8 shrinks release builds).
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            // Sign with the real release key when android/key.properties exists
            // and names a keystore. Without it the build used to fail at the
            // very last step ("SigningConfig "release" is missing required
            // property "storeFile""), after the 10+ minute compile.
            //
            // Falling back to the debug key means `flutter build apk --release`
            // still produces an APK you can install and share for testing. A
            // debug-signed APK can NOT be published to the Play Store.
            val hasReleaseKey =
                keystorePropertiesFile.exists() &&
                    keystoreProperties["storeFile"] != null
            signingConfig =
                if (hasReleaseKey) {
                    signingConfigs.getByName("release")
                } else {
                    logger.warn(
                        "WARNING: android/key.properties not found - signing the " +
                            "release build with the DEBUG key (fine for testing, " +
                            "not accepted by the Play Store).",
                    )
                    signingConfigs.getByName("debug")
                }
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// >> GIT_ALL_IN_ONE:preBuildStartApi
tasks.named("preBuild") { dependsOn(rootProject.tasks.named("startApi")) }
// << GIT_ALL_IN_ONE:preBuildStartApi
