
# ============================================================
# STELLURIINI - R8 OBFUSCATION TEST
# Branch: test/r8-obfuscation-only
# ============================================================

# R8 testissä kutistus on sallittu.
# Optimointi pidetään toistaiseksi pois käytöstä.
-dontoptimize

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

# ============================================================
# ANDROIDX WORKMANAGER / ROOM
# Korjaa WorkDatabase_Impl-luokan reflektiivisen luomisen.
# ============================================================

-keep class androidx.work.impl.WorkDatabase_Impl {
    public <init>();
}

-keep class androidx.work.impl.WorkDatabase { *; }

-keep class androidx.work.impl.model.** { *; }

# Säilytetään Room-tietokantojen konstruktorit.
-keep class * extends androidx.room.RoomDatabase {
    public <init>();
}

# WorkManagerin reflektiivisesti luomat InputMerger-luokat.
-keep class * extends androidx.work.InputMerger {
    public <init>();
}

# Flutter Play Store deferred components.
-dontwarn com.google.android.play.core.**

# Vanhan OkHttp-kirjaston valinnaiset gRPC-viittaukset.
-dontwarn com.squareup.okhttp.**
