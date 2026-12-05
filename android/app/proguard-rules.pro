# ONNX Runtime — native code looks up these classes by name via JNI at runtime
-keep class ai.onnxruntime.** { *; }
-keepclassmembers class ai.onnxruntime.** { *; }

# Room instantiates generated databases (e.g. WorkManager's WorkDatabase_Impl)
# by reflection through their no-arg constructor.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
# WorkManager creates workers by reflection.
-keep class * extends androidx.work.ListenableWorker {
    <init>(android.content.Context, androidx.work.WorkerParameters);
}
