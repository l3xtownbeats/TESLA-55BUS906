package tv.memc.player

import android.content.Context
import android.graphics.SurfaceTexture
import android.opengl.GLES30
import android.opengl.GLES11Ext
import android.opengl.GLSurfaceView
import android.util.Log
import android.view.Surface
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import java.util.concurrent.atomic.AtomicBoolean
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
import kotlin.math.max
import kotlin.math.min

class MemcGlSurfaceView(context: Context) : GLSurfaceView(context) {
    @Volatile private var readySurface: Surface? = null
    @Volatile var onSurfaceReady: ((Surface) -> Unit)? = null
        set(value) {
            field = value
            readySurface?.let { surface -> value?.invoke(surface) }
        }
    var onRendererStatus: ((String) -> Unit)? = null
    private val memcRenderer = MemcRenderer(
        requestRender = { requestRender() },
        surfaceReady = { surface ->
            readySurface = surface
            onSurfaceReady?.invoke(surface)
        },
        status = { onRendererStatus?.invoke(it) }
    )

    init {
        setEGLContextClientVersion(3)
        preserveEGLContextOnPause = true
        setRenderer(memcRenderer)
        renderMode = RENDERMODE_CONTINUOUSLY
        isFocusable = true
    }

    fun setMemcStrength(level: Int) {
        memcRenderer.strength = level.coerceIn(0, 10)
    }

    fun setVideoSize(width: Int, height: Int) {
        if (width <= 0 || height <= 0) return
        memcRenderer.requestedWidth = width.coerceAtMost(3840)
        memcRenderer.requestedHeight = height.coerceAtMost(2160)
        queueEvent { memcRenderer.applyVideoSize() }
    }

    fun releaseInputSurface() {
        queueEvent { memcRenderer.releaseInputSurface() }
    }
}

