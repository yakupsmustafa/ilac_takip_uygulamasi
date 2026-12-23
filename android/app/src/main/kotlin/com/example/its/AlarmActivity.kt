package com.example.its

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.Gravity
import android.view.WindowManager
import android.widget.*

/** No names or medication details on the locked screen. */
class AlarmActivity : Activity() {
    private val check = object : Runnable {
        override fun run() {
            if (!RingService.ringing) finish()
            else window.decorView.postDelayed(this, 500)
        }
    }

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (android.os.Build.VERSION.SDK_INT == 26) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        }
        val pad = (24 * resources.displayMetrics.density).toInt()
        val body = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.BLACK)
            setPadding(pad, pad, pad, pad)
        }
        fun line(value: String, size: Float) {
            body.addView(TextView(this).apply {
                text = value
                textSize = size
                gravity = Gravity.CENTER
                setTextColor(Color.WHITE)
                setPadding(0, 0, 0, pad)
            })
        }
        line("İlaç saati", 34f)
        line(intent.getStringExtra("time").orEmpty(), 48f)
        line("İlaç planınızı kontrol edin.", 23f)
        body.addView(Button(this).apply {
            text = "SUSTUR"
            textSize = 29f
            setTextColor(Color.BLACK)
            setBackgroundColor(Color.YELLOW)
            minimumHeight = pad * 4
            setOnClickListener {
                stopService(Intent(this@AlarmActivity, RingService::class.java))
                finish()
            }
        }, LinearLayout.LayoutParams(-1, -2))
        line("Susturmak ilacı alındı olarak kaydetmez.", 18f)
        setContentView(ScrollView(this).apply { isFillViewport = true; addView(body) })
    }

    override fun onResume() {
        super.onResume()
        window.decorView.post(check)
    }
    override fun onPause() {
        window.decorView.removeCallbacks(check)
        super.onPause()
    }
}
