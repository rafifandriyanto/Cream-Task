package app.creamtask.app

import android.content.ContentValues
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.view.Display
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val storageChannelName = "creamtask/storage"
    private val shareChannelName = "creamtask/share"
    private val widgetChannelName = "creamtask/widget"
    private var pendingSharedText: String? = null
    private var pendingWidgetAction: String? = null
    private var widgetChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        enableHighRefreshRate()
        captureSharedText(intent)
        captureWidgetAction(intent, coldStart = true)
    }

    override fun onResume() {
        super.onResume()
        enableHighRefreshRate()
    }

    private fun enableHighRefreshRate() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val activeDisplay: Display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display ?: return
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay
        }
        val current = activeDisplay.mode
        val best = activeDisplay.supportedModes
            .filter {
                it.physicalWidth == current.physicalWidth &&
                    it.physicalHeight == current.physicalHeight
            }
            .maxByOrNull { it.refreshRate } ?: return
        val attrs = window.attributes
        if (attrs.preferredDisplayModeId != best.modeId) {
            attrs.preferredDisplayModeId = best.modeId
            window.attributes = attrs
        }
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureSharedText(intent)
        captureWidgetAction(intent, coldStart = false)
    }

    private fun captureSharedText(intent: android.content.Intent?) {
        val text = intent?.getStringExtra(android.content.Intent.EXTRA_TEXT)
        if (!text.isNullOrBlank()) {
            pendingSharedText = text
        }
    }

    private fun captureWidgetAction(intent: android.content.Intent?, coldStart: Boolean) {
        val source = intent ?: return
        if (source.action != ACTION_WIDGET_ADD) return
        // Clear the action so an activity recreation does not replay it.
        source.action = null
        if (coldStart) {
            // Dart asks for this once the engine and router are ready.
            pendingWidgetAction = "add_task"
            return
        }
        val channel = widgetChannel
        if (channel != null) {
            // App is alive (onNewIntent): notify Dart directly, because no
            // lifecycle resume event fires in this case.
            channel.invokeMethod("addTask", null)
        } else {
            pendingWidgetAction = "add_task"
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, storageChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveNotificationSound" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("NO_PATH", "Missing path", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val uri = saveToMediaStore(path)
                            if (uri != null) {
                                result.success(uri.toString())
                            } else {
                                result.error("SAVE_FAILED", "Could not save sound", null)
                            }
                        } catch (e: Exception) {
                            result.error("SAVE_FAILED", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSharedText" -> {
                        val text = pendingSharedText
                        pendingSharedText = null
                        result.success(text)
                    }
                    else -> result.notImplemented()
                }
            }
        widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            widgetChannelName,
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        TaskWidgetProvider.updateAll(applicationContext)
                        FocusWidgetProvider.updateAll(applicationContext)
                        CountdownWidgetProvider.updateAll(applicationContext)
                        result.success(null)
                    }
                    "getPendingAction" -> {
                        val action = pendingWidgetAction
                        pendingWidgetAction = null
                        result.success(action)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun saveToMediaStore(path: String): Uri? {
        val source = File(path)
        if (!source.exists()) return null

        val values = ContentValues().apply {
            put(MediaStore.Audio.Media.DISPLAY_NAME, "creamtask_custom_notification_sound")
            put(MediaStore.Audio.Media.MIME_TYPE, mimeTypeFor(path))
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Audio.Media.RELATIVE_PATH, Environment.DIRECTORY_NOTIFICATIONS)
                put(MediaStore.Audio.Media.IS_PENDING, 1)
            }
        }

        val resolver = contentResolver
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }
        val uri = resolver.insert(collection, values) ?: return null

        resolver.openOutputStream(uri)?.use { output ->
            source.inputStream().use { input -> input.copyTo(output) }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            values.clear()
            values.put(MediaStore.Audio.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        }

        return uri
    }

    private fun mimeTypeFor(path: String): String {
        val lower = path.lowercase()
        return when {
            lower.endsWith(".mp3") -> "audio/mpeg"
            lower.endsWith(".wav") -> "audio/wav"
            lower.endsWith(".ogg") -> "audio/ogg"
            lower.endsWith(".m4a") -> "audio/mp4"
            lower.endsWith(".aac") -> "audio/aac"
            lower.endsWith(".flac") -> "audio/flac"
            else -> "audio/mpeg"
        }
    }

    companion object {
        const val ACTION_WIDGET_ADD = "app.creamtask.app.action.WIDGET_ADD"
    }
}
