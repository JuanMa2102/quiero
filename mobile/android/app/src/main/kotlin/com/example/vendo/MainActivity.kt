package com.example.vendo

import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.ToneGenerator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.PI
import kotlin.math.roundToInt
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    companion object {
        private const val SCAN_FEEDBACK_CHANNEL = "com.eben.vendo/scan_feedback"
        private const val SAMPLE_RATE_HZ = 44100
        private const val POS_BEEP_FREQ_HZ = 2700.0
        private const val POS_BEEP_DURATION_MS = 90
        private const val ERROR_BEEP_FREQ_HZ = 420.0
        private const val ERROR_BEEP_DURATION_MS = 180
    }

    private var scanFeedbackChannel: MethodChannel? = null
    private var invitationChannel: MethodChannel? = null
    private var toneGenerator: ToneGenerator? = null
    private var successToneTrack: AudioTrack? = null
    private var errorToneTrack: AudioTrack? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        invitationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.eben.vendo/invitation",
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "share") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val message = call.argument<String>("message")
                if (message.isNullOrBlank()) {
                    result.error("empty_message", "No hay invitación para compartir", null)
                    return@setMethodCallHandler
                }
                val intent = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, message)
                }
                try {
                    startActivity(Intent.createChooser(intent, null))
                    result.success(null)
                } catch (_: ActivityNotFoundException) {
                    result.error("share_unavailable", "No se pudo abrir el menú para compartir", null)
                }
            }
        }

        scanFeedbackChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCAN_FEEDBACK_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                val played = when (call.method) {
                    "success" -> playPosBeep(isSuccess = true)
                    "error" -> playPosBeep(isSuccess = false)
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                result.success(played)
            }
        }
    }

    private fun playPosBeep(isSuccess: Boolean): Boolean {
        val track = getOrCreateToneTrack(isSuccess)
        if (track != null) {
            try {
                if (track.playState == AudioTrack.PLAYSTATE_PLAYING) {
                    track.stop()
                }
                track.reloadStaticData()
                track.play()
                return true
            } catch (_: RuntimeException) {
                // Reintenta con ToneGenerator en el stream multimedia.
            }
        }

        val fallbackTone = if (isSuccess) ToneGenerator.TONE_PROP_BEEP2 else ToneGenerator.TONE_PROP_NACK
        val durationMs = if (isSuccess) POS_BEEP_DURATION_MS else ERROR_BEEP_DURATION_MS
        val generator = toneGenerator ?: ToneGenerator(
            AudioManager.STREAM_MUSIC,
            100,
        ).also { toneGenerator = it }

        return try {
            generator.stopTone()
            generator.startTone(fallbackTone, durationMs)
        } catch (_: RuntimeException) {
            false
        }
    }

    private fun getOrCreateToneTrack(isSuccess: Boolean): AudioTrack? {
        val existing = if (isSuccess) successToneTrack else errorToneTrack
        if (existing != null && existing.state == AudioTrack.STATE_INITIALIZED) {
            return existing
        }

        val samples = if (isSuccess) {
            synthesizeTone(
                frequencyHz = POS_BEEP_FREQ_HZ,
                durationMs = POS_BEEP_DURATION_MS,
                addThirdHarmonic = true,
            )
        } else {
            synthesizeTone(
                frequencyHz = ERROR_BEEP_FREQ_HZ,
                durationMs = ERROR_BEEP_DURATION_MS,
                addThirdHarmonic = false,
            )
        }

        return try {
            val bufferBytes = samples.size * 2
            val track = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setSampleRate(SAMPLE_RATE_HZ)
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build(),
                )
                .setBufferSizeInBytes(bufferBytes)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .build()

            val written = track.write(samples, 0, samples.size)
            if (track.state != AudioTrack.STATE_INITIALIZED || written <= 0) {
                track.release()
                null
            } else {
                if (isSuccess) {
                    successToneTrack = track
                } else {
                    errorToneTrack = track
                }
                track
            }
        } catch (_: RuntimeException) {
            null
        }
    }

    private fun synthesizeTone(
        frequencyHz: Double,
        durationMs: Int,
        addThirdHarmonic: Boolean,
    ): ShortArray {
        val totalSamples = (SAMPLE_RATE_HZ * (durationMs / 1000.0)).roundToInt()
        val fadeInSamples = (SAMPLE_RATE_HZ * 0.004).roundToInt().coerceAtLeast(1)
        val fadeOutSamples = (SAMPLE_RATE_HZ * 0.012).roundToInt().coerceAtLeast(1)
        val pcm = ShortArray(totalSamples)

        for (i in 0 until totalSamples) {
            val t = i.toDouble() / SAMPLE_RATE_HZ
            var sample = sin(2.0 * PI * frequencyHz * t)
            if (addThirdHarmonic) {
                sample = sample * 0.88 + sin(2.0 * PI * (frequencyHz * 3.0) * t) * 0.12
            }

            val envelope = when {
                i < fadeInSamples -> i.toDouble() / fadeInSamples
                i >= totalSamples - fadeOutSamples ->
                    (totalSamples - 1 - i).coerceAtLeast(0).toDouble() / fadeOutSamples
                else -> 1.0
            }

            val scaled = (sample * envelope * Short.MAX_VALUE * 0.85).roundToInt()
            pcm[i] = scaled.coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
        return pcm
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        invitationChannel?.setMethodCallHandler(null)
        invitationChannel = null
        scanFeedbackChannel?.setMethodCallHandler(null)
        scanFeedbackChannel = null
        successToneTrack?.release()
        successToneTrack = null
        errorToneTrack?.release()
        errorToneTrack = null
        toneGenerator?.release()
        toneGenerator = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
