# Flutter
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Paytm All-in-One SDK
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keep class com.paytm.pgsdk.** { *; }
-dontwarn com.paytm.pgsdk.**
-keep class easypay.** { *; }
-dontwarn easypay.**

# Agora RTC
-keep class io.agora.** { *; }
-dontwarn io.agora.**

# Gson / Reflection
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.** { *; }

# Google Play Core missing optional classes
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
