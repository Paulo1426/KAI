import java.net.URI
import java.security.MessageDigest
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// La firma va en android/key.properties, fuera de git.
val claves = Properties().apply {
    val archivo = rootProject.file("key.properties")
    if (archivo.exists()) archivo.inputStream().use { load(it) }
}

android {
    namespace = "com.paulo.kai"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.paulo.kai"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!claves.isEmpty) {
            create("release") {
                storeFile = file(claves.getProperty("storeFile"))
                storePassword = claves.getProperty("storePassword")
                keyAlias = claves.getProperty("keyAlias")
                keyPassword = claves.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // R8 recorta y ofusca el código Java/Kotlin y quita recursos sin usar.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            // Sin la firma propia se usa la de depuración, que no sirve para publicar.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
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

dependencies {
    // Reconocimiento sin conexion para "oye KAI".
    implementation("net.java.dev.jna:jna:5.18.1@aar")
    implementation("com.alphacephei:vosk-android:0.3.75") {
        exclude(group = "net.java.dev.jna", module = "jna")
    }
}

// El modelo de voz (39 MB, Apache 2.0) no va en git: se baja al compilar y se verifica.
val modeloVoz = "vosk-model-small-es-0.42"
val modeloSha = "09b239888f633ef2f0b4e09736e3d9936acfd810bc65d53fad45261762c6511f"
val carpetaModelo = layout.buildDirectory.dir("modelo-voz").get().asFile

val descargarModelo by tasks.registering {
    inputs.property("sha", modeloSha)
    outputs.dir(carpetaModelo)
    doLast {
        val destino = carpetaModelo
        destino.deleteRecursively()
        destino.mkdirs()
        val zip = temporaryDir.resolve("modelo.zip")
        URI("https://alphacephei.com/vosk/models/$modeloVoz.zip").toURL().openStream().use { entrada ->
            zip.outputStream().use { entrada.copyTo(it) }
        }
        val sha = MessageDigest.getInstance("SHA-256").digest(zip.readBytes())
            .joinToString("") { "%02x".format(it) }
        check(sha == modeloSha) { "El modelo de voz descargado no es el esperado: $sha" }
        project.copy {
            from(project.zipTree(zip))
            into(destino)
        }
        // Vosk usa este archivo para saber si ya lo copio al telefono.
        destino.resolve("$modeloVoz/uuid").writeText(modeloSha)
    }
}

android.sourceSets.getByName("main").assets.srcDir(carpetaModelo)
tasks.named("preBuild") { dependsOn(descargarModelo) }
