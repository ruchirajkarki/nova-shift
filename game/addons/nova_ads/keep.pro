# What the engine calls by name, from its own side. The rest of the code is made smaller.
-keep class org.godotengine.** { *; }
-keep class com.godot.game.** { *; }
-keep class novashift.** { *; }
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-dontwarn **
