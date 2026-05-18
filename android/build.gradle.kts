import org.gradle.api.tasks.Delete
import java.io.File

// Repositories untuk semua project
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Custom build directory
val newBuildDir = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
    project.evaluationDependsOn(":app")

    // ⚡ Aktifkan buildConfig untuk semua subproject (penting untuk Firebase)
    afterEvaluate {
        if (project.plugins.hasPlugin("com.android.application") || project.plugins.hasPlugin("com.android.library")) {
            val androidExt = project.extensions.getByName("android")
            val buildFeaturesMethod = androidExt::class.members.firstOrNull { it.name == "buildFeatures" }
            buildFeaturesMethod?.call(androidExt)?.apply {
                val prop = this::class.members.firstOrNull { it.name == "buildConfig" }
                prop?.let { it.call(this, true) }
            }
        }
    }
}

// Task clean
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}