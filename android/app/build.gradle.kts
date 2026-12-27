import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Ключ подписи релиза — android/key.properties (gitignored; на CI его пишет
// _deploy_android.yaml из секретов): storeFile, storePassword, keyAlias,
// keyPassword. Без файла релиз подписывается debug-ключом, как раньше, —
// локальный `flutter build apk --release` / `task apk` работают без ключа.
val keystoreProperties =
    Properties().apply {
        val file = rootProject.file("key.properties")
        if (file.exists()) file.inputStream().use { load(it) }
    }

// VK ID SDK (вход через VK, docs/plans/03-vk-id-login.md): android/vkid.properties
// (gitignored; на CI его пишет workflow из секретов) — clientId, clientSecret
// приложения VK ID для Android. Без файла значения пустые: SDK не настроен, и
// кнопки входа через VK в приложении нет.
val vkidProperties =
    Properties().apply {
        val file = rootProject.file("vkid.properties")
        if (file.exists()) file.inputStream().use { load(it) }
    }

android {
    namespace = "net.iperon.messenger"
    // flutter_secure_storage and permission_handler_android require SDK 37.
    // Overriding flutter.compileSdkVersion (36) until Flutter bumps its default.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "net.iperon.messenger"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // native_workmanager requires minSdk 26 (overriding flutter.minSdkVersion = 24).
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Required by yandex_login_sdk: substitutes ${YANDEX_CLIENT_ID} in its manifest.
        manifestPlaceholders["YANDEX_CLIENT_ID"] = "c3ae9f778e734f70ad8b5bc96b419169"

        // Required by vkid_flutter_sdk: substitutes ${VKIDClientID}, ${VKIDClientSecret},
        // ${VKIDRedirectHost} and ${VKIDRedirectScheme} in the VK ID SDK manifest.
        val vkidClientId = vkidProperties.getProperty("clientId") ?: ""
        manifestPlaceholders["VKIDClientID"] = vkidClientId
        manifestPlaceholders["VKIDClientSecret"] = vkidProperties.getProperty("clientSecret") ?: ""
        manifestPlaceholders["VKIDRedirectHost"] = "vk.ru"
        manifestPlaceholders["VKIDRedirectScheme"] = "vk$vkidClientId"
    }

    signingConfigs {
        if (!keystoreProperties.isEmpty) {
            create("release") {
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (keystoreProperties.isEmpty) {
                    signingConfigs.getByName("debug")
                } else {
                    signingConfigs.getByName("release")
                }

            // Shrink, obfuscate and optimize the code with R8, and strip unused
            // Android resources. Keep rules for plugins that rely on reflection
            // live in proguard-rules.pro.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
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

dependencies {
    // Нужны app-модулю для CallFcmService (наследует FlutterFirebaseMessagingService
    // и работает с RemoteMessage). Плагин firebase_messaging тянет firebase-messaging
    // как `implementation`, поэтому его классы не видны нашему коду без явной
    // зависимости. Версия BoM = FirebaseSDKVersion из firebase_core 4.15.0 (34.19.0),
    // чтобы не конфликтовать с версией, которую резолвит сам firebase_core.
    implementation(platform("com.google.firebase:firebase-bom:34.19.0"))
    implementation("com.google.firebase:firebase-messaging")

    // VK ID для IperonApplication (VKID.init при старте процесса, до любой
    // Activity). Плагин vkid_flutter_sdk тянет SDK как `implementation`, поэтому
    // его классы не видны нашему коду без явной зависимости. Версия — та же, что
    // в third_party/vkid_flutter_sdk/android/build.gradle (иначе конфликт).
    implementation("com.vk.id:onetap-compose:2.6.0")

    // NotificationCompat/MessagingStyle/Person для MessagePushHandler. Версия —
    // та, что уже резолвится через Flutter-плагины (иначе конфликт).
    implementation("androidx.core:core-ktx:1.18.0")

    // Сжатие видео перед отправкой в чат (VideoCompressor): Transformer —
    // перекодирование аппаратным кодеком, effect — масштаб (Presentation).
    implementation("androidx.media3:media3-transformer:1.11.1")
    implementation("androidx.media3:media3-effect:1.11.1")
    implementation("androidx.media3:media3-common:1.11.1")

    // Unit-тесты расшифровки/разбора пушей на общих векторах
    // (test/fixtures/push_vectors.json). org.json — потому что android.jar в
    // JVM-тестах содержит лишь заглушки.
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}
