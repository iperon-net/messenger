allprojects {
    repositories {
        google()
        mavenCentral()
        // VK ID SDK (third_party/vkid_flutter_sdk): артефакты com.vk.id завендорены в
        // third_party/vkid_flutter_sdk/android/vkid-maven/ — VK вычищает версии из
        // своего Nexus (стабильные 2.6.0 удалены 2026-12-28, captcha 0.0.10 и
        // ru.ok.tracer 1.0.0-beta.1 тоже), а холодные CI-раннеры без Gradle-кэша
        // из-за этого не собираются. Репо идёт ПЕРВЫМ и закрывает только эти группы;
        // Nexus ниже — на случай будущих версий com.vk.*.
        maven {
            url = uri("$rootDir/../third_party/vkid_flutter_sdk/android/vkid-maven")
            content {
                includeGroup("com.vk.id")
                includeGroup("com.vk.id.captcha")
                includeGroup("ru.ok.tracer")
            }
        }
        // Nexus VK — для будущих версий com.vk.* (если VK перепубликует стабильные);
        // на сегодня по этим группам он пуст. tracer (ru.ok.tracer, зависимость
        // tracking-tracer) теперь тоже из вендоренного репо.
        maven {
            url = uri("https://nexus-external.vkteam.ru/repository/maven/")
            content { includeGroupByRegex("(com\\.vk|ru\\.ok\\.tracer)(\\..*)?") }
        }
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
