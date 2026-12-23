package com.example.its

import android.app.*
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.*
import android.util.Log
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter

class RingService : Service() {
    companion object {
        const val CHANNEL = "ilac_dostum_alarm_v2"
        const val LENGTH = 30000L
        const val STOP = "com.example.its.STOP_RING"
        var ringing = false
            private set
    }

    private var player: MediaPlayer? = null
    private val handler = Handler(Looper.getMainLooper())
    override fun onBind(intent: Intent?) = null
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == STOP || intent == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        val time = intent.getLongExtra("at", 0L)
        val label = Instant.ofEpochMilli(time).atZone(ZoneId.systemDefault())
            .format(DateTimeFormatter.ofPattern("HH:mm"))
        val nm = getSystemService(NotificationManager::class.java)
        val channel = nm.getNotificationChannel(CHANNEL)
        if (channel == null || channel.importance == NotificationManager.IMPORTANCE_NONE ||
            !nm.areNotificationsEnabled()) {
            stopSelf()
            return START_NOT_STICKY
        }
        val open = PendingIntent.getActivity(this, 1, Intent(this, AlarmActivity::class.java)
            .putExtra("time", label), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val stop = PendingIntent.getService(this, 2, Intent(this, RingService::class.java)
            .setAction(STOP), PendingIntent.FLAG_IMMUTABLE)
        val alert = Notification.Builder(this, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentTitle("İlaç saati · $label")
            .setContentText("İlaç planınızı kontrol edin.")
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setContentIntent(open)
            .setFullScreenIntent(open, true)
            .addAction(Notification.Action.Builder(null, "SUSTUR", stop).build())
            .build()
        ringing = true
        startForeground(8200, alert)
        handler.removeCallbacksAndMessages(null)
        handler.postDelayed({ stopSelf() }, LENGTH)
        Log.i("DoseSignal", "Reminder started for $label")
        val audio = getSystemService(AudioManager::class.java)
        if (channel.importance < NotificationManager.IMPORTANCE_DEFAULT ||
            nm.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL ||
            audio.ringerMode == AudioManager.RINGER_MODE_SILENT) return START_NOT_STICKY
        val attrs = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        if (channel.shouldVibrate() && Build.VERSION.SDK_INT == 30 && Build.DEVICE == "ginkgo") {
            val vibrator = getSystemService(Vibrator::class.java)
            if (vibrator.hasVibrator()) {
                val pattern = longArrayOf(0, 1050, 500, 1050, 500, 1050, 500, 1050)
                vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1), attrs)
            }
        }
        val sound = channel.sound ?: return START_NOT_STICKY
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL ||
            audio.isStreamMute(AudioManager.STREAM_ALARM) || audio.getStreamVolume(AudioManager.STREAM_ALARM) == 0 ||
            audio.mode != AudioManager.MODE_NORMAL) return START_NOT_STICKY
        // On devices that play the channel sound, let the first chime finish first.
        val delay = if (Build.DEVICE == "ginkgo" && Build.VERSION.SDK_INT == 30) 0L else 7000L
        handler.postDelayed({
            try {
                if (audio.mode != AudioManager.MODE_NORMAL || audio.ringerMode != AudioManager.RINGER_MODE_NORMAL ||
                    nm.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL) return@postDelayed
                val p = MediaPlayer()
                player = p
                p.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
                p.setAudioAttributes(attrs)
                p.setDataSource(this, sound)
                p.isLooping = true
                p.setOnErrorListener { _, what, extra ->
                    Log.w("DoseSignal", "Playback error $what/$extra")
                    true
                }
                p.setOnPreparedListener {
                    if (ringing && player === it) {
                        it.start()
                        Log.i("DoseSignal", "Playback started")
                    }
                }
                p.prepareAsync()
            } catch (error: Exception) {
                Log.w("DoseSignal", "Playback failed", error)
            }
        }, delay)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        ringing = false
        handler.removeCallbacksAndMessages(null)
        player?.release()
        player = null
        Log.i("DoseSignal", "Reminder stopped")
        super.onDestroy()
    }
}
