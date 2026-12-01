
# ============================================================
# STELLURIINI - R8 OBFUSCATION ONLY
# TESTED WORKING CONFIGURATION
# ============================================================

# Älä poista sovelluksen koodia.
-dontshrink

# Älä optimoi koodia.
-dontoptimize

# Säilytä tärkeät metadata-attribuutit.
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Flutterin Android-embedding.
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.** { *; }

# Flutterin generoitu plugin-rekisteröinti.
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }

# Sovelluksen Android-käynnistysluokka.
-keep class com.stelluriini.app.MainActivity { *; }

# Flutter Play Store deferred components.
-dontwarn com.google.android.play.core.**

# Vanhan OkHttp-kirjaston valinnaiset gRPC-viittaukset.
-dontwarn com.squareup.okhttp.**
