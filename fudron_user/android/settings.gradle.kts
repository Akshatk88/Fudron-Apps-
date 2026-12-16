pluginManagement {
    val flutterSdkPath = run {
        // The `flutter` command that started this build exports its own SDK as
        // FLUTTER_ROOT. Prefer it over local.properties: that file is shared by
        // every Flutter that touches the project (the stock SDK, the one the IDE
        // runs `pub get` with, Shorebird's fork) and is rewritten by whichever
        // ran last. Mid-build it can name a *different* SDK than the one running
        // the build, which is how `shorebird release` ended up asking for the
        // stock SDK's engine ("Could not find io.flutter:arm64_v8a_release").
        //
        // local.properties stays the fallback for builds not started by the
        // flutter tool, e.g. Android Studio running Gradle directly.
        val fromTool =
            System.getenv("FLUTTER_ROOT")?.takeIf {
                it.isNotBlank() && file("$it/packages/flutter_tools/gradle").isDirectory
            }
        if (fromTool != null) {
            fromTool
        } else {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val fromFile = properties.getProperty("flutter.sdk")
            assert(fromFile != null) { "flutter.sdk not set in local.properties" }
            fromFile
        }
    }
    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.0.1" apply false
    id("org.jetbrains.kotlin.android") version "2.3.20" apply false
    id("com.google.gms.google-services") version "4.4.2" apply false
}

// The Flutter Gradle plugin looks the SDK up itself, from the `flutter.sdk`
// Gradle property first and local.properties second. Hand it the same SDK as
// above so the plugin that is applied and the engine it asks for always match
// the Flutter that is running the build.
val sdkFromFlutterTool: String? =
    System.getenv("FLUTTER_ROOT")?.takeIf {
        it.isNotBlank() && file("$it/packages/flutter_tools/gradle").isDirectory
    }
if (sdkFromFlutterTool != null) {
    gradle.beforeProject {
        extensions.extraProperties.set("flutter.sdk", sdkFromFlutterTool)
    }
}

include(":app")
