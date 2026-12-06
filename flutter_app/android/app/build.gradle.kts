import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 签名：环境变量方式与原工程保持一致；四者齐全才启用 release 签名。
val releaseKeystorePath = providers.environmentVariable("ANDROID_KEYSTORE_PATH").orNull
val releaseKeystorePassword = providers.environmentVariable("ANDROID_KEYSTORE_PASSWORD").orNull
val releaseKeyAlias = providers.environmentVariable("ANDROID_KEY_ALIAS").orNull
val releaseKeyPassword = providers.environmentVariable("ANDROID_KEY_PASSWORD").orNull
val releaseSigningConfigured = listOf(
    releaseKeystorePath,
    releaseKeystorePassword,
    releaseKeyAlias,
    releaseKeyPassword
).all { !it.isNullOrBlank() }

// 敏感配置：从仓库根目录 secrets.properties 读取，注入 BuildConfig，缺失时仍能编译。
val secretsFile = rootProject.file("../../secrets.properties")
val secretsProps = Properties()
if (secretsFile.exists()) {
    secretsProps.load(secretsFile.inputStream())
}
val apiGateway = secretsProps.getProperty("API_GATEWAY", "")
val signSalt = secretsProps.getProperty("SIGN_SALT", "")
val appSignSalt = secretsProps.getProperty("APP_SIGN_SALT", "")
val miniSignSalt = secretsProps.getProperty("MINI_SIGN_SALT", "")
val apiCid = secretsProps.getProperty("API_CID", "")

android {
    namespace = "com.dayu.zhishui"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    // 只忽略 CORE 里已知的 NewApi（见 app/lint.xml），其余 lint 错误仍会阻断构建。
    lint {
        lintConfig = file("lint.xml")
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.dayu.zhishui"
        minSdk = 33
        targetSdk = 35
        versionCode = 6
        versionName = "1.3.1"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"

        // 敏感配置注入 BuildConfig（与原工程字段一致）。
        buildConfigField("String", "API_GATEWAY", "\"${apiGateway}\"")
        buildConfigField("String", "SIGN_SALT", "\"${signSalt}\"")
        buildConfigField("String", "APP_SIGN_SALT", "\"${appSignSalt}\"")
        buildConfigField("String", "MINI_SIGN_SALT", "\"${miniSignSalt}\"")
        buildConfigField("String", "API_CID", "\"${apiCid}\"")
        // F9：发布仓库集中注入，避免更新地址散落在 Kotlin/Dart/CI 多处。
        buildConfigField("String", "UPDATE_GITHUB_REPO", "\"xingyiliu615/dayu-tames-the-floods\"")
        buildConfigField("String", "UPDATE_GITEE_REPO", "\"liu-xingyi-starrr/dayu-tames-the-floods\"")

        // 与原工程一致：仅 arm64-v8a。
        ndk {
            abiFilters += listOf("arm64-v8a")
        }
    }

    buildFeatures {
        buildConfig = true
    }

    signingConfigs {
        if (releaseSigningConfigured) {
            create("release") {
                storeFile = file(requireNotNull(releaseKeystorePath))
                storePassword = requireNotNull(releaseKeystorePassword)
                keyAlias = requireNotNull(releaseKeyAlias)
                keyPassword = requireNotNull(releaseKeyPassword)
            }
        }
    }

    buildTypes {
        release {
            if (releaseSigningConfigured) {
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            // 发布包仅保留 arm64-v8a：AGP 9 的 ndk.abiFilters 不会过滤依赖 AAR 自带的
            // jniLibs（Quickie/ML Kit 等会带入 v7a/x86_64），这里在 release 打包时显式排除。
            // 仅发布验证用：`ORG_GRADLE_PROJECT_wwVerifyAllAbis=true` 时保留全部 ABI，
            // 供 x86_64 模拟器安装 release 变体；正常构建不要设置该变量。
            if (providers.gradleProperty("wwVerifyAllAbis").orNull != "true") {
                packaging {
                    jniLibs {
                        excludes += listOf(
                            "lib/armeabi/**",
                            "lib/armeabi-v7a/**",
                            "lib/x86/**",
                            "lib/x86_64/**",
                            "lib/mips/**",
                            "lib/mips64/**"
                        )
                    }
                }
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// APK 产物名随品牌：dayu-zhishui-debug.apk / dayu-zhishui-release.apk。
base {
    archivesName.set("dayu-zhishui")
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")

    // CORE 所需的非 UI 依赖。
    implementation("androidx.core:core-ktx:1.17.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")

    // bridge 所需的 Android 能力依赖（会话 2 新增，原工程 UI 层使用，迁移到 bridge 的 Kotlin 侧）：
    // - 支付宝充值（B-017）：Dart 只拿结果，SDK 调用留在 Kotlin。
    // - 扫码添加设备（B-014）：Quickie 摄像头扫码，结果归一化后返回 Dart。
    implementation("com.alipay.sdk:alipaysdk-android:15.8.16")
    implementation("com.github.T8RIN.QuickieExtended:quickie-bundled:1.18.1")

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20250517")

    // F5 验证用：在 API 36 模拟器/真机上直接断言真实通知是否获得 Live Updates 置顶。
    androidTestImplementation("androidx.test:runner:1.6.2")
    androidTestImplementation("androidx.test.ext:junit:1.2.1")
}
