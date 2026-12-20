package com.mudmar.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import com.google.android.libraries.places.api.Places
import com.google.android.libraries.places.api.model.AutocompleteSessionToken
import com.google.android.libraries.places.api.model.Place
import com.google.android.libraries.places.api.net.FetchPlaceRequest
import com.google.android.libraries.places.api.net.FindAutocompletePredictionsRequest
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var placesLanguage: String? = null
    private var placesSession: AutocompleteSessionToken? = null

    private var bookingSink: EventChannel.EventSink? = null
    private var pendingBooking: String? = null

    // Firebase and locally displayed alerts both deliver booking_id in the launch intent.
    private fun acceptTap(source: Intent) {
        if (source.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val id = source.getStringExtra("booking_id") ?: return
        source.removeExtra("booking_id")
        val sink = bookingSink
        if (sink == null) pendingBooking = id else sink.success(id)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        acceptTap(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        acceptTap(intent)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mudmar.app/booking_taps")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    bookingSink = events
                    pendingBooking?.let { events.success(it) }
                    pendingBooking = null
                }

                override fun onCancel(arguments: Any?) {
                    bookingSink = null
                }
            })
        val manager = getSystemService(NotificationManager::class.java)
        val channel = "mudmar_updates"
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel(channel, "مضمار", NotificationManager.IMPORTANCE_HIGH))
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mudmar.app/notifications")
            .setMethodCallHandler { call, result ->
                if (call.method != "show") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (Build.VERSION.SDK_INT < 33 || checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) {
                    val open = Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                    val notificationId = android.os.SystemClock.uptimeMillis().toInt()
                    open.putExtra("booking_id", call.argument<String>("booking_id"))
                    val tap = PendingIntent.getActivity(this, notificationId, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                    val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, channel) else Notification.Builder(this)
                    manager.notify(notificationId, builder
                        .setSmallIcon(R.drawable.ic_notification)
                        .setContentTitle(call.argument<String>("title"))
                        .setContentText(call.argument<String>("body"))
                        .setContentIntent(tap).setAutoCancel(true).build())
                }
                result.success(null)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sa.mudmar/maps_config")
            .setMethodCallHandler { call, result ->
                if (call.method == "isConfigured") {
                    val info = packageManager.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
                    val key = info.metaData?.getString("com.google.android.geo.API_KEY")
                    result.success(!key.isNullOrBlank())
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sa.mudmar/places")
            .setMethodCallHandler { call, result ->
                if (call.method == "endSession") {
                    placesSession = null
                    result.success(null)
                    return@setMethodCallHandler
                }
                val info = packageManager.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
                val key = info.metaData?.getString("com.google.android.geo.API_KEY")
                if (key.isNullOrBlank()) {
                    result.error("places_unavailable", "Place search is not configured", null)
                    return@setMethodCallHandler
                }
                val language = if (call.argument<String>("language") == "en") "en" else "ar"
                if (!Places.isInitialized() || placesLanguage != language) {
                    Places.initializeWithNewPlacesApiEnabled(applicationContext, key, Locale(language))
                    placesLanguage = language
                    placesSession = null
                }
                val client = Places.createClient(this)
                when (call.method) {
                    "search" -> {
                        val query = call.argument<String>("query")?.trim().orEmpty()
                        if (query.length < 2) {
                            result.success(emptyList<Any>())
                            return@setMethodCallHandler
                        }
                        val token = placesSession ?: AutocompleteSessionToken.newInstance().also { placesSession = it }
                        val request = FindAutocompletePredictionsRequest.builder()
                            .setQuery(query)
                            .setCountries(listOf("SA"))
                            .setSessionToken(token)
                            .build()
                        client.findAutocompletePredictions(request)
                            .addOnSuccessListener { response ->
                                result.success(response.autocompletePredictions.map {
                                    mapOf("id" to it.placeId,
                                        "title" to it.getPrimaryText(null).toString(),
                                        "subtitle" to it.getSecondaryText(null).toString())
                                })
                            }
                            .addOnFailureListener { result.error("places_search_failed", it.message, null) }
                    }
                    "resolve" -> {
                        val id = call.argument<String>("id")
                        if (id.isNullOrBlank()) {
                            result.error("invalid_place", "Missing place ID", null)
                            return@setMethodCallHandler
                        }
                        val token = placesSession
                        val request = FetchPlaceRequest.builder(id,
                            listOf(Place.Field.LOCATION, Place.Field.ADDRESS_COMPONENTS))
                            .setSessionToken(token)
                            .build()
                        client.fetchPlace(request)
                            .addOnSuccessListener { response ->
                                if (placesSession == token) placesSession = null
                                val place = response.place
                                val components = place.addressComponents?.asList().orEmpty()
                                fun component(type: String) = components.firstOrNull { type in it.types }
                                val country = component("country")?.shortName
                                val location = place.location
                                if (country != "SA" || location == null) {
                                    result.error("outside_saudi_arabia", "Choose a place in Saudi Arabia", null)
                                } else {
                                    result.success(mapOf(
                                        "latitude" to location.latitude,
                                        "longitude" to location.longitude,
                                        "countryCode" to country,
                                        "city" to (component("locality")?.name ?: component("administrative_area_level_2")?.name.orEmpty()),
                                        "neighborhood" to (component("sublocality_level_1")?.name ?: component("sublocality")?.name.orEmpty())))
                                }
                            }
                            .addOnFailureListener { result.error("places_resolve_failed", it.message, null) }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
