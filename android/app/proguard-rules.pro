# Flutter & plugin keep rules for R8 release shrinking

# flutter_local_notifications (scheduled notification serialization & receivers)
-keep class com.dexterous.** { *; }
-keep class com.google.gson.** { *; }
-dontwarn com.dexterous.**

# sqflite
-keep class com.tekartik.sqflite.** { *; }

# Keep AndroidX / support reflection classes used by plugins
-keep class androidx.core.app.CoreComponentFactory { *; }
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
