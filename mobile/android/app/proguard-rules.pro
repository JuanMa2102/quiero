# Preserve ComponentRegistrar no-arg constructors discovered reflectively by ML Kit
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
}

# mobile_scanner uses single-level wildcards (`com.google.mlkit.*`), which
# allows R8 full mode to strip ML Kit barcode/common subpackage internals.
-keep class com.google.mlkit.** { *; }
-keep class com.google.photos.** { *; }
