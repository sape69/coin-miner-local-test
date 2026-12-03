
# ============================================================
# STELLURIINI - R8 RELEASE RULES
# Branch: release/r8-workmanager-fix
# ============================================================

# Säilytetään tärkeät metadata-attribuutit.
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Flutterin Android-embedding.
-keep,allowobfuscation class io.flutter.embedding.** { *; }
-keep,allowobfuscation class io.flutter.plugin.** { *; }

# Flutterin generoitu plugin-rekisteröinti.
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }

# Sovelluksen Android-käynnistysluokka.
-keep class com.stelluriini.app.MainActivity { *; }

# ANDROIDX WORKMANAGER / ROOM
-keep class androidx.work.impl.WorkDatabase_Impl {
    public <init>();
}

-keep class androidx.work.impl.WorkDatabase { *; }
-keep class androidx.work.impl.model.** { *; }

-keep class * extends androidx.room.RoomDatabase {
    public <init>();
}

-keep class * extends androidx.work.InputMerger {
    public <init>();
}

# Flutter Play Store deferred components.
-dontwarn com.google.android.play.core.**

# Vanhan OkHttp-kirjaston valinnaiset gRPC-viittaukset.
-dontwarn com.squareup.okhttp.**
