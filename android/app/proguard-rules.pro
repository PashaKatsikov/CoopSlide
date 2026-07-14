# Firebase Messaging + core.
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# AppsFlyer SDK.
-keep class com.appsflyer.** { *; }
-dontwarn com.appsflyer.**

# WebView JS bridge / plugin generated code.
-keep class io.flutter.plugins.** { *; }

# Keep local notifications receivers (18+).
-keep class com.dexterous.** { *; }
