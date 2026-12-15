allprojects {
    repositories {
        google()
        mavenCentral()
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

// บังคับ JVM target ให้ตรงกันเฉพาะ subproject ที่เป็น library/plugin (เช่น image_picker_android,
// flutter_timezone) เท่านั้น ไม่แตะโมดูล :app เพราะ Flutter ตั้ง compileOptions ของ :app
// ไว้แล้วและ finalize ไปแล้ว การตั้งซ้ำจะ error "has been finalized"
subprojects {
    // ข้ามโมดูล app เพราะ Flutter จัดการ compileOptions/Kotlin ของโมดูลนี้เองอยู่แล้ว
    if (project.name == "app") return@subprojects

    pluginManager.withPlugin("org.jetbrains.kotlin.android") {
        tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
            compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
            }
        }
    }

    pluginManager.withPlugin("com.android.library") {
        extensions.configure<com.android.build.gradle.BaseExtension>("android") {
            compileOptions {
                sourceCompatibility = JavaVersion.VERSION_17
                targetCompatibility = JavaVersion.VERSION_17
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}