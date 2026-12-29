import com.android.build.api.variant.LibraryAndroidComponentsExtension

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

// 统一将请求 compileSdk = 37 的插件子模块（如 permission_handler_android）映射到 android-37.0，避免 AGP 9.1 找不到 android-37。
subprojects {
    plugins.withId("com.android.library") {
        extensions.findByType(LibraryAndroidComponentsExtension::class.java)?.finalizeDsl { androidExt ->
            if (androidExt.compileSdk == 37) {
                androidExt.compileSdk {
                    version = release(37) {
                        minorApiLevel = 0
                    }
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
