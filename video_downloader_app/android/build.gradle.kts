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
                val rawTarget = javaCompileRes.targetCompatibility
                val normalizedTarget = if (rawTarget == "8") "1.8" else rawTarget
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(normalizedTarget))
            }
        } else {
            // Fallback for pure Kotlin modules to Java 17 alignment
            compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
