# ProGuard/R8 Rules for RSVP Reader Android Release Build
# 
# These rules configure code shrinking, obfuscation, and optimization
# for the release build to reduce APK size and improve performance.

# ============================================================
# Flutter Engine and Plugin Rules
# ============================================================

# Keep Flutter engine classes
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep plugin registrant
-keep class io.flutter.plugin.** { *; }

# ============================================================
# Dart/Flutter Specific Rules
# ============================================================

# Keep Dart VM and runtime classes
-keep class com.google.dart.** { *; }

# ============================================================
# EPUB Processing (epub_pro package)
# ============================================================

# Keep epub_pro classes for reflection-based parsing
-keep class com.flutter_html.** { *; }
-keep class archive.** { *; }
-keep class xml.** { *; }

# ============================================================
# File Picker Plugin
# ============================================================

# Keep file_picker plugin classes
-keep class com.mrflaj.plugin.filepicker.** { *; }

# ============================================================
# SQLite/Drift Database
# ============================================================

# Keep Drift database classes
-keep class io.flutter.plugins.** { *; }
-keepclassmembers class * extends android.database.sqlite.SQLiteOpenHelper {
    public <init>(...);
}

# ============================================================
# General Android Rules
# ============================================================

# Keep Activity and Service subclasses
-keep public class * extends android.app.Activity
-keep public class * extends android.app.Application
-keep public class * extends android.app.Service
-keep public class * extends android.content.BroadcastReceiver
-keep public class * extends android.content.ContentProvider

# Keep View subclasses (for XML inflation)
-keep public class * extends android.view.View {
    public <init>(android.content.Context);
    public <init>(android.content.Context, android.util.AttributeSet);
    public <init>(android.content.Context, android.util.AttributeSet, int);
    public void set*(...);
}

# ============================================================
# Optimization Rules
# ============================================================

# Remove unused code
-dontwarn **

# Optimize bytecode
-optimize passes=4

# Remove line numbers and source file information (reduces size)
-renamesourcefileattribute SourceFile
-keepattributes SourceFile,LineNumberTable

# ============================================================
# Debugging (comment out for production)
# ============================================================

# To debug obfuscated builds, uncomment these lines and keep the mapping file:
# -keepattributes SourceFile,LineNumberTable
# -printmapping mapping.txt

# ============================================================
# Notes
# ============================================================
# 
# 1. Always test thoroughly after enabling minification
# 2. Keep mapping.txt files for crash report deobfuscation
# 3. Test on multiple devices to ensure no reflection issues
# 4. Monitor app size and performance improvements
#