private class MemcRenderer(
    private val requestRender: () -> Unit,
    private val surfaceReady: (Surface) -> Unit,
    private val status: (String) -> Unit
) : GLSurfaceView.Renderer {
    @Volatile var strength: Int = 5
    @Volatile var requestedWidth: Int = 1920
    @Volatile var requestedHeight: Int = 1080

    private val framePending = AtomicBoolean(false)
    private val transform = FloatArray(16)
    private val quad = floatBuffer(floatArrayOf(
        -1f, -1f, 0f, 0f,
         1f, -1f, 1f, 0f,
        -1f,  1f, 0f, 1f,
         1f,  1f, 1f, 1f
    ))

    private var surfaceTexture: SurfaceTexture? = null
    private var decoderSurface: Surface? = null
    private var externalTexture = 0
    private var copyProgram = 0
    private var motionProgram = 0
    private var smoothProgram = 0
    private var outputProgram = 0
    private var framebuffer = 0
    private val frameTextures = IntArray(2)
    private var rawMotionTexture = 0
    private var motionTexture = 0
    private var frameWidth = 1920
    private var frameHeight = 1080
    private var blockSize = 16
    private var motionWidth = 120
    private var motionHeight = 68
    private var motionMipLevel = 6
    private var screenWidth = 1
    private var screenHeight = 1
    private var currentIndex = 0
    private var previousIndex = 0
    private var hasFrame = false
    private var hasPair = false
    private var lastTimestampNs = 0L
    private var arrivalTimeNs = 0L
    private var frameIntervalNs = DEFAULT_FRAME_INTERVAL_NS

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        // A recreated EGL context invalidates every GL object name. Rebuild all
        // resources and publish a fresh decoder Surface rather than reusing stale IDs.
        releaseInputSurface()
        externalTexture = 0
        copyProgram = 0
        motionProgram = 0
        smoothProgram = 0
        outputProgram = 0
        framebuffer = 0
        frameTextures.fill(0)
        rawMotionTexture = 0
        motionTexture = 0
        hasFrame = false
        hasPair = false
        framePending.set(false)
        lastTimestampNs = 0L

        GLES30.glDisable(GLES30.GL_DEPTH_TEST)
        GLES30.glClearColor(0f, 0f, 0f, 1f)

        val extensions = GLES30.glGetString(GLES30.GL_EXTENSIONS).orEmpty()
        val version = GLES30.glGetString(GLES30.GL_VERSION).orEmpty()
        if (!extensions.contains("GL_OES_EGL_image_external_essl3")) {
            status("GPU: нет GL_OES_EGL_image_external_essl3. Видеодекодирование через GPU-текстуру недоступно.")
            return
        }

        copyProgram = linkProgram(VERTEX_SHADER, COPY_EXTERNAL_SHADER)
        motionProgram = linkProgram(VERTEX_SHADER, MOTION_SHADER)
        smoothProgram = linkProgram(VERTEX_SHADER, SMOOTH_MOTION_SHADER)
        outputProgram = linkProgram(VERTEX_SHADER, OUTPUT_SHADER)
        if (copyProgram == 0 || motionProgram == 0 || smoothProgram == 0 || outputProgram == 0) {
            status("Ошибка компиляции GPU-шейдеров. MEMC не запущена.")
            return
        }

        val names = IntArray(1)
        GLES30.glGenTextures(1, names, 0)
        externalTexture = names[0]
        GLES30.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, externalTexture)
        setTextureParameters(GLES11Ext.GL_TEXTURE_EXTERNAL_OES)

        val st = SurfaceTexture(externalTexture)
        st.setDefaultBufferSize(frameWidth, frameHeight)
        st.setOnFrameAvailableListener {
            framePending.set(true)
            requestRender()
        }
        surfaceTexture = st
        decoderSurface = Surface(st)

        GLES30.glGenFramebuffers(1, names, 0)
        framebuffer = names[0]
        applyVideoSize()

        val gpuName = GLES30.glGetString(GLES30.GL_RENDERER).orEmpty()
        status("GPU: $gpuName · $version. Графический конвейер MEMC подготовлен.")
        decoderSurface?.let(surfaceReady)
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        screenWidth = max(1, width)
        screenHeight = max(1, height)
        GLES30.glViewport(0, 0, screenWidth, screenHeight)
    }

    override fun onDrawFrame(gl: GL10?) {
        if (copyProgram == 0 || outputProgram == 0) {
            GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
            return
        }

        if (framePending.getAndSet(false)) {
            try {
                surfaceTexture?.updateTexImage()
                surfaceTexture?.getTransformMatrix(transform)
                val timestamp = surfaceTexture?.timestamp ?: 0L

                if (!hasFrame) {
                    currentIndex = 0
                    previousIndex = 0
                    hasFrame = true
                    hasPair = false
                } else {
                    val hasCodecTimestamps = timestamp > 0L && lastTimestampNs > 0L
                    val delta = if (hasCodecTimestamps) timestamp - lastTimestampNs else frameIntervalNs
                    val validInterval = !hasCodecTimestamps ||
                        delta in MIN_FRAME_INTERVAL_NS..MAX_FRAME_INTERVAL_NS
                    val discontinuity = !validInterval ||
                        delta > max(frameIntervalNs * 18 / 10, MAX_CONTIGUOUS_GAP_NS)
                    previousIndex = currentIndex
                    currentIndex = 1 - currentIndex
                    hasPair = !discontinuity
                    if (validInterval) frameIntervalNs = delta
                    if (discontinuity) {
                        // Do not estimate motion across seek, long pause, dropped-frame gap or timestamp reset.
                        status("Скачок времени кадра: временно отключаю интерполяцию для защиты от ряби.")
                    }
                }
                lastTimestampNs = timestamp
                arrivalTimeNs = System.nanoTime()
                copyDecoderFrameToTexture(frameTextures[currentIndex])
                if (hasPair) estimateMotion()
            } catch (e: Exception) {
                Log.e(TAG, "Failed to latch decoded frame", e)
                status("Ошибка получения кадра из видеодекодера: ${e.message ?: "unknown"}")
            }
        }

        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
        GLES30.glViewport(0, 0, screenWidth, screenHeight)
        GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
        if (!hasFrame) return

        val level = strength
        val interpolate = level > 0 && hasPair
        val progress = if (interpolate) {
            ((System.nanoTime() - arrivalTimeNs).toDouble() / frameIntervalNs.toDouble())
                .toFloat().coerceIn(0f, 1f)
        } else {
            1f
        }
        drawOutput(interpolate, progress, level)
    }

    fun applyVideoSize() {
        val newWidth = requestedWidth.coerceIn(16, 3840)
        val newHeight = requestedHeight.coerceIn(16, 2160)
        if (newWidth == frameWidth && newHeight == frameHeight && frameTextures[0] != 0) return

        frameWidth = newWidth
        frameHeight = newHeight
        blockSize = if (frameWidth >= 2560 || frameHeight >= 1440) 32 else 16
        motionWidth = (frameWidth + blockSize - 1) / blockSize
        motionHeight = (frameHeight + blockSize - 1) / blockSize
        motionMipLevel = 0
        var mipDimension = max(motionWidth, motionHeight)
        while (mipDimension > 1) {
            mipDimension = max(1, mipDimension / 2)
            motionMipLevel++
        }
        if (surfaceTexture != null) {
            surfaceTexture?.setDefaultBufferSize(frameWidth, frameHeight)
        }

        if (frameTextures[0] != 0) GLES30.glDeleteTextures(2, frameTextures, 0)
        GLES30.glGenTextures(2, frameTextures, 0)
        for (texture in frameTextures) {
            GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, texture)
            setTextureParameters(GLES30.GL_TEXTURE_2D)
            GLES30.glTexImage2D(
                GLES30.GL_TEXTURE_2D, 0, GLES30.GL_RGBA8,
                frameWidth, frameHeight, 0, GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, null
            )
        }

        val oldMotionTextures = intArrayOf(rawMotionTexture, motionTexture).filter { it != 0 }.toIntArray()
        if (oldMotionTextures.isNotEmpty()) GLES30.glDeleteTextures(oldMotionTextures.size, oldMotionTextures, 0)

        val names = IntArray(2)
        GLES30.glGenTextures(2, names, 0)
        rawMotionTexture = names[0]
        motionTexture = names[1]

        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, rawMotionTexture)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR_MIPMAP_LINEAR)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MAG_FILTER, GLES30.GL_NEAREST)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_CLAMP_TO_EDGE)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_T, GLES30.GL_CLAMP_TO_EDGE)
        GLES30.glTexImage2D(
            GLES30.GL_TEXTURE_2D, 0, GLES30.GL_RGBA8,
            motionWidth, motionHeight, 0, GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, null
        )

        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, motionTexture)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_NEAREST)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MAG_FILTER, GLES30.GL_NEAREST)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_CLAMP_TO_EDGE)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_T, GLES30.GL_CLAMP_TO_EDGE)
        GLES30.glTexImage2D(
            GLES30.GL_TEXTURE_2D, 0, GLES30.GL_RGBA8,
            motionWidth, motionHeight, 0, GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, null
        )

        hasFrame = false
        hasPair = false
        lastTimestampNs = 0L
        frameIntervalNs = DEFAULT_FRAME_INTERVAL_NS
        status("Видеорежим: ${frameWidth}×${frameHeight}, блок анализа ${blockSize}×${blockSize}. Ожидаю кадры.")
    }

    fun releaseInputSurface() {
        try {
            surfaceTexture?.setOnFrameAvailableListener(null)
            surfaceTexture?.release()
            decoderSurface?.release()
        } catch (_: Exception) { }
        surfaceTexture = null
        decoderSurface = null
    }

    private fun copyDecoderFrameToTexture(targetTexture: Int) {
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, framebuffer)
        GLES30.glFramebufferTexture2D(
            GLES30.GL_FRAMEBUFFER, GLES30.GL_COLOR_ATTACHMENT0,
            GLES30.GL_TEXTURE_2D, targetTexture, 0
        )
        checkFramebuffer("decoded frame")
        GLES30.glViewport(0, 0, frameWidth, frameHeight)
        GLES30.glUseProgram(copyProgram)
        bindExternalTexture(copyProgram, "uFrame", externalTexture, GLES11Ext.GL_TEXTURE_EXTERNAL_OES, 0)
        GLES30.glUniformMatrix4fv(GLES30.glGetUniformLocation(copyProgram, "uTexMatrix"), 1, false, transform, 0)
        drawQuad(copyProgram)
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
    }

    private fun estimateMotion() {
        // Pass 1: estimate bidirectional motion vectors on the reduced block grid.
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, framebuffer)
        GLES30.glFramebufferTexture2D(
            GLES30.GL_FRAMEBUFFER, GLES30.GL_COLOR_ATTACHMENT0,
            GLES30.GL_TEXTURE_2D, rawMotionTexture, 0
        )
        checkFramebuffer("raw motion field")
        GLES30.glViewport(0, 0, motionWidth, motionHeight)
        GLES30.glUseProgram(motionProgram)
        bind2dTexture(motionProgram, "uPrevious", frameTextures[previousIndex], 0)
        bind2dTexture(motionProgram, "uCurrent", frameTextures[currentIndex], 1)
        GLES30.glUniform2f(GLES30.glGetUniformLocation(motionProgram, "uFrameSize"), frameWidth.toFloat(), frameHeight.toFloat())
        GLES30.glUniform1f(GLES30.glGetUniformLocation(motionProgram, "uBlockSize"), blockSize.toFloat())
        drawQuad(motionProgram)
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, rawMotionTexture)
        GLES30.glGenerateMipmap(GLES30.GL_TEXTURE_2D)

        // Pass 2: smooth neighboring vectors only inside similar luma regions.
        // This happens at the small motion-grid resolution, not per 1080p/4K pixel.
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, framebuffer)
        GLES30.glFramebufferTexture2D(
            GLES30.GL_FRAMEBUFFER, GLES30.GL_COLOR_ATTACHMENT0,
            GLES30.GL_TEXTURE_2D, motionTexture, 0
        )
        checkFramebuffer("smoothed motion field")
        GLES30.glViewport(0, 0, motionWidth, motionHeight)
        GLES30.glUseProgram(smoothProgram)
        bind2dTexture(smoothProgram, "uRawMotion", rawMotionTexture, 0)
        bind2dTexture(smoothProgram, "uCurrent", frameTextures[currentIndex], 1)
        GLES30.glUniform2f(GLES30.glGetUniformLocation(smoothProgram, "uFrameSize"), frameWidth.toFloat(), frameHeight.toFloat())
        GLES30.glUniform2f(GLES30.glGetUniformLocation(smoothProgram, "uMotionSize"), motionWidth.toFloat(), motionHeight.toFloat())
        GLES30.glUniform1f(GLES30.glGetUniformLocation(smoothProgram, "uBlockSize"), blockSize.toFloat())
        drawQuad(smoothProgram)
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
    }

    private fun drawOutput(interpolate: Boolean, progress: Float, level: Int) {
        val aspect = frameWidth.toFloat() / frameHeight.toFloat()
        val screenAspect = screenWidth.toFloat() / screenHeight.toFloat()
        val viewportWidth: Int
        val viewportHeight: Int
        if (aspect > screenAspect) {
            viewportWidth = screenWidth
            viewportHeight = (screenWidth / aspect).toInt().coerceAtLeast(1)
        } else {
            viewportHeight = screenHeight
            viewportWidth = (screenHeight * aspect).toInt().coerceAtLeast(1)
        }
        GLES30.glViewport(
            (screenWidth - viewportWidth) / 2,
            (screenHeight - viewportHeight) / 2,
            viewportWidth, viewportHeight
        )
        GLES30.glUseProgram(outputProgram)
        bind2dTexture(outputProgram, "uPrevious", frameTextures[previousIndex], 0)
        bind2dTexture(outputProgram, "uCurrent", frameTextures[currentIndex], 1)
        bind2dTexture(outputProgram, "uMotion", motionTexture, 2)
        bind2dTexture(outputProgram, "uMotionRaw", rawMotionTexture, 3)
        GLES30.glUniform2f(GLES30.glGetUniformLocation(outputProgram, "uFrameSize"), frameWidth.toFloat(), frameHeight.toFloat())
        GLES30.glUniform2f(GLES30.glGetUniformLocation(outputProgram, "uMotionSize"), motionWidth.toFloat(), motionHeight.toFloat())
        GLES30.glUniform1f(GLES30.glGetUniformLocation(outputProgram, "uBlockSize"), blockSize.toFloat())
        GLES30.glUniform1f(GLES30.glGetUniformLocation(outputProgram, "uProgress"), progress)
        GLES30.glUniform1f(GLES30.glGetUniformLocation(outputProgram, "uStrength"), level / 10f)
        GLES30.glUniform1f(GLES30.glGetUniformLocation(outputProgram, "uMotionMipLevel"), motionMipLevel.toFloat())
        GLES30.glUniform1i(GLES30.glGetUniformLocation(outputProgram, "uMemcEnabled"), if (interpolate) 1 else 0)
        drawQuad(outputProgram)
    }

    private fun checkFramebuffer(label: String) {
        val result = GLES30.glCheckFramebufferStatus(GLES30.GL_FRAMEBUFFER)
        if (result != GLES30.GL_FRAMEBUFFER_COMPLETE) {
            Log.e(TAG, "Framebuffer incomplete ($label): 0x${Integer.toHexString(result)}")
            status("GPU framebuffer error: $label")
        }
    }

    private fun bindExternalTexture(program: Int, name: String, texture: Int, target: Int, unit: Int) {
        GLES30.glActiveTexture(GLES30.GL_TEXTURE0 + unit)
        GLES30.glBindTexture(target, texture)
        GLES30.glUniform1i(GLES30.glGetUniformLocation(program, name), unit)
    }

    private fun bind2dTexture(program: Int, name: String, texture: Int, unit: Int) {
        bindExternalTexture(program, name, texture, GLES30.GL_TEXTURE_2D, unit)
    }

    private fun drawQuad(program: Int) {
        quad.position(0)
        GLES30.glEnableVertexAttribArray(0)
        GLES30.glVertexAttribPointer(0, 2, GLES30.GL_FLOAT, false, 16, quad)
        quad.position(2)
        GLES30.glEnableVertexAttribArray(1)
        GLES30.glVertexAttribPointer(1, 2, GLES30.GL_FLOAT, false, 16, quad)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLE_STRIP, 0, 4)
        GLES30.glDisableVertexAttribArray(0)
        GLES30.glDisableVertexAttribArray(1)
    }

    private fun setTextureParameters(target: Int) {
        GLES30.glTexParameteri(target, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR)
        GLES30.glTexParameteri(target, GLES30.GL_TEXTURE_MAG_FILTER, GLES30.GL_LINEAR)
        GLES30.glTexParameteri(target, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_CLAMP_TO_EDGE)
        GLES30.glTexParameteri(target, GLES30.GL_TEXTURE_WRAP_T, GLES30.GL_CLAMP_TO_EDGE)
    }

    companion object {
        private const val TAG = "MEMC.GL"
        private const val DEFAULT_FRAME_INTERVAL_NS = 41_666_667L
        private const val MIN_FRAME_INTERVAL_NS = 8_000_000L
        private const val MAX_FRAME_INTERVAL_NS = 500_000_000L
        private const val MAX_CONTIGUOUS_GAP_NS = 120_000_000L

        private fun floatBuffer(values: FloatArray): FloatBuffer =
            ByteBuffer.allocateDirect(values.size * 4)
                .order(ByteOrder.nativeOrder())
                .asFloatBuffer()
                .apply { put(values); position(0) }

        private fun compileShader(type: Int, source: String): Int {
            val shader = GLES30.glCreateShader(type)
            GLES30.glShaderSource(shader, source)
            GLES30.glCompileShader(shader)
            val status = IntArray(1)
            GLES30.glGetShaderiv(shader, GLES30.GL_COMPILE_STATUS, status, 0)
            if (status[0] == 0) {
                Log.e(TAG, "Shader compile failed: ${GLES30.glGetShaderInfoLog(shader)}")
                GLES30.glDeleteShader(shader)
                return 0
            }
            return shader
        }

        private fun linkProgram(vertex: String, fragment: String): Int {
            val vs = compileShader(GLES30.GL_VERTEX_SHADER, vertex)
            val fs = compileShader(GLES30.GL_FRAGMENT_SHADER, fragment)
            if (vs == 0 || fs == 0) return 0
            val program = GLES30.glCreateProgram()
            GLES30.glAttachShader(program, vs)
            GLES30.glAttachShader(program, fs)
            GLES30.glBindAttribLocation(program, 0, "aPosition")
            GLES30.glBindAttribLocation(program, 1, "aTexCoord")
            GLES30.glLinkProgram(program)
            GLES30.glDeleteShader(vs)
            GLES30.glDeleteShader(fs)
            val status = IntArray(1)
            GLES30.glGetProgramiv(program, GLES30.GL_LINK_STATUS, status, 0)
            if (status[0] == 0) {
                Log.e(TAG, "Program link failed: ${GLES30.glGetProgramInfoLog(program)}")
                GLES30.glDeleteProgram(program)
                return 0
            }
            return program
        }

        private const val VERTEX_SHADER = """#version 300 es
            layout(location=0) in vec2 aPosition;
            layout(location=1) in vec2 aTexCoord;
            out vec2 vTexCoord;
            void main() {
                gl_Position = vec4(aPosition, 0.0, 1.0);
                vTexCoord = aTexCoord;
            }
        """

        private const val COPY_EXTERNAL_SHADER = """#version 300 es
            #extension GL_OES_EGL_image_external_essl3 : require
            precision highp float;
            uniform samplerExternalOES uFrame;
            uniform mat4 uTexMatrix;
            in vec2 vTexCoord;
            out vec4 outColor;
            void main() {
                vec2 uv = (uTexMatrix * vec4(vTexCoord, 0.0, 1.0)).xy;
                outColor = texture(uFrame, uv);
            }
        """

        private const val MOTION_SHADER = """#version 300 es
            precision highp float;
            uniform sampler2D uPrevious;
            uniform sampler2D uCurrent;
            uniform vec2 uFrameSize;
            uniform float uBlockSize;
            in vec2 vTexCoord;
            out vec4 outColor;

            float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

            void main() {
                vec2 origin = floor(gl_FragCoord.xy) * uBlockSize;
                if (origin.x + uBlockSize > uFrameSize.x || origin.y + uBlockSize > uFrameSize.y) {
                    outColor = vec4(0.5, 0.5, 0.0, 0.0);
                    return;
                }
                float inner = uBlockSize * 0.22;
                float outer = uBlockSize * 0.78;
                vec2 sampleOffsets[4] = vec2[4](
                    vec2(inner, inner), vec2(outer, inner),
                    vec2(inner, outer), vec2(outer, outer)
                );

                float bestCost = 1.0e6;
                float zeroCost = 1.0e6;
                vec2 bestMotion = vec2(0.0);

                // Full integer search over a small local window. The cost is averaged
                // over four spatially separated samples so one noisy pixel cannot
                // dominate an entire motion block.
                for (int dy = -16; dy <= 16; dy += 4) {
                    for (int dx = -16; dx <= 16; dx += 4) {
                        vec2 candidateOffset = vec2(float(dx), float(dy));
                        if (origin.x + sampleOffsets[0].x + candidateOffset.x < 0.0 ||
                            origin.y + sampleOffsets[0].y + candidateOffset.y < 0.0 ||
                            origin.x + sampleOffsets[3].x + candidateOffset.x >= uFrameSize.x ||
                            origin.y + sampleOffsets[3].y + candidateOffset.y >= uFrameSize.y) continue;
                        float cost = 0.0;
                        for (int i = 0; i < 4; ++i) {
                            vec2 p0 = (origin + sampleOffsets[i]) / uFrameSize;
                            vec2 p1 = (origin + sampleOffsets[i] + candidateOffset) / uFrameSize;
                            float a = luma(texture(uPrevious, p0).rgb);
                            float b = luma(texture(uCurrent, p1).rgb);
                            cost += abs(a - b) * 0.25;
                        }
                        if (dx == 0 && dy == 0) zeroCost = cost;
                        if (cost < bestCost) {
                            bestCost = cost;
                            bestMotion = vec2(float(dx), float(dy));
                        }
                    }
                }

                // Refine the coarse match to single-pixel precision.
                vec2 coarseMotion = bestMotion;
                for (int dy = -2; dy <= 2; ++dy) {
                    for (int dx = -2; dx <= 2; ++dx) {
                        vec2 candidateOffset = coarseMotion + vec2(float(dx), float(dy));
                        if (abs(candidateOffset.x) > 16.0 || abs(candidateOffset.y) > 16.0) continue;
                        if (origin.x + sampleOffsets[0].x + candidateOffset.x < 0.0 ||
                            origin.y + sampleOffsets[0].y + candidateOffset.y < 0.0 ||
                            origin.x + sampleOffsets[3].x + candidateOffset.x >= uFrameSize.x ||
                            origin.y + sampleOffsets[3].y + candidateOffset.y >= uFrameSize.y) continue;
                        float cost = 0.0;
                        for (int i = 0; i < 4; ++i) {
                            vec2 p0 = (origin + sampleOffsets[i]) / uFrameSize;
                            vec2 p1 = (origin + sampleOffsets[i] + candidateOffset) / uFrameSize;
                            float a = luma(texture(uPrevious, p0).rgb);
                            float b = luma(texture(uCurrent, p1).rgb);
                            cost += abs(a - b) * 0.25;
                        }
                        if (cost < bestCost) {
                            bestCost = cost;
                            bestMotion = candidateOffset;
                        }
                    }
                }

                // Forward/backward consistency: reject vectors that cannot be
                // tracked back to the original block. This suppresses many
                // occlusion and edge-mismatch ripples.
                float reverseCost = 1.0e6;
                vec2 reverseMotion = -bestMotion;
                vec2 currentOrigin = origin + bestMotion;
                for (int dy = -1; dy <= 1; ++dy) {
                    for (int dx = -1; dx <= 1; ++dx) {
                        vec2 candidate = -bestMotion + vec2(float(dx), float(dy));
                        if (currentOrigin.x + sampleOffsets[0].x + candidate.x < 0.0 ||
                            currentOrigin.y + sampleOffsets[0].y + candidate.y < 0.0 ||
                            currentOrigin.x + sampleOffsets[3].x + candidate.x >= uFrameSize.x ||
                            currentOrigin.y + sampleOffsets[3].y + candidate.y >= uFrameSize.y) continue;
                        float cost = 0.0;
                        for (int i = 0; i < 4; ++i) {
                            vec2 pCurrent = (currentOrigin + sampleOffsets[i]) / uFrameSize;
                            vec2 pPrevious = (currentOrigin + sampleOffsets[i] + candidate) / uFrameSize;
                            float a = luma(texture(uCurrent, pCurrent).rgb);
                            float b = luma(texture(uPrevious, pPrevious).rgb);
                            cost += abs(a - b) * 0.25;
                        }
                        if (cost < reverseCost) {
                            reverseCost = cost;
                            reverseMotion = candidate;
                        }
                    }
                }

                float consistencyError = length(bestMotion + reverseMotion);
                float consistency = 1.0 - smoothstep(0.75, 2.0, consistencyError);
                float photometric = 1.0 - smoothstep(0.035, 0.20, max(bestCost, reverseCost));

                // Non-zero vectors are accepted only when motion matching clearly
                // improves over the no-motion hypothesis. Flat/ambiguous blocks
                // fall back to an unwarped source frame rather than creating ghosts.
                float evidence = length(bestMotion) < 0.5
                    ? 1.0
                    : clamp((zeroCost - bestCost - 0.008) * 18.0, 0.0, 1.0);

                float confidence = photometric * consistency * evidence;
                if (max(bestCost, reverseCost) > 0.20) confidence = 0.0;
                outColor = vec4((bestMotion + vec2(16.0)) / 32.0, confidence, bestCost);
            }
        """

        private const val SMOOTH_MOTION_SHADER = """#version 300 es
            precision highp float;
            uniform sampler2D uRawMotion;
            uniform sampler2D uCurrent;
            uniform vec2 uFrameSize;
            uniform vec2 uMotionSize;
            uniform float uBlockSize;
            in vec2 vTexCoord;
            out vec4 outColor;

            float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

            void main() {
                ivec2 cell = ivec2(gl_FragCoord.xy);
                cell = clamp(cell, ivec2(0), ivec2(uMotionSize) - ivec2(1));
                vec4 own = texelFetch(uRawMotion, cell, 0);
                vec2 ownMotion = own.rg * 32.0 - 16.0;
                vec2 ownCenter = clamp(
                    (vec2(cell) + vec2(0.5)) * uBlockSize / uFrameSize,
                    vec2(0.0), vec2(1.0)
                );
                float ownLuma = luma(texture(uCurrent, ownCenter).rgb);

                vec2 motionSum = ownMotion * own.b * 2.0;
                float weightSum = own.b * 2.0;
                float confidenceSum = own.b * 2.0;

                for (int oy = -1; oy <= 1; ++oy) {
                    for (int ox = -1; ox <= 1; ++ox) {
                        if (ox == 0 && oy == 0) continue;
                        ivec2 neighborCell = clamp(
                            cell + ivec2(ox, oy),
                            ivec2(0), ivec2(uMotionSize) - ivec2(1)
                        );
                        vec4 neighbor = texelFetch(uRawMotion, neighborCell, 0);
                        vec2 neighborCenter = clamp(
                            (vec2(neighborCell) + vec2(0.5)) * uBlockSize / uFrameSize,
                            vec2(0.0), vec2(1.0)
                        );
                        float neighborLuma = luma(texture(uCurrent, neighborCenter).rgb);
                        float edgeWeight = exp(-abs(ownLuma - neighborLuma) * 18.0);
                        float weight = neighbor.b * edgeWeight;
                        motionSum += (neighbor.rg * 32.0 - 16.0) * weight;
                        weightSum += weight;
                        confidenceSum += neighbor.b * edgeWeight;
                    }
                }

                vec2 motion = weightSum > 0.001 ? motionSum / weightSum : ownMotion;
                float confidence = clamp(confidenceSum / 10.0, 0.0, 1.0);
                // Preserve the unsmoothed matching error in alpha for global cut detection.
                outColor = vec4((motion + vec2(16.0)) / 32.0, confidence, own.a);
            }
        """

        private const val OUTPUT_SHADER = """#version 300 es
            precision highp float;
            uniform sampler2D uPrevious;
            uniform sampler2D uCurrent;
            uniform sampler2D uMotion;
            uniform sampler2D uMotionRaw;
            uniform vec2 uFrameSize;
            uniform vec2 uMotionSize;
            uniform float uBlockSize;
            uniform float uProgress;
            uniform float uStrength;
            uniform float uMotionMipLevel;
            uniform int uMemcEnabled;
            in vec2 vTexCoord;
            out vec4 outColor;

            void main() {
                vec4 previous = texture(uPrevious, vTexCoord);
                vec4 current = texture(uCurrent, vTexCoord);
                if (uMemcEnabled == 0) {
                    outColor = current;
                    return;
                }

                ivec2 cell = ivec2(floor(vTexCoord * uFrameSize / uBlockSize));
                cell = clamp(cell, ivec2(0), ivec2(uMotionSize) - ivec2(1));
                vec4 motionData = texelFetch(uMotion, cell, 0);

                vec2 motion = motionData.rg * 32.0 - 16.0;
                float localConfidence = motionData.b;
                vec2 displacement = motion / uFrameSize;

                vec4 motionWarp = mix(
                    texture(uPrevious, vTexCoord - displacement * uProgress),
                    texture(uCurrent, vTexCoord + displacement * (1.0 - uProgress)),
                    uProgress
                );

                // On uncertain vectors, choose the closest original frame.
                // This avoids double contours, shimmering and watery trails.
                vec4 nearestFrame = (uProgress < 0.5) ? previous : current;

                // Average block matching error at the last mip level. A sudden
                // scene change makes most blocks fail simultaneously; don't
                // interpolate across the cut or blend unrelated shots.
                vec4 globalStats = textureLod(uMotionRaw, vec2(0.5), uMotionMipLevel);
                if (globalStats.a > 0.16) {
                    outColor = nearestFrame;
                    return;
                }

                float confidence = smoothstep(0.08, 0.70, localConfidence);
                float warpAmount = confidence * uStrength;
                outColor = mix(nearestFrame, motionWarp, warpAmount);
            }
        """
    }
}
