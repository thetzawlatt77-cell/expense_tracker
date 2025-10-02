# Add project specific ProGuard rules here.
# You can control the set of applied configuration files using the
# proguardFiles setting in build.gradle.
#
# For more details, see
#   http://developer.android.com/guide/developing/tools/proguard.html

# If your project uses WebView with JS, uncomment the following
# and specify the fully qualified class name to the JavaScript interface
# class:
#-keepclassmembers class fqcn.of.javascript.interface.for.webview {
#   public *;
#}

# Uncomment this to preserve the line number information for
# debugging stack traces.
#-keepattributes SourceFile,LineNumberTable

# If you keep the line number information, uncomment this to
# hide the original source file name.
#-renamesourcefileattribute SourceFile

# Flutter specific rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.embedding.android.** { *; }
-keep class io.flutter.embedding.engine.** { *; }
-keep class io.flutter.embedding.engine.deferredcomponents.** { *; }

# Firebase specific rules
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# Google Mobile Ads specific rules
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.ads.**

# Google Play Core library rules (for Flutter deferred components)
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.splitcompat.SplitCompatApplication { *; }
-keep class com.google.android.play.core.splitinstall.** { *; }
-keep class com.google.android.play.core.tasks.** { *; }

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep custom classes that might be serialized
-keep class * implements java.io.Serializable { *; }

# Keep model classes
-keep class com.cs.tzl.expense_tracker.models.** { *; }
-keep class com.cs.tzl.expense_tracker.services.** { *; }

# Additional rules for Flutter and Google Play Core compatibility
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Keep all Flutter embedding classes
-keep class io.flutter.embedding.** { *; }

# Keep Google Play Core classes that might be referenced
-keep class com.google.android.play.core.splitcompat.** { *; }
-keep class com.google.android.play.core.splitinstall.** { *; }
-keep class com.google.android.play.core.tasks.** { *; }

# Suppress warnings for missing classes (these are optional dependencies)
-dontwarn com.google.android.play.core.**
-dontwarn com.google.android.gms.**

# Keep reflection-based classes
-keepclassmembers class * {
    @com.google.android.play.core.splitinstall.** *;
}

# Amazon SDK ProGuard rules
-keep class com.amazon.** { *; }
-dontwarn com.amazon.**

# Amazon DRM specific rules
-keep class com.amazon.device.drm.** { *; }
-keep class com.amazon.device.ads.** { *; }
-keep class com.amazon.device.messaging.** { *; }

# Amazon In-App Purchasing
-keep class com.amazon.device.iap.** { *; }

# Keep Amazon SDK native methods
-keepclasseswithmembernames class com.amazon.** {
    native <methods>;
}

# Keep Amazon SDK serializable classes
-keep class com.amazon.** implements java.io.Serializable { *; }