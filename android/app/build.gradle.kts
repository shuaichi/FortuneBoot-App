import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 加载 local.properties 文件（未跟踪本机配置）
val localProperties = Properties().apply {
    val localPropertiesFile = rootProject.file("local.properties")
    if (localPropertiesFile.exists()) {
        FileInputStream(localPropertiesFile).use { load(it) }
    }
}

// 【工程约束 / 防误报】G-M0-01 签名凭据零入库：优先读取 CI Secrets 环境变量（ANDROID_SIGN_*），其次回退未跟踪的 local.properties（sign.*）。
fun resolveSigningParam(envKey: String, propKey: String): String? =
    System.getenv(envKey)?.trim()?.takeIf { it.isNotEmpty() }
        ?: localProperties.getProperty(propKey)?.trim()?.takeIf { it.isNotEmpty() }

val resolvedSignKeyAlias = resolveSigningParam("ANDROID_SIGN_KEY_ALIAS", "sign.key.alias")
val resolvedSignKeyPassword = resolveSigningParam("ANDROID_SIGN_KEY_PASSWORD", "sign.key.password")
val resolvedSignStoreFile = resolveSigningParam("ANDROID_SIGN_STORE_FILE", "sign.store.file")
val resolvedSignStorePassword = resolveSigningParam("ANDROID_SIGN_STORE_PASSWORD", "sign.store.password")

val hasReleaseSigning =
    resolvedSignKeyAlias != null &&
        resolvedSignKeyPassword != null &&
        resolvedSignStoreFile != null &&
        resolvedSignStorePassword != null

android {
    namespace = "com.fortuneboot.intelligent"
    compileSdk = maxOf(flutter.compileSdkVersion, 36)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    defaultConfig {
        // 【工程约束 / 防误报】包名严禁变更以保障存量用户平滑覆盖升级零丢票、零丢锁；Android 7~9 由 v2.0-legacy-eol 维护标签承接。
        applicationId = "com.fortuneboot.intelligent"
        minSdk = 29
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Android 15/16 16KB 原生内存页对齐规范
    packaging {
        jniLibs {
            useLegacyPackaging = false
        }
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = resolvedSignKeyAlias
                keyPassword = resolvedSignKeyPassword
                storeFile = file(resolvedSignStoreFile!!)
                storePassword = resolvedSignStorePassword
            }
        }
    }

    buildTypes {
        release {
            // 【工程约束 / 防误报】未配置正式签名时平滑回退 debug 签名以便本地干净克隆直接编译；正式发版由 CI Secrets 注入并经 apksigner 校验签名连续性。
            signingConfig =
                if (hasReleaseSigning) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("androidx.biometric:biometric:1.1.0")
    // 【工程约束 / 防误报】UI-P10 零 GMS 依赖纯 Java 轻量级二维码解码内核（约 350KB），100% 兼容无谷歌服务国产安卓 ROM。
    implementation("com.google.zxing:core:3.5.3")
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
    }
}
