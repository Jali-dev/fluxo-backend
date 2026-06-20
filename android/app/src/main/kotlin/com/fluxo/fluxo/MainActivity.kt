package com.fluxo.fluxo

import android.net.Uri
import android.os.Bundle
import android.util.Log
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.google.android.gms.cast.MediaInfo
import com.google.android.gms.cast.MediaLoadOptions
import com.google.android.gms.cast.MediaMetadata
import com.google.android.gms.cast.MediaStatus
import com.google.android.gms.cast.framework.CastContext
import com.google.android.gms.cast.framework.CastSession
import com.google.android.gms.cast.framework.SessionManager
import com.google.android.gms.cast.framework.media.RemoteMediaClient
import com.google.android.gms.common.images.WebImage
import androidx.mediarouter.app.MediaRouteChooserDialogFragment
import androidx.mediarouter.app.MediaRouteControllerDialogFragment
import androidx.mediarouter.media.MediaRouteSelector
import androidx.mediarouter.media.MediaRouter
import com.google.android.gms.cast.CastMediaControlIntent

class MainActivity: FlutterFragmentActivity() {
    private val CHANNEL = "com.fluxo.fluxo/cast"
    private var castContext: CastContext? = null
    private var castChannel: MethodChannel? = null
    private var observedMediaClient: RemoteMediaClient? = null

    private val mediaClientCallback = object : RemoteMediaClient.Callback() {
        override fun onStatusUpdated() = emitCastState()
        override fun onMetadataUpdated() = emitCastState()
    }
    private val progressListener = RemoteMediaClient.ProgressListener { _, _ -> emitCastState() }

    private val sessionManagerListener = object : com.google.android.gms.cast.framework.SessionManagerListener<CastSession> {
        override fun onSessionStarted(session: CastSession, sessionId: String) {
            startCastService()
            attachRemoteMediaClient()
        }
        override fun onSessionEnded(session: CastSession, error: Int) {
            detachRemoteMediaClient()
            stopCastService()
            emitCastState()
        }
        override fun onSessionResumed(session: CastSession, wasSuspended: Boolean) {
            startCastService()
            attachRemoteMediaClient()
        }
        override fun onSessionStarting(session: CastSession) {}
        override fun onSessionEnding(session: CastSession) {}
        override fun onSessionResuming(session: CastSession, sessionId: String) {}
        override fun onSessionStartFailed(session: CastSession, error: Int) {}
        override fun onSessionResumeFailed(session: CastSession, error: Int) {}
        override fun onSessionSuspended(session: CastSession, reason: Int) {}
    }

