package com.nexsales.nexsales_mobile

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val MAPS_CHANNEL = "com.nexsales.nexsales_mobile/maps"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MAPS_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "openMap") {
                    val lat = call.argument<Double>("lat")
                    val lng = call.argument<Double>("lng")
                    val label = call.argument<String>("label") ?: "Retailer"
                    if (lat != null && lng != null) {
                        try {
                            val encoded = Uri.encode(label)
                            val geoUri = Uri.parse("geo:$lat,$lng?q=$lat,$lng($encoded)")
                            val intent = Intent(Intent.ACTION_VIEW, geoUri)
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            try {
                                val webUri = Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng")
                                startActivity(Intent(Intent.ACTION_VIEW, webUri))
                                result.success(true)
                            } catch (e2: Exception) {
                                result.error("MAP_ERROR", e2.message, null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGS", "lat and lng required", null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
