package com.example.its

import android.app.*
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.*
import java.time.*

/** The visible service owns the listeners independently of the Flutter activity. */
class PlanService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val subscriptions = mutableListOf<ListenerRegistration>()
    private val data = mutableMapOf<String, List<DocumentSnapshot>>()
    private var owner = ""
    private var family = ""
    private var generation = 0
    private val auth by lazy { FirebaseAuth.getInstance() }
    private val authListener = FirebaseAuth.AuthStateListener {
        if (it.currentUser?.uid != owner) unlink()
    }

    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val channel = "ilac_dostum_plan"
        getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(channel, "Plan takibi", NotificationManager.IMPORTANCE_LOW)
        )
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE)
        startForeground(8100, Notification.Builder(this, channel)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("İlaç Dostum")
            .setContentText("Aileden gelen plan değişiklikleri takip ediliyor.")
            .setContentIntent(open).setOngoing(true).build())
        val uid = intent?.getStringExtra("uid").orEmpty()
        val id = intent?.getStringExtra("family").orEmpty()
        if (uid.isBlank() || id.isBlank() || auth.currentUser?.uid != uid) {
            unlink()
        } else if (uid != owner || id != family || subscriptions.isEmpty()) {
            if (owner.isNotEmpty()) auth.removeAuthStateListener(authListener)
            owner = uid
            family = id
            auth.addAuthStateListener(authListener)
            listen()
        }
        return START_NOT_STICKY
    }

    private fun clearListeners() {
        generation++
        handler.removeCallbacksAndMessages(null)
        subscriptions.forEach { it.remove() }
        subscriptions.clear()
        data.clear()
    }

    private fun unlink() {
        clearListeners()
        DoseSignalReceiver.sync(this, emptySet())
        stopService(Intent(this, RingService::class.java))
        stopSelf()
    }

    private fun listen() {
        clearListeners()
        val token = generation
        val today = LocalDate.now()
        val root = FirebaseFirestore.getInstance().collection("families").document(family)
        val queries = mapOf(
            "medications" to root.collection("medications"),
            "schedules" to root.collection("schedules"),
            "logs" to root.collection("intakeLogs").whereEqualTo("scheduledDate", today.toString())
        )
        for ((key, query) in queries) {
            subscriptions += query.addSnapshotListener { snapshot, error ->
                if (token != generation) return@addSnapshotListener
                if (error != null) {
                    Log.w("DosePlan", "Listener error: " + error.code)
                    if (error.code == FirebaseFirestoreException.Code.PERMISSION_DENIED) unlink()
                    else handler.postDelayed({ if (token == generation) listen() }, 30000)
                    return@addSnapshotListener
                }
                data[key] = snapshot?.documents.orEmpty()
                if (data.size == queries.size) reconcile(today)
            }
        }
        val midnight = today.plusDays(1).atStartOfDay(ZoneId.systemDefault()).toInstant()
        handler.postDelayed({ listen() }, (midnight.toEpochMilli() - System.currentTimeMillis()).coerceAtLeast(1000))
        Log.i("DosePlan", "Plan listener started")
    }

    private fun reconcile(day: LocalDate) {
        val meds = data.getValue("medications").associateBy { it.id }
        val recorded = data.getValue("logs").mapNotNull { it["scheduleId"] as? String }.toSet()
        val times = mutableSetOf<Long>()
        val date = day.toString()
        for (schedule in data.getValue("schedules")) {
            val med = meds[schedule["medicationId"] as? String ?: continue] ?: continue
            if (med["active"] != true || schedule["active"] != true || schedule.id in recorded) continue
            val expiry = med["expiryMonth"] as? String
            if (expiry != null && (runCatching { YearMonth.parse(expiry) }.getOrNull() ?: continue) < YearMonth.from(day)) continue
            if ((schedule["startDate"] as? String ?: continue) > date) continue
            if ((schedule["endDate"] as? String ?: date) < date) continue
            val days = schedule["daysOfWeek"] as? List<*> ?: emptyList<Any>()
            if (days.isNotEmpty() && days.none { (it as? Number)?.toInt() == day.dayOfWeek.value }) continue
            val time = runCatching { LocalTime.parse(schedule.getString("time")) }.getOrNull() ?: continue
            val at = day.atTime(time).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
            if (at > System.currentTimeMillis()) times.add(at)
        }
        DoseSignalReceiver.sync(this, times)
        Log.i("DosePlan", "Pending alarm count: " + times.size)
    }

    override fun onTimeout(startId: Int, fgsType: Int) { stopSelf() }

    override fun onDestroy() {
        clearListeners()
        if (owner.isNotEmpty()) auth.removeAuthStateListener(authListener)
        super.onDestroy()
    }
}
