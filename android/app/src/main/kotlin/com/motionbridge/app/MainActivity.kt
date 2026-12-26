package com.motionbridge.app

import android.bluetooth.BluetoothManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.net.wifi.WifiManager
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.Base64
import android.view.KeyEvent
import android.view.Surface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private var multicastLock: WifiManager.MulticastLock? = null
    private var dictationManager: DictationManager? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        dictationManager = DictationManager(context)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.motionbridge.app/dictation")
            .setMethodCallHandler(dictationManager)
            
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.motionbridge.app/dictation_events")
            .setStreamHandler(dictationManager)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.motionbridge.app/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getRotation" -> {
                        result.success(getDisplayRotationDegrees())
                    }
                    "getDeviceTelemetry" -> {
                        result.success(collectDeviceTelemetry())
                    }
                    "isMediaAccessGranted" -> {
                        result.success(isNotificationListenerEnabled())
                    }
                    "controlPhoneMedia" -> {
                        val action = call.argument<String>("action") ?: ""
                        result.success(controlPhoneMedia(action))
                    }
                    "setPhoneVolume" -> {
                        val volume = call.argument<Int>("volume")
                        val mute = call.argument<Boolean>("mute")
                        result.success(setPhoneVolume(volume, mute))
                    }
                    "openNotificationListenerSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getDisplayRotationDegrees(): Int {
        val rotation = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display?.rotation ?: Surface.ROTATION_0
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.rotation
        }
        return when (rotation) {
            Surface.ROTATION_90 -> 90
            Surface.ROTATION_180 -> 180
            Surface.ROTATION_270 -> 270
            else -> 0
        }
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            ?: return false
        return flat.split(":").any {
            ComponentName.unflattenFromString(it)?.packageName == packageName
        }
    }

    private fun getActiveMediaController(): MediaController? {
        if (!isNotificationListenerEnabled()) return null
        return try {
            val msm = applicationContext.getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager
            val component = ComponentName(this, MediaNotificationListenerService::class.java)
            val controllers = msm?.getActiveSessions(component) ?: emptyList()
            controllers.firstOrNull {
                it.playbackState?.state == PlaybackState.STATE_PLAYING
            } ?: controllers.firstOrNull()
        } catch (_: Exception) {
            null
        }
    }

    private fun controlPhoneMedia(action: String): Boolean {
        val normalized = action.uppercase()
        val controller = getActiveMediaController()
        if (controller != null) {
            val controls = controller.transportControls
            when (normalized) {
                "PLAY" -> controls.play()
                "PAUSE" -> controls.pause()
                "NEXT" -> controls.skipToNext()
                "PREV" -> controls.skipToPrevious()
                else -> return false
            }
            return true
        }

        // Fallback via AudioManager media key events when Notification Access is not granted
        val keyCode = when (normalized) {
            "PLAY" -> KeyEvent.KEYCODE_MEDIA_PLAY
            "PAUSE" -> KeyEvent.KEYCODE_MEDIA_PAUSE
            "NEXT" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "PREV" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            else -> return false
        }
        return try {
            val audio = applicationContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                ?: return false
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, keyCode))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun setPhoneVolume(volumePercent: Int?, mute: Boolean?): Boolean {
        return try {
            val audio = applicationContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                ?: return false
            if (mute != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                audio.adjustStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    if (mute) AudioManager.ADJUST_MUTE else AudioManager.ADJUST_UNMUTE,
                    0
                )
            }
            if (volumePercent != null) {
                val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                val target = ((volumePercent.coerceIn(0, 100) / 100.0) * max).roundToInt().coerceIn(0, max)
                audio.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun encodeThumbnailBase64(bitmap: Bitmap?): String? {
        if (bitmap == null) return null
        return try {
            val maxDim = 128
            val w = bitmap.width
            val h = bitmap.height
            val scale = if (w > maxDim || h > maxDim) {
                maxDim.toFloat() / maxOf(w, h).toFloat()
            } else {
                1f
            }
            val scaled = if (scale < 1f) {
                Bitmap.createScaledBitmap(
                    bitmap,
                    maxOf(1, (w * scale).toInt()),
                    maxOf(1, (h * scale).toInt()),
                    true
                )
            } else {
                bitmap
            }
            val stream = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.JPEG, 70, stream)
            Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP)
        } catch (_: Exception) {
            null
        }
    }

    private fun collectDeviceTelemetry(): Map<String, Any?> {
        val map = mutableMapOf<String, Any?>(
            "brand" to Build.BRAND,
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "os_version" to "Android ${Build.VERSION.RELEASE}",
        )

        try {
            val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            map["wifi_enabled"] = wifi?.isWifiEnabled
        } catch (_: Exception) {
            map["wifi_enabled"] = null
        }

        try {
            val bt = applicationContext.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
            map["bluetooth_enabled"] = bt?.adapter?.isEnabled
        } catch (_: Exception) {
            map["bluetooth_enabled"] = null
        }

        try {
            val autoRotate = Settings.System.getInt(
                contentResolver,
                Settings.System.ACCELEROMETER_ROTATION,
                0
            ) == 1
            map["auto_rotate_enabled"] = autoRotate
        } catch (_: Exception) {
            map["auto_rotate_enabled"] = null
        }

        try {
            val bm = applicationContext.getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
            val cap = bm?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
            if (cap != null && cap in 0..100) {
                map["battery_level"] = cap
            }
            if (bm != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                map["is_charging"] = bm.isCharging
            }
        } catch (_: Exception) {}

        try {
            val audio = applicationContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audio != null) {
                val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
                val cur = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
                val pct = ((cur.toDouble() / max.toDouble()) * 100.0).roundToInt().coerceIn(0, 100)
                val isMuted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    audio.isStreamMute(AudioManager.STREAM_MUSIC)
                } else {
                    cur == 0
                }
                map["phone_volume"] = pct
                map["phone_muted"] = isMuted
            }
        } catch (_: Exception) {}

        val mediaAccess = isNotificationListenerEnabled()
        map["media_access_granted"] = mediaAccess

        val active = getActiveMediaController()
        if (active != null) {
            try {
                val meta = active.metadata
                val title = meta?.getString(MediaMetadata.METADATA_KEY_TITLE)
                val artist = meta?.getString(MediaMetadata.METADATA_KEY_ARTIST)
                    ?: meta?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
                val album = meta?.getString(MediaMetadata.METADATA_KEY_ALBUM)
                val art = meta?.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART)
                    ?: meta?.getBitmap(MediaMetadata.METADATA_KEY_ART)
                val isPlaying = active.playbackState?.state == PlaybackState.STATE_PLAYING

                map["media_title"] = title
                map["media_artist"] = artist
                map["media_album"] = album
                map["media_is_playing"] = isPlaying
                map["media_artwork_base64"] = encodeThumbnailBase64(art)
            } catch (_: Exception) {}
        }

        return map
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        try {
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            multicastLock = wifiManager.createMulticastLock("MotionBridgeMulticastLock")
            multicastLock?.setReferenceCounted(true)
            multicastLock?.acquire()
        } catch (e: Exception) {
            // Ignore errors if permission is missing or service unavailable
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            multicastLock?.release()
        } catch (e: Exception) {}
    }
}
