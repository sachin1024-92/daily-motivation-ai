# flutter_local_notifications stores scheduled notifications with Gson, which
# needs generic signatures and the plugin's model classes left intact. Without
# these rules, release builds can fail to schedule reminders or to restore them
# after a reboot. Gson rules from github.com/google/gson
# (examples/android-proguard-example/proguard.cfg). Recent Gson versions ship
# similar consumer rules; these stay as a safety net. The Flutter Gradle Plugin
# adds this file to release builds by itself.
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
-keep class com.dexterous.flutterlocalnotifications.** { *; }
