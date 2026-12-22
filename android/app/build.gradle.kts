plugins {
    id("com.android.application")
    // پلاگین فلاتر باید پس از پلاگین‌های اندروید و کاتلین اعمال شود
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.parkpin"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.parkpin"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // برای بیلد تست از کلید debug استفاده می‌کند؛ قبل از انتشار نهایی کلید release بسازید
            signingConfig = signingConfigs.getByName("debug")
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