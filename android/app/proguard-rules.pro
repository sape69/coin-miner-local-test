
# ============================================================
# STELLURIINI - R8 FULL OPTIMIZATION TEST
# Branch: test/r8-obfuscation-only
# ============================================================

# Säilytetään tärkeät metadata-attribuutit.
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Flutter Android embedding.
-keep,allowobfuscation class io.flutter.embedding.** { *; }
-keep,allowobfuscation class io.flutter.plugin.** { *; }

# Flutterin generoitu plugin-rekisteröinti.
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }

# Sovelluksen Android-käynnistysluokka.
-keep class com.stelluriini.app.MainActivity { *; }

# Flutter Play Store deferred components.
-dontwarn com.google.android.play.core.**

# Vanhan OkHttp-kirjaston valinnaiset gRPC-viittaukset.
-dontwarn com.squareup.okhttp.**
