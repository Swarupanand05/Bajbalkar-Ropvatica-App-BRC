# ─────────────────────────────────────────────────────────────────
# Bajbalkar Ropvatika (BRC App) — ProGuard & R8 Obfuscation Rules
# ─────────────────────────────────────────────────────────────────

# Flutter Framework & Plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# AndroidX Crypto & FlutterSecureStorage
-keep class androidx.security.crypto.** { *; }
-dontwarn androidx.security.crypto.**

# Google Play Services & Firebase
-keep class com.google.android.gms.** { *; }
-keep class com.google.firebase.** { *; }
-dontwarn com.google.android.gms.**
-dontwarn com.google.firebase.**

# Prevent shrinking of serialized data models
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
