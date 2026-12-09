import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    id("dev.flutter.flutter-gradle-plugin")
}

val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    localPropertiesFile.reader(Charsets.UTF_8).use { reader ->
        localProperties.load(reader)
    }
}

val flutterVersionCode = localProperties.getProperty("flutter.versionCode") ?: "1"
val flutterVersionName = localProperties.getProperty("flutter.versionName") ?: "1.0"

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val releaseRequested = gradle.startParameter.taskNames.any { taskName ->
    val leaf = taskName.substringAfterLast(':')
    !leaf.endsWith("Classpath", ignoreCase = true) &&
        Regex(
            "(assemble|bundle|package|minify|shrink|sign|publish|compile|lint|verify|validate|install|test).*Release|^release$",
            RegexOption.IGNORE_CASE,
        ).containsMatchIn(leaf)
}
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.reader(Charsets.UTF_8).use { reader ->
        keystoreProperties.load(reader)
    }
}
val requiredSigningProperties = listOf(
    "storePassword",
    "keyPassword",
    "keyAlias",
    "storeFile",
)
val missingSigningProperties = requiredSigningProperties.filter { key ->
    keystoreProperties.getProperty(key).isNullOrBlank()
}
val releaseStoreFilePath = keystoreProperties.getProperty("storeFile")
    ?.trim()
    ?.takeIf { it.isNotEmpty() }
val releaseKeystoreFile = releaseStoreFilePath?.let { file(it) }

if (releaseRequested) {
    if (!keystorePropertiesFile.isFile) {
        throw GradleException("Release signing requires android/key.properties.")
    }
    if (missingSigningProperties.isNotEmpty()) {
        throw GradleException(
            "Release signing configuration is missing required values: " +
                missingSigningProperties.joinToString(", ") + ".",
        )
    }
    if (releaseKeystoreFile?.isFile != true) {
        throw GradleException(
            "Release signing keystore does not exist at the configured storeFile path.",
        )
    }
}

android {
    namespace = "com.nltdstudio.vidkit"
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlin {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }

    sourceSets {
        getByName("main").java {
            srcDirs("src/main/kotlin")
        }
    }

    defaultConfig {
        applicationId = "com.nltdstudio.vidkit"
        minSdk = 24
        targetSdk = 36
        versionCode = flutterVersionCode.toInt()
        versionName = flutterVersionName
        manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713"
    }

    signingConfigs {
        if (missingSigningProperties.isEmpty() && releaseKeystoreFile != null) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = releaseKeystoreFile
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        getByName("release") {
            val productionAdMobId = System.getenv("ADMOB_APP_ID_ANDROID")
            if (releaseRequested && productionAdMobId.isNullOrBlank()) {
                throw GradleException("Release builds require ADMOB_APP_ID_ANDROID.")
            }
            manifestPlaceholders["admobAppId"] = productionAdMobId ?: ""
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            signingConfig = if (releaseRequested) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.findByName("release")
            }
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
    implementation("org.jetbrains.kotlin:kotlin-stdlib-jdk8")
}
