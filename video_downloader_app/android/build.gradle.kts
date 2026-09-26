buildscript {
    repositories {
        google()
        mavenCentral()
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://jitpack.io") }
        maven { url = uri("https://mvn.arthenica.com/releases"); content { includeGroup("com.arthenica") } }
        maven { url = uri("https://maven.ffmpegkit.org"); content { includeGroup("com.arthenica") } }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

// Smart JVM Synchronization
// This logic detects the Java version of each subproject and forces Kotlin to match it,
// resolving the "Inconsistent JVM Target" error without triggering "finalized" property locks.
subprojects {
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        val javaCompileRes = tasks.withType<JavaCompile>().firstOrNull()
        if (javaCompileRes != null) {
            compilerOptions {
                val targetVersion = javaCompileRes.targetCompatibility
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(targetVersion))
            }
        } else {
            // Fallback for pure Kotlin modules to a stable default
            compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
