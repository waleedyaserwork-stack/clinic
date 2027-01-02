import java.io.File

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeystore: File? = System.getenv("ANDROID_KEYSTORE_PATH")
    ?.let { File(it) }
    ?.takeIf { it.exists() }

android {
    namespace = "com.waleedyaser.clinic"
    // API 37 is required by flutter_local_notifications 23.2.0 / AndroidX Core.
    compileSdk = 37

    compileOptions {
        // flutter_local_notifications بيحتاج desugaring على أندرويد القديم
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.waleedyaser.clinic"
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

    // lint على release بيفشل بسبب باج في نسخة lint نفسها مع بعض البلاجنز
    // (java.util.List.removeLast) — مش بيأثر على الكود، فبنقفله للبناء ده.
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }

    signingConfigs {
        val ks = releaseKeystore
        if (ks != null) {
            create("release") {
                storeFile = ks
                storePassword = System.getenv("ANDROID_STORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            val ks = releaseKeystore
            signingConfig = if (ks != null) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
