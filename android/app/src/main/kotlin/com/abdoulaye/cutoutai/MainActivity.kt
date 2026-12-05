package com.abdoulaye.cutoutai

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.Build
import android.os.Bundle
import androidx.core.content.FileProvider
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    // Aligns the Flutter view vertically with the window.
    WindowCompat.setDecorFitsSystemWindows(getWindow(), false)

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
      // Disable the Android splash screen fade out animation to avoid
      // a flicker before the similar frame is drawn in Flutter.
      splashScreen.setOnExitAnimationListener { splashScreenView -> splashScreenView.remove() }
    }

    super.onCreate(savedInstanceState)
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cutout_ai/clipboard")
      .setMethodCallHandler { call, result ->
        if (call.method != "copyImage") {
          result.notImplemented()
          return@setMethodCallHandler
        }
        val path = call.argument<String>("path")
        if (path == null) {
          result.error("bad_args", "path manquant", null)
          return@setMethodCallHandler
        }
        try {
          // The clip points to a copy in cache/clipboard, shared through
          // our FileProvider so other apps can read it when pasting.
          val dir = File(cacheDir, "clipboard").apply { mkdirs() }
          val copy = File(dir, "cutout.png")
          File(path).copyTo(copy, overwrite = true)
          val uri = FileProvider.getUriForFile(this, "$packageName.clipboard", copy)
          val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
          clipboard.setPrimaryClip(ClipData.newUri(contentResolver, "CutOut AI", uri))
          // Android 13+ shows its own confirmation: no need for ours.
          result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU)
        } catch (e: Exception) {
          result.error("copy_failed", e.message, null)
        }
      }
  }
}