    private var pendingSharedUrl: String? = null
    private var flutterEngineInstance: FlutterEngine? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
        try {
            castContext = CastContext.getSharedInstance(this)
        } catch (e: Exception) {
            // Log error but allow app to start
            android.util.Log.e("FluxoCast", "Error initializing CastContext", e)
        }
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: android.content.Intent) {
        if (android.content.Intent.ACTION_SEND == intent.action && "text/plain" == intent.type) {
            intent.getStringExtra(android.content.Intent.EXTRA_TEXT)?.let { url ->
                pendingSharedUrl = url
                // If Flutter is ready, send it immediately
                flutterEngineInstance?.dartExecutor?.binaryMessenger?.let { messenger ->
                    MethodChannel(messenger, CHANNEL).invokeMethod("onLinkReceived", url)
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        try {
            castContext?.sessionManager?.addSessionManagerListener(sessionManagerListener, CastSession::class.java)
            attachRemoteMediaClient()
        } catch (e: Exception) {
            android.util.Log.e("FluxoCast", "Error adding session listener", e)
        }
    }

    override fun onPause() {
        super.onPause()
        try {
            castContext?.sessionManager?.removeSessionManagerListener(sessionManagerListener, CastSession::class.java)
            detachRemoteMediaClient()
        } catch (e: Exception) {
            android.util.Log.e("FluxoCast", "Error removing session listener", e)
        }
    }

    private fun startCastService() {
        val intent = android.content.Intent(this, FluxoCastService::class.java)
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun stopCastService() {
        val intent = android.content.Intent(this, FluxoCastService::class.java)
        stopService(intent)
    }



    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngineInstance = flutterEngine

        castChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        castChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialLink" -> {
                    result.success(pendingSharedUrl)
                    pendingSharedUrl = null
                }
                "initCast" -> {
                    try {
                        castContext = CastContext.getSharedInstance(this)
                        attachRemoteMediaClient()
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e("FluxoCast", "Init failed", e)
                        result.error("INIT_ERROR", e.message, null)
                    }
                }
                "getCastState" -> result.success(currentCastState())
                "loadMedia" -> {
                    val url = call.argument<String>("url")
                    val title = call.argument<String>("title")
                    val subtitle = call.argument<String>("subtitle")
                    val imageUrl = call.argument<String>("imageUrl")
                    val contentType = call.argument<String>("contentType")
                    val isLive = call.argument<Boolean>("isLive") ?: false

                    if (url != null) {
                        result.success(loadMedia(url, title, subtitle, imageUrl, contentType, isLive))
                    } else {
                        result.error("INVALID_ARGS", "URL is required", null)
                    }
                }
                "play" -> {
                    val client = getRemoteMediaClient()
                    if (client == null) result.success(false) else {
                        client.play()
                        result.success(true)
                    }
                }
                "pause" -> {
                    val client = getRemoteMediaClient()
                    if (client == null) result.success(false) else {
                        client.pause()
                        result.success(true)
                    }
                }
                "stop" -> {
                    val client = getRemoteMediaClient()
                    if (client == null) result.success(false) else {
                        client.stop()
                        result.success(true)
                    }
                }
                "seek" -> {
                    val position = call.argument<Number>("position")?.toLong() ?: 0L
                    val mediaClient = getRemoteMediaClient()
                    if (mediaClient != null) {
                        val options = com.google.android.gms.cast.MediaSeekOptions.Builder()
                            .setPosition(position)
                            .build()
                        mediaClient.seek(options)
                        result.success(true)
                    } else {
                        result.error("NO_SESSION", "No active media session", null)
                    }
                }
                "setVolume" -> {
                    val volume = call.argument<Double>("volume") ?: 0.5
                    try {
                        val session = castContext?.sessionManager?.currentCastSession
                        if (session == null || !session.isConnected) result.success(false) else {
                            session.volume = volume.coerceIn(0.0, 1.0)
                            emitCastState()
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        result.error("VOLUME_ERROR", e.message, null)
                    }
                }
                "showRouteSelector" -> {
                    showCastDialog()
                    result.success(true) 
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun showCastDialog() {
        try {
            val castContext = CastContext.getSharedInstance(this)
            val session = castContext.sessionManager.currentCastSession
            
            if (session != null && session.isConnected) {
                // Show controller (Stop/Volume/etc)
                 val dialog = MediaRouteControllerDialogFragment()
                 dialog.show(supportFragmentManager, "CastController")
            } else {
                // Show chooser (Pick device)
                val mergedSelector = castContext.mergedSelector
                if (mergedSelector != null) {
                    val dialog = MediaRouteChooserDialogFragment()
                    dialog.routeSelector = mergedSelector
                    dialog.show(supportFragmentManager, "CastChooser")
                }
            }
        } catch (e: Exception) {
            Log.e("FluxoCast", "Error showing cast dialog", e)
        }
    }

    private fun attachRemoteMediaClient() {
        val client = getRemoteMediaClient()
        if (client === observedMediaClient) {
            emitCastState()
            return
        }
        detachRemoteMediaClient()
        observedMediaClient = client
        client?.registerCallback(mediaClientCallback)
        client?.addProgressListener(progressListener, 1000L)
        emitCastState()
    }

    private fun detachRemoteMediaClient() {
        observedMediaClient?.unregisterCallback(mediaClientCallback)
        observedMediaClient?.removeProgressListener(progressListener)
        observedMediaClient = null
    }

    private fun currentCastState(): Map<String, Any?> {
        val session = castContext?.sessionManager?.currentCastSession
        val client = session?.remoteMediaClient
        val connected = session?.isConnected == true
        val playerState = when (client?.playerState) {
            MediaStatus.PLAYER_STATE_BUFFERING -> "buffering"
            MediaStatus.PLAYER_STATE_PLAYING -> "playing"
            MediaStatus.PLAYER_STATE_PAUSED -> "paused"
            MediaStatus.PLAYER_STATE_IDLE -> "idle"
            else -> "unknown"
        }
        return mapOf(
            "connected" to connected,
            "deviceName" to session?.castDevice?.friendlyName,
            "playerState" to playerState,
            "positionMs" to (client?.approximateStreamPosition ?: 0L),
            "durationMs" to (client?.streamDuration ?: 0L),
            "volume" to (session?.volume ?: 0.0),
            "isLive" to (client?.mediaInfo?.streamType == MediaInfo.STREAM_TYPE_LIVE),
        )
    }

    private fun emitCastState() {
        castChannel?.invokeMethod("onCastStateChanged", currentCastState())
    }

    private fun getRemoteMediaClient(): com.google.android.gms.cast.framework.media.RemoteMediaClient? {
         if (castContext == null) {
             castContext = CastContext.getSharedInstance(this)
        }
        return castContext?.sessionManager?.currentCastSession?.remoteMediaClient
    }

    private fun loadMedia(url: String, title: String?, subtitle: String?, imageUrl: String?, contentType: String?, isLive: Boolean): Boolean {
        if (castContext == null) {
             castContext = CastContext.getSharedInstance(this)
        }
        
        val session = castContext?.sessionManager?.currentCastSession
        if (session == null || !session.isConnected) {
            Log.w("FluxoCast", "No active Cast session")
            return false
        }

        val meta = MediaMetadata(MediaMetadata.MEDIA_TYPE_MOVIE)
        meta.putString(MediaMetadata.KEY_TITLE, title ?: "Fluxo Video")
        meta.putString(MediaMetadata.KEY_SUBTITLE, subtitle ?: "Enviado desde Fluxo")
        if (!imageUrl.isNullOrEmpty()) {
            meta.addImage(WebImage(Uri.parse(imageUrl)))
        }

        // Determine stream type
        val streamType = if (isLive) MediaInfo.STREAM_TYPE_LIVE else MediaInfo.STREAM_TYPE_BUFFERED

        val mediaInfo = MediaInfo.Builder(url)
            .setStreamType(streamType)
            .setContentType(contentType ?: "video/mp4")
            .setMetadata(meta)
            .build()

        // Use MediaLoadOptions (Legacy but reliable)
        val options = MediaLoadOptions.Builder()
            .setAutoplay(true)
            .build()
            
        val remoteMediaClient = session.remoteMediaClient
        remoteMediaClient?.load(mediaInfo, options)
        attachRemoteMediaClient()
        return remoteMediaClient != null
    }
}
