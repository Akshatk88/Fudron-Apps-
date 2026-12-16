# Flutter Wrapper Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Firebase Core & Messaging
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**
-keep class io.flutter.plugins.firebase.messaging.** { *; }
-dontwarn io.flutter.plugins.firebase.messaging.**
-keep class com.google.firebase.messaging.** { *; }
-dontwarn com.google.firebase.messaging.**

# Native Messaging Services in foodrestaurent
-keep class com.vendor.fudron.** { *; }

# Flutter Local Notifications
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**

# Gson & JSON
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
-keep class com.google.gson.** { *; }
-dontwarn com.google.gson.**
# flutter_local_notifications reads its notification cache with
# `new TypeToken<ArrayList<NotificationDetails>>() {}`. R8 strips the generic
# Signature attribute in release, so that throws "TypeToken must be created with
# a type argument" — every cancel() after the first failed in release only, and
# stale order alerts were never taken down. The plugin ships no consumer rules.
-keepattributes Signature
-keepattributes InnerClasses,EnclosingMethod
-keep class * extends com.google.gson.reflect.TypeToken
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }

# AndroidX Core & Notifications
-keep class androidx.core.app.NotificationCompat** { *; }
-dontwarn androidx.**

# Play Core (Deferred components / SplitCompat)
-dontwarn com.google.android.play.core.**


# Razorpay checkout (release builds shrink code with R8)
-keepclassmembers class * { @android.webkit.JavascriptInterface <methods>; }
-keepattributes JavascriptInterface
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** {*;}
-optimizations !method/inlining/*
-keepclasseswithmembers class * { public void onPayment*(...); }
-dontwarn proguard.annotation.Keep
-dontwarn proguard.annotation.KeepClassMembers
