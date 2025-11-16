package com.om1cael.hidroly

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent
import android.os.Bundle

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.om1cael.hidroly/notification_actions"
    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        
        val action = intent.action ?: return
        
        if (action.startsWith("add_")) {
            val amountStr = action.substring(4) // Remove "add_" prefix
            val amount = amountStr.toIntOrNull()
            
            if (amount != null) {
                // Post to message queue to ensure Flutter engine is ready
                flutterEngine?.dartExecutor?.let {
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                        methodChannel?.invokeMethod("addWater", amount)
                    }, 100)
                }
            }
            
            // Clear the intent action to prevent re-processing
            intent.action = ""
        }
    }
}
