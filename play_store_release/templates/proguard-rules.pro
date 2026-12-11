# Optional R8/ProGuard rules if you enable isMinifyEnabled = true in android/app/build.gradle.kts
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep flutter_local_notifications / Gson models if needed
-keep class com.dexterous.** { *; }
-dontwarn javax.annotation.**
