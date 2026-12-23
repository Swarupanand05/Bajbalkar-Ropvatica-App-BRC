# Bajbalkar Ropvatika Consultant — ProGuard & R8 Rules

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

# Keep serialized DTOs / annotations
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
