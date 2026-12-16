package com.fc.date_love

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Prevent screenshots, screen recording, and recent-apps preview across the entire app.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
