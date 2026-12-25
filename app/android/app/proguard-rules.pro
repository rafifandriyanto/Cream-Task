# Keep CreamTask widget providers and Android entrypoints intact under R8.
-keep class app.creamtask.app.** { *; }

# Keep Gson/plugin reflection classes used by flutter_local_notifications.
-keep class com.dexterous.** { *; }
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Avoid failing R8 on optional JDK / Play-core references in transitive deps.
-dontwarn java.lang.invoke.StringConcatFactory
-dontwarn javax.annotation.**
-dontwarn com.google.errorprone.annotations.**
-dontwarn org.codehaus.mojo.animal_sniffer.**
