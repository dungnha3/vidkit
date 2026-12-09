# Flutter Engine & GeneratedRegistrant
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.view.** { *; }
-keep class androidx.annotation.Keep
-keep @androidx.annotation.Keep class * { *; }

# Keep Crashlytics line numbers and source file info
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# VidKit MainActivity & JNI/reflection interop
-keep class com.nltdstudio.vidkit.** { *; }

# Google Play Billing 8/9 & RevenueCat Purchases
-keep class com.android.billingclient.** { *; }
-keep class com.revenuecat.purchases.** { *; }
-dontwarn com.amazon.device.iap.**

# Google Mobile Ads & UMP Consent SDK
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.android.ump.** { *; }

# MediaKit / libmpv & FFmpegKit
-keep class com.alexmercerind.media_kit_video.** { *; }
-keep class com.arthenica.ffmpegkit.** { *; }
-keep class com.antonkarpenko.ffmpegkit.** { *; }

# Foreground Service, AudioService & Local Notifications
-keep class com.pravera.flutter_foreground_task.** { *; }
-keep class com.ryanheise.audioservice.** { *; }
-keep class com.dexterous.** { *; }
-keepclassmembers class * {
    @androidx.annotation.Keep <fields>;
    @androidx.annotation.Keep <methods>;
}

# GSON / Serialization used by plugins (notifications/purchases/ads)
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.** { *; }
