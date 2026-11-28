package tv.memc.player

import android.app.Activity
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.SeekBar
import android.widget.TextView
import android.widget.Toast
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.VideoSize
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.datasource.DefaultHttpDataSource
import java.util.Locale

class MainActivity : Activity() {
    private lateinit var glView: MemcGlSurfaceView
    private lateinit var statusText: TextView
    private lateinit var levelText: TextView
    private lateinit var seekBar: SeekBar
    private lateinit var playButton: Button
    private lateinit var seekVideo: SeekBar
    private lateinit var timeText: TextView

    private var player: ExoPlayer? = null
    private var outputSurface: android.view.Surface? = null
    private var pendingUri: Uri? = null
    private var requestHeaders: Map<String, String> = emptyMap()
    private var httpDataSourceFactory: DefaultHttpDataSource.Factory? = null
    private var isSeeking = false
    private var currentLevel = 5
    private val uiHandler = Handler(Looper.getMainLooper())

    private val progressRunnable = object : Runnable {
        override fun run() {
            updatePlaybackProgress()
            uiHandler.postDelayed(this, 400)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        currentLevel = getPreferences(MODE_PRIVATE).getInt("memc_level", 5).coerceIn(0, 10)
        pendingUri = resolveMediaUri(intent)
        requestHeaders = readRequestHeaders(intent)
        buildUi()
        glView.onSurfaceReady = { surface ->
            runOnUiThread {
                outputSurface?.release()
                outputSurface = surface
                ensurePlayer()
                player?.setVideoSurface(surface)
                pendingUri?.let { startPlayback(it) }
            }
        }
        glView.onRendererStatus = { message ->
            runOnUiThread { statusText.text = message }
        }
        uiHandler.post(progressRunnable)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        requestHeaders = readRequestHeaders(intent)
        httpDataSourceFactory?.setDefaultRequestProperties(requestHeaders)
        resolveMediaUri(intent)?.let {
            pendingUri = it
            startPlayback(it)
        }
    }

    private fun buildUi() {
        glView = MemcGlSurfaceView(this).apply {
            setZOrderMediaOverlay(false)
            setBackgroundColor(Color.BLACK)
        }

        val root = FrameLayout(this)
        root.addView(glView, FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT
        ))

        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(22), dp(20), dp(22), dp(20))
            background = GradientDrawable().apply {
                setColor(Color.argb(232, 8, 15, 24))
                cornerRadius = dp(18).toFloat()
                setStroke(dp(1), Color.rgb(47, 82, 111))
            }
            elevation = dp(12).toFloat()
        }

        val title = text("MEMC", 30f, Color.WHITE, true)
        panel.addView(title, matchWrap())
        panel.addView(text("Плавность движения", 16f, Color.rgb(170, 198, 220)), topMargin(4))

        statusText = text("Ожидаю запуск фильма из LAMPA или выбор файла.", 13f, Color.rgb(153, 184, 207))
        panel.addView(statusText, topMargin(18))

        val line = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        line.addView(text("Интенсивность", 16f, Color.WHITE, true), LinearLayout.LayoutParams(0, dp(32), 1f))
        levelText = text("$currentLevel/10", 20f, Color.rgb(85, 184, 255), true)
        line.addView(levelText)
        panel.addView(line, topMargin(16))

        seekBar = SeekBar(this).apply {
            max = 10
            progress = currentLevel
            contentDescription = "Интенсивность MEMC от 0 до 10"
            isFocusable = true
            isFocusableInTouchMode = true
            setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                override fun onProgressChanged(bar: SeekBar?, value: Int, fromUser: Boolean) {
                    if (fromUser) setMemcLevel(value)
                }
                override fun onStartTrackingTouch(bar: SeekBar?) {}
                override fun onStopTrackingTouch(bar: SeekBar?) {}
            })
        }
        panel.addView(seekBar, topMargin(2))

        panel.addView(text("Быстрые режимы", 14f, Color.rgb(170, 198, 220), true), topMargin(12))
        val presets = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        listOf(0 to "Выкл.", 3 to "Слабая", 6 to "Средняя", 10 to "Сильная").forEach { (value, label) ->
            val button = Button(this).apply {
                text = label
                textSize = 11f
                minWidth = 0
                minimumWidth = 0
                isAllCaps = false
                setPadding(dp(3), 0, dp(3), 0)
                setOnClickListener { setMemcLevel(value) }
            }
            presets.addView(button, LinearLayout.LayoutParams(0, dp(48), 1f).apply {
                if (value != 0) leftMargin = dp(3)
            })
        }
        panel.addView(presets, topMargin(4))

        panel.addView(text(
            "Экспериментальная GPU-интерполяция. Пока не подтверждена производительность на этой модели ТВ.",
            12f, Color.rgb(210, 177, 113)
        ), topMargin(12))

        panel.addView(text("Фильм", 14f, Color.rgb(170, 198, 220), true), topMargin(18))
        timeText = text("00:00 / 00:00", 12f, Color.WHITE)
        panel.addView(timeText, topMargin(3))

        seekVideo = SeekBar(this).apply {
            max = 1000
            isFocusable = true
            setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                override fun onProgressChanged(bar: SeekBar?, value: Int, fromUser: Boolean) {
                    isSeeking = fromUser
                    if (fromUser) {
                        val p = player
                        val duration = p?.duration ?: C.TIME_UNSET
                        if (duration > 0 && duration != C.TIME_UNSET) {
                            timeText.text = "${formatTime(duration * value / 1000)} / ${formatTime(duration)}"
                        }
                    }
                }
                override fun onStartTrackingTouch(bar: SeekBar?) { isSeeking = true }
                override fun onStopTrackingTouch(bar: SeekBar?) {
                    val p = player
                    val duration = p?.duration ?: C.TIME_UNSET
                    if (duration > 0 && duration != C.TIME_UNSET) p?.seekTo(duration * (bar?.progress ?: 0) / 1000)
                    isSeeking = false
                }
            })
        }
        panel.addView(seekVideo, topMargin(0))

        val controls = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
        }
        playButton = Button(this).apply {
            text = "▶  Старт"
            isAllCaps = false
            setOnClickListener { togglePlayback() }
        }
        controls.addView(playButton, LinearLayout.LayoutParams(0, dp(48), 1f))
        val openButton = Button(this).apply {
            text = "Открыть файл"
            isAllCaps = false
            setOnClickListener { openFilePicker() }
        }
        controls.addView(openButton, LinearLayout.LayoutParams(0, dp(48), 1f).apply { leftMargin = dp(6) })
        panel.addView(controls, topMargin(12))

        val stopButton = Button(this).apply {
            text = "Остановить"
            isAllCaps = false
            setOnClickListener {
                player?.stop()
                statusText.text = "Воспроизведение остановлено."
            }
        }
        panel.addView(stopButton, topMargin(4))

        val scroll = android.widget.ScrollView(this).apply {
            isFillViewport = true
            addView(panel)
        }
        val panelParams = FrameLayout.LayoutParams(dp(390), ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.START or Gravity.CENTER_VERTICAL).apply {
            leftMargin = dp(22)
            topMargin = dp(16)
            bottomMargin = dp(16)
        }
        root.addView(scroll, panelParams)
        setContentView(root)
        setMemcLevel(currentLevel, persist = false)
    }

    private fun ensurePlayer() {
        if (player != null) return
        val httpFactory = DefaultHttpDataSource.Factory()
            .setUserAgent("MEMC/0.1.0 (Android TV)")
            .setAllowCrossProtocolRedirects(true)
            .setDefaultRequestProperties(requestHeaders)
        httpDataSourceFactory = httpFactory
        val mediaSourceFactory = DefaultMediaSourceFactory(DefaultDataSource.Factory(this, httpFactory))
        val p = ExoPlayer.Builder(this)
            .setMediaSourceFactory(mediaSourceFactory)
            .build()
        p.setAudioAttributes(AudioAttributes.DEFAULT, true)
        p.addListener(object : Player.Listener {
            override fun onPlaybackStateChanged(playbackState: Int) {
                statusText.text = when (playbackState) {
                    Player.STATE_BUFFERING -> "Буферизация фильма…"
                    Player.STATE_READY -> "Плеер готов. Уровень MEMC: $currentLevel/10"
                    Player.STATE_ENDED -> "Фильм завершён."
                    else -> "Плеер ожидает видео."
                }
                updatePlaybackControls()
            }

            override fun onIsPlayingChanged(isPlaying: Boolean) {
                updatePlaybackControls()
            }

            override fun onVideoSizeChanged(videoSize: VideoSize) {
                glView.setVideoSize(videoSize.width, videoSize.height)
                statusText.text = "Видео ${videoSize.width}×${videoSize.height}. MEMC: $currentLevel/10"
            }

            override fun onPlayerError(error: PlaybackException) {
                statusText.text = "Ошибка воспроизведения: ${error.errorCodeName}"
                Toast.makeText(this@MainActivity, error.errorCodeName, Toast.LENGTH_LONG).show()
            }
        })
        player = p
    }

    private fun startPlayback(uri: Uri) {
        ensurePlayer()
        val p = player ?: return
        if (outputSurface == null) {
            statusText.text = "Подготавливаю видеовыход…"
            return
        }
        val path = uri.toString().lowercase(Locale.ROOT)
        val itemBuilder = MediaItem.Builder().setUri(uri)
        when {
            path.substringBefore('?').endsWith(".m3u8") -> itemBuilder.setMimeType(MimeTypes.APPLICATION_M3U8)
            path.substringBefore('?').endsWith(".mpd") -> itemBuilder.setMimeType(MimeTypes.APPLICATION_MPD)
        }
        p.setMediaItem(itemBuilder.build())
        p.prepare()
        p.playWhenReady = true
        if (pendingUri == uri) pendingUri = null
        statusText.text = "Открываю фильм…"
    }

    private fun setMemcLevel(value: Int, persist: Boolean = true) {
        currentLevel = value.coerceIn(0, 10)
        if (::seekBar.isInitialized && seekBar.progress != currentLevel) seekBar.progress = currentLevel
        if (::levelText.isInitialized) levelText.text = "$currentLevel/10"
        if (::glView.isInitialized) glView.setMemcStrength(currentLevel)
        if (persist) getPreferences(MODE_PRIVATE).edit().putInt("memc_level", currentLevel).apply()
    }

    private fun togglePlayback() {
        val p = player
        if (p == null || p.currentMediaItem == null) {
            openFilePicker()
            return
        }
        if (p.isPlaying) p.pause() else p.play()
        updatePlaybackControls()
    }

    private fun updatePlaybackControls() {
        if (!::playButton.isInitialized) return
        playButton.text = if (player?.isPlaying == true) "Ⅱ  Пауза" else "▶  Старт"
    }

    private fun updatePlaybackProgress() {
        val p = player ?: return
        val duration = p.duration
        val position = p.currentPosition
        if (!isSeeking && duration > 0 && duration != C.TIME_UNSET) {
            seekVideo.progress = ((position * 1000) / duration).toInt().coerceIn(0, 1000)
            timeText.text = "${formatTime(position)} / ${formatTime(duration)}"
        } else if (duration == C.TIME_UNSET) {
            timeText.text = "${formatTime(position)} / LIVE"
        }
    }

    private fun openFilePicker() {
        val pick = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "video/*"
        }
        @Suppress("DEPRECATION")
        startActivityForResult(pick, REQUEST_OPEN_VIDEO)
    }

    @Deprecated("Uses the Android document picker for Android 10 compatibility")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_OPEN_VIDEO && resultCode == RESULT_OK) {
            data?.data?.let { uri ->
                try {
                    contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                } catch (_: Exception) { }
                startPlayback(uri)
            }
        }
    }

    private fun readRequestHeaders(sourceIntent: Intent?): Map<String, String> {
        val headers = linkedMapOf<String, String>()
        val rawHeaders = sourceIntent?.extras?.get("headers")
        val bundle = rawHeaders as? Bundle
        bundle?.keySet()?.forEach { key ->
            bundle.getString(key)?.takeIf { it.isNotBlank() }?.let { headers[key] = it }
        }
        val map = rawHeaders as? Map<*, *>
        map?.forEach { (key, value) ->
            if (key is String && value is String && value.isNotBlank()) headers[key] = value
        }
        return headers
    }

    private fun resolveMediaUri(intent: Intent?): Uri? {
        intent ?: return null
        intent.data?.let { return it }
        @Suppress("DEPRECATION")
        (intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri)?.let { return it }
        intent.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.uri?.let { return it }
        val keys = listOf("url", "uri", "path", "filePath", "contentUri", Intent.EXTRA_TEXT)
        for (key in keys) {
            val raw = intent.getStringExtra(key)?.takeIf { it.isNotBlank() } ?: continue
            return Uri.parse(raw)
        }
        return null
    }

    private fun text(value: String, size: Float, color: Int, bold: Boolean = false) =
        TextView(this).apply {
            text = value
            textSize = size
            setTextColor(color)
            if (bold) setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER_VERTICAL
        }

    private fun matchWrap() = LinearLayout.LayoutParams(
        ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT
    )

    private fun topMargin(value: Int) = LinearLayout.LayoutParams(
        ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT
    ).apply { topMargin = dp(value) }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density + 0.5f).toInt()

    private fun formatTime(ms: Long): String {
        val total = (ms.coerceAtLeast(0) / 1000).toInt()
        return String.format(Locale.US, "%02d:%02d", total / 60, total % 60)
    }

    override fun onResume() {
        super.onResume()
        if (::glView.isInitialized) glView.onResume()
    }

    override fun onPause() {
        if (::glView.isInitialized) glView.onPause()
        super.onPause()
    }

    override fun onDestroy() {
        uiHandler.removeCallbacks(progressRunnable)
        player?.clearVideoSurface()
        player?.release()
        player = null
        outputSurface?.release()
        outputSurface = null
        if (::glView.isInitialized) glView.releaseInputSurface()
        super.onDestroy()
    }

    companion object {
        private const val REQUEST_OPEN_VIDEO = 7301
    }
}
