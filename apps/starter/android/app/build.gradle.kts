import java.net.URI
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// #if social-login-kakao|social-login-naver
// Social sign-in values of the manifest (Kakao scheme, Naver client). They live
// in android/social.properties, which is git-ignored; see social.properties.example.
// Without the file they are empty and the app still builds.
val social = Properties().apply {
    val file = rootProject.file("social.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

// #endif
// Release upload key: ANDROID_KEY_PROPERTIES points at a key.properties outside
// the repo (storeFile, keyAlias, storePasswordFile; absolute paths, the password
// file is used for both the store and the key). Without it the release build is
// signed with the debug key, so `flutter run --release` works (a store refuses it).
val releaseKeyProps: Properties? = System.getenv("ANDROID_KEY_PROPERTIES")
    ?.takeIf { it.isNotBlank() }
    ?.let { path ->
        Properties().apply { File(path).inputStream().use { load(it) } }
    }
val releaseStorePassword: String? = releaseKeyProps?.getProperty("storePasswordFile")
    ?.let { File(it).readText().trim() }

// The host whose https links open the app (App Links): the one of LINK_BASE_URL
// in env/*.json, so a dev and a prod build each take their own links.
val linkHost: String = (project.findProperty("dart-defines") as String?).orEmpty()
    .split(",").filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it)) }
    .lastOrNull { it.startsWith("LINK_BASE_URL=") }
    ?.substringAfter("=")?.let { URI(it).host ?: error("LINK_BASE_URL must be an address like https://app.example.com, not \"$it\"") }
    ?: "app.example.com"

android {
    namespace = "com.example.starter"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.starter"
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
        manifestPlaceholders["linkHost"] = linkHost
        // #if social-login-kakao
        manifestPlaceholders["kakaoNativeAppKey"] = social.getProperty("kakaoNativeAppKey", "")
        // #endif
        // #if social-login-naver
        manifestPlaceholders["naverClientId"] = social.getProperty("naverClientId", "")
        manifestPlaceholders["naverClientSecret"] = social.getProperty("naverClientSecret", "")
        manifestPlaceholders["naverClientName"] = social.getProperty("naverClientName", "")
        // #endif
        // #if ads
        // Google's test app id for every build type (debug, and the profile type
        // Flutter derives from it): real ads on your own device while developing
        // can get the AdMob account suspended. Release has its own line below.
        manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713"
        // #endif
    }

    signingConfigs {
        if (releaseKeyProps != null) {
            create("release") {
                storeFile = File(releaseKeyProps.getProperty("storeFile"))
                keyAlias = releaseKeyProps.getProperty("keyAlias")
                storePassword = releaseStorePassword
                keyPassword = releaseStorePassword
            }
        }
    }

    buildTypes {
        release {
            // #if ads
            // TODO: the app id of your AdMob app (it is public). Still the test id.
            manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713"
            // #endif
            if (releaseKeyProps != null) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                logger.warn("WARNING: ANDROID_KEY_PROPERTIES is not set; release is signed with the debug key.")
                signingConfig = signingConfigs.getByName("debug")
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
