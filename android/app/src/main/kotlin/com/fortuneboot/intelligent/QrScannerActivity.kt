package com.fortuneboot.intelligent

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RectF
import android.graphics.SurfaceTexture
import android.graphics.drawable.GradientDrawable
import android.hardware.camera2.CameraAccessException
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.Image
import android.media.ImageReader
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.util.Size
import android.util.TypedValue
import android.view.Gravity
import android.view.Surface
import android.view.TextureView
import android.view.View
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.LuminanceSource
import com.google.zxing.MultiFormatReader
import com.google.zxing.NotFoundException
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.RGBLuminanceSource
import com.google.zxing.common.GlobalHistogramBinarizer
import com.google.zxing.common.HybridBinarizer
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.util.EnumMap
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/**
 * 纯 Java ZXing (`com.google.zxing:core:3.5.3`) 离线二维码解码工具（零 GMS 依赖）。
 * 同时支持 Camera2 `YUV_420_888` 亮度平面毫秒级解码与相册选图 `RGBLuminanceSource` 解码（含深色反色二维码兼容）。
 */
object QrZxingDecoder {
    private fun createQrReader(): MultiFormatReader {
        val hints = EnumMap<DecodeHintType, Any>(DecodeHintType::class.java).apply {
            put(DecodeHintType.POSSIBLE_FORMATS, listOf(BarcodeFormat.QR_CODE))
            put(DecodeHintType.CHARACTER_SET, "UTF-8")
            put(DecodeHintType.TRY_HARDER, true)
        }
        return MultiFormatReader().apply { setHints(hints) }
    }

    fun decodeYuvLuminance(
        yData: ByteArray,
        width: Int,
        height: Int,
    ): String? {
        if (width <= 0 || height <= 0 || yData.size < width * height) return null
        val reader = createQrReader()
        val cropSide = (min(width, height) * 0.82f).toInt().coerceAtLeast(120)
        val left = ((width - cropSide) / 2).coerceAtLeast(0)
        val top = ((height - cropSide) / 2).coerceAtLeast(0)
        val croppedSource = PlanarYUVLuminanceSource(
            yData,
            width,
            height,
            left,
            top,
            min(cropSide, width - left),
            min(cropSide, height - top),
            false,
        )
        decodeSourceVariants(reader, croppedSource)?.let { return it }

        val fullSource = PlanarYUVLuminanceSource(
            yData,
            width,
            height,
            0,
            0,
            width,
            height,
            false,
        )
        return decodeSourceVariants(reader, fullSource)
    }

    fun decodeBitmapBytes(bytes: ByteArray): String? {
        if (bytes.isEmpty()) return null
        val boundsOpts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, boundsOpts)
        if (boundsOpts.outWidth <= 0 || boundsOpts.outHeight <= 0) return null

        var sampleSize = 1
        val maxDim = max(boundsOpts.outWidth, boundsOpts.outHeight)
        while (maxDim / sampleSize > 1600) {
            sampleSize *= 2
        }

        val decodeOpts = BitmapFactory.Options().apply {
            inSampleSize = sampleSize
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, decodeOpts) ?: return null
        try {
            val w = bitmap.width
            val h = bitmap.height
            if (w <= 0 || h <= 0) return null
            val pixels = IntArray(w * h)
            bitmap.getPixels(pixels, 0, w, 0, 0, w, h)
            val rgbSource = RGBLuminanceSource(w, h, pixels)
            return decodeSourceVariants(createQrReader(), rgbSource)
        } finally {
            bitmap.recycle()
        }
    }

    private fun decodeSourceVariants(
        reader: MultiFormatReader,
        source: LuminanceSource,
    ): String? {
        tryDecode(reader, BinaryBitmap(HybridBinarizer(source)))?.let { return it }
        tryDecode(reader, BinaryBitmap(GlobalHistogramBinarizer(source)))?.let { return it }
        val inverted = source.invert()
        tryDecode(reader, BinaryBitmap(HybridBinarizer(inverted)))?.let { return it }
        return tryDecode(reader, BinaryBitmap(GlobalHistogramBinarizer(inverted)))
    }

    private fun tryDecode(
        reader: MultiFormatReader,
        binaryBitmap: BinaryBitmap,
    ): String? {
        return try {
            val text = reader.decodeWithState(binaryBitmap)?.text?.trim()
            if (text.isNullOrEmpty()) null else text
        } catch (_: NotFoundException) {
            null
        } catch (_: Exception) {
            null
        } finally {
            reader.reset()
        }
    }
}

/**
 * 原生全屏 Apple HIG 风格内置扫码页面：
 * - 基于系统内置 `Camera2` (`TextureView` 实时预览 + `ImageReader(YUV_420_888)` 直喂 ZXing)；
 * - 支持动态申请相机权限、手电筒开关、圆角取景框、以及 SAF 系统相册选二维码截图（零存储权限）。
 */
class QrScannerActivity : Activity() {
    private lateinit var textureView: TextureView
    private lateinit var torchButton: TextView
    private lateinit var statusHintView: TextView

    private var cameraThread: HandlerThread? = null
    private var cameraHandler: Handler? = null
    private var cameraDevice: CameraDevice? = null
    private var captureSession: CameraCaptureSession? = null
    private var previewRequestBuilder: CaptureRequest.Builder? = null
    private var imageReader: ImageReader? = null

    private var selectedCameraId: String? = null
    private var hasFlashUnit: Boolean = false
    private var torchEnabled: Boolean = false
    private var previewSize: Size = Size(1280, 720)
    private val deliveredResult = AtomicBoolean(false)
    private val decodingFrame = AtomicBoolean(false)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(buildScannerRootLayout())
    }

    override fun onResume() {
        super.onResume()
        startCameraBackgroundThread()
        ensureCameraPermissionAndStart()
    }

    override fun onPause() {
        closeCameraSession()
        stopCameraBackgroundThread()
        super.onPause()
    }

    private fun buildScannerRootLayout(): View {
        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.BLACK)
        }

        textureView = TextureView(this).apply {
            surfaceTextureListener = object : TextureView.SurfaceTextureListener {
                override fun onSurfaceTextureAvailable(
                    surface: SurfaceTexture,
                    width: Int,
                    height: Int,
                ) {
                    configurePreviewTransform(width, height)
                    openCameraIfPermitted()
                }

                override fun onSurfaceTextureSizeChanged(
                    surface: SurfaceTexture,
                    width: Int,
                    height: Int,
                ) {
                    configurePreviewTransform(width, height)
                }

                override fun onSurfaceTextureDestroyed(surface: SurfaceTexture): Boolean = true

                override fun onSurfaceTextureUpdated(surface: SurfaceTexture) = Unit
            }
        }
        root.addView(
            textureView,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            ),
        )

        root.addView(
            AppleRoundedViewfinderOverlay(this),
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            ),
        )

        val topBar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(16), dp(44), dp(16), dp(12))
        }

        val closeBtn = buildPillActionButton("✕ 关闭").apply {
            setOnClickListener { finishCancelled() }
        }
        val spacer = View(this)
        val albumBtn = buildPillActionButton("相册选码").apply {
            setOnClickListener { openSystemAlbumPicker() }
        }

        topBar.addView(
            closeBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                dp(44),
            ),
        )
        topBar.addView(spacer, LinearLayout.LayoutParams(0, 1, 1f))
        topBar.addView(
            albumBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                dp(44),
            ),
        )
        root.addView(
            topBar,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.TOP,
            ),
        )

        val bottomColumn = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(12), dp(24), dp(48))
        }

        statusHintView = TextView(this).apply {
            text = "将好记服务器配对二维码放入框内即可自动识别"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            gravity = Gravity.CENTER
            setPadding(dp(12), dp(8), dp(12), dp(20))
        }
        bottomColumn.addView(statusHintView)

        torchButton = buildPillActionButton("开启手电筒").apply {
            setOnClickListener { toggleTorch() }
        }
        bottomColumn.addView(
            torchButton,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                dp(46),
            ),
        )

        root.addView(
            bottomColumn,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.BOTTOM,
            ),
        )
        return root
    }

    private fun buildPillActionButton(title: String): TextView {
        val bg = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dp(22).toFloat()
            setColor(Color.argb(168, 28, 28, 30))
            setStroke(dp(1), Color.argb(90, 255, 255, 255))
        }
        return TextView(this).apply {
            text = title
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            gravity = Gravity.CENTER
            minWidth = dp(92)
            minimumHeight = dp(44)
            setPadding(dp(18), 0, dp(18), 0)
            background = bg
        }
    }

    private fun ensureCameraPermissionAndStart() {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.CAMERA,
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            if (textureView.isAvailable) {
                openCameraIfPermitted()
            }
        } else {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.CAMERA),
                REQ_CAMERA_PERMISSION,
            )
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQ_CAMERA_PERMISSION) return
        if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            statusHintView.text = "将好记服务器配对二维码放入框内即可自动识别"
            if (textureView.isAvailable) {
                openCameraIfPermitted()
            }
        } else {
            statusHintView.text = "未授予相机权限，可点击右上角「相册选码」识别二维码截图"
        }
    }

    private fun openCameraIfPermitted() {
        if (cameraDevice != null || deliveredResult.get()) return
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        val manager = getSystemService(Context.CAMERA_SERVICE) as? CameraManager ?: return
        try {
            val cameraId = selectBackCameraId(manager)
            if (cameraId == null) {
                statusHintView.text = "未检测到可用摄像头，请点击右上角「相册选码」"
                return
            }
            selectedCameraId = cameraId
            val chars = manager.getCameraCharacteristics(cameraId)
            hasFlashUnit = chars.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
            torchButton.visibility = if (hasFlashUnit) View.VISIBLE else View.GONE

            val map = chars.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
            val yuvSizes = map?.getOutputSizes(android.graphics.ImageFormat.YUV_420_888)
            previewSize = chooseOptimalPreviewSize(yuvSizes)
            runOnUiThread {
                configurePreviewTransform(textureView.width, textureView.height)
            }

            imageReader?.close()
            imageReader = ImageReader.newInstance(
                previewSize.width,
                previewSize.height,
                android.graphics.ImageFormat.YUV_420_888,
                2,
            ).apply {
                setOnImageAvailableListener(
                    { reader -> processFrame(reader.acquireLatestImage()) },
                    cameraHandler,
                )
            }

            manager.openCamera(
                cameraId,
                object : CameraDevice.StateCallback() {
                    override fun onOpened(camera: CameraDevice) {
                        cameraDevice = camera
                        startPreviewCaptureSession(camera)
                    }

                    override fun onDisconnected(camera: CameraDevice) {
                        camera.close()
                        cameraDevice = null
                    }

                    override fun onError(camera: CameraDevice, error: Int) {
                        camera.close()
                        cameraDevice = null
                    }
                },
                cameraHandler,
            )
        } catch (_: SecurityException) {
            finishPermissionDenied()
        } catch (_: CameraAccessException) {
            statusHintView.text = "相机启动失败，请使用右上角「相册选码」"
        }
    }

    private fun startPreviewCaptureSession(camera: CameraDevice) {
        val surfaceTexture = textureView.surfaceTexture ?: return
        val readerSurface = imageReader?.surface ?: return
        surfaceTexture.setDefaultBufferSize(previewSize.width, previewSize.height)
        val previewSurface = Surface(surfaceTexture)

        try {
            val builder = camera.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply {
                addTarget(previewSurface)
                addTarget(readerSurface)
                set(
                    CaptureRequest.CONTROL_AF_MODE,
                    CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE,
                )
                set(
                    CaptureRequest.FLASH_MODE,
                    if (torchEnabled) CaptureRequest.FLASH_MODE_TORCH else CaptureRequest.FLASH_MODE_OFF,
                )
            }
            previewRequestBuilder = builder

            @Suppress("DEPRECATION")
            camera.createCaptureSession(
                listOf(previewSurface, readerSurface),
                object : CameraCaptureSession.StateCallback() {
                    override fun onConfigured(session: CameraCaptureSession) {
                        if (cameraDevice == null) return
                        captureSession = session
                        try {
                            session.setRepeatingRequest(builder.build(), null, cameraHandler)
                        } catch (_: CameraAccessException) {
                        }
                    }

                    override fun onConfigureFailed(session: CameraCaptureSession) = Unit
                },
                cameraHandler,
            )
        } catch (_: CameraAccessException) {
        }
    }

    private fun processFrame(image: Image?) {
        if (image == null) return
        if (deliveredResult.get() || !decodingFrame.compareAndSet(false, true)) {
            image.close()
            return
        }
        try {
            val plane = image.planes.firstOrNull() ?: return
            val buffer = plane.buffer
            val rowStride = plane.rowStride
            val width = image.width
            val height = image.height
            val yBytes = ByteArray(width * height)
            if (rowStride == width) {
                buffer.get(yBytes, 0, min(buffer.remaining(), yBytes.size))
            } else {
                val rowTemp = ByteArray(rowStride)
                for (row in 0 until height) {
                    val toRead = if (row == height - 1) min(width, buffer.remaining()) else min(rowStride, buffer.remaining())
                    if (toRead <= 0) break
                    buffer.get(rowTemp, 0, toRead)
                    System.arraycopy(rowTemp, 0, yBytes, row * width, min(width, toRead))
                }
            }
            val decoded = QrZxingDecoder.decodeYuvLuminance(yBytes, width, height)
            if (!decoded.isNullOrEmpty() && deliveredResult.compareAndSet(false, true)) {
                runOnUiThread { finishDecoded(decoded) }
            }
        } catch (_: Exception) {
        } finally {
            image.close()
            decodingFrame.set(false)
        }
    }

    private fun toggleTorch() {
        if (!hasFlashUnit) return
        val session = captureSession ?: return
        val builder = previewRequestBuilder ?: return
        torchEnabled = !torchEnabled
        torchButton.text = if (torchEnabled) "关闭手电筒" else "开启手电筒"
        try {
            builder.set(
                CaptureRequest.FLASH_MODE,
                if (torchEnabled) CaptureRequest.FLASH_MODE_TORCH else CaptureRequest.FLASH_MODE_OFF,
            )
            session.setRepeatingRequest(builder.build(), null, cameraHandler)
        } catch (_: CameraAccessException) {
        }
    }

    private fun openSystemAlbumPicker() {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/*"
        }
        try {
            startActivityForResult(intent, REQ_PICK_ALBUM_IMAGE)
        } catch (_: Exception) {
            val fallback = Intent(Intent.ACTION_GET_CONTENT).apply { type = "image/*" }
            startActivityForResult(fallback, REQ_PICK_ALBUM_IMAGE)
        }
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQ_PICK_ALBUM_IMAGE || resultCode != RESULT_OK) return
        val uri: Uri = data?.data ?: return
        Thread {
            val bytes = readUriBytes(uri)
            val decoded = if (bytes != null) QrZxingDecoder.decodeBitmapBytes(bytes) else null
            runOnUiThread {
                if (!decoded.isNullOrEmpty()) {
                    if (deliveredResult.compareAndSet(false, true)) {
                        finishDecoded(decoded)
                    }
                } else {
                    statusHintView.text = "所选图片中未识别到有效二维码，请重试或对准二维码扫描"
                }
            }
        }.start()
    }

    private fun readUriBytes(uri: Uri): ByteArray? {
        return try {
            contentResolver.openInputStream(uri)?.use { input: InputStream ->
                val out = ByteArrayOutputStream()
                val buf = ByteArray(8192)
                while (true) {
                    val read = input.read(buf)
                    if (read <= 0) break
                    out.write(buf, 0, read)
                }
                out.toByteArray()
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun selectBackCameraId(manager: CameraManager): String? {
        var fallbackId: String? = null
        for (id in manager.cameraIdList) {
            if (fallbackId == null) fallbackId = id
            val chars = manager.getCameraCharacteristics(id)
            if (chars.get(CameraCharacteristics.LENS_FACING) ==
                CameraCharacteristics.LENS_FACING_BACK
            ) {
                return id
            }
        }
        return fallbackId
    }

    private fun chooseOptimalPreviewSize(choices: Array<Size>?): Size {
        if (choices.isNullOrEmpty()) return Size(1280, 720)
        return choices
            .filter { it.width in 640..1920 && it.height in 480..1440 }
            .minByOrNull { abs(it.width - 1280) + abs(it.height - 720) }
            ?: choices.first()
    }

    private fun configurePreviewTransform(viewWidth: Int, viewHeight: Int) {
        if (viewWidth <= 0 || viewHeight <= 0) return
        val matrix = Matrix()
        val bufferW = previewSize.height.toFloat()
        val bufferH = previewSize.width.toFloat()
        val scale = max(viewWidth / bufferW, viewHeight / bufferH)
        val scaledW = bufferW * scale
        val scaledH = bufferH * scale
        matrix.setScale(scaledW / viewWidth, scaledH / viewHeight, viewWidth / 2f, viewHeight / 2f)
        textureView.setTransform(matrix)
    }

    private fun closeCameraSession() {
        try {
            captureSession?.close()
        } catch (_: Exception) {
        }
        captureSession = null
        try {
            cameraDevice?.close()
        } catch (_: Exception) {
        }
        cameraDevice = null
        try {
            imageReader?.close()
        } catch (_: Exception) {
        }
        imageReader = null
    }

    private fun startCameraBackgroundThread() {
        if (cameraThread != null) return
        val thread = HandlerThread("FortuneQrCamera2").apply { start() }
        cameraThread = thread
        cameraHandler = Handler(thread.looper)
    }

    private fun stopCameraBackgroundThread() {
        cameraThread?.quitSafely()
        try {
            cameraThread?.join(300)
        } catch (_: InterruptedException) {
        }
        cameraThread = null
        cameraHandler = null
    }

    private fun finishDecoded(rawValue: String) {
        val out = Intent().putExtra(EXTRA_QR_RAW_VALUE, rawValue)
        setResult(RESULT_OK, out)
        finish()
    }

    private fun finishPermissionDenied() {
        val out = Intent().putExtra(EXTRA_PERMISSION_DENIED, true)
        setResult(RESULT_CANCELED, out)
        finish()
    }

    private fun finishCancelled() {
        val denied = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.CAMERA,
        ) != PackageManager.PERMISSION_GRANTED
        val out = Intent().putExtra(EXTRA_PERMISSION_DENIED, denied)
        setResult(RESULT_CANCELED, out)
        finish()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        finishCancelled()
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics,
        ).toInt()

    /**
     * Apple HIG 风格圆角镂空取景框遮罩层。
     */
    private inner class AppleRoundedViewfinderOverlay(context: Context) : View(context) {
        private val maskPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(148, 0, 0, 0)
        }
        private val clearPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            xfermode = PorterDuffXfermode(PorterDuff.Mode.CLEAR)
        }
        private val framePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = dp(2).toFloat()
            color = Color.argb(220, 255, 255, 255)
        }
        private val accentPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = dp(4).toFloat()
            strokeCap = Paint.Cap.ROUND
            color = Color.rgb(10, 132, 255)
        }
        private val boxRect = RectF()

        init {
            setLayerType(LAYER_TYPE_HARDWARE, null)
        }

        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            val boxSide = min(width, height) * 0.66f
            val left = (width - boxSide) / 2f
            val top = (height - boxSide) * 0.44f
            boxRect.set(left, top, left + boxSide, top + boxSide)
            val radius = dp(24).toFloat()

            canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), maskPaint)
            canvas.drawRoundRect(boxRect, radius, radius, clearPaint)
            canvas.drawRoundRect(boxRect, radius, radius, framePaint)

            val cornerLen = dp(26).toFloat()
            canvas.drawLine(boxRect.left, boxRect.top + radius, boxRect.left, boxRect.top + radius + cornerLen, accentPaint)
            canvas.drawLine(boxRect.left + radius, boxRect.top, boxRect.left + radius + cornerLen, boxRect.top, accentPaint)

            canvas.drawLine(boxRect.right, boxRect.top + radius, boxRect.right, boxRect.top + radius + cornerLen, accentPaint)
            canvas.drawLine(boxRect.right - radius, boxRect.top, boxRect.right - radius - cornerLen, boxRect.top, accentPaint)

            canvas.drawLine(boxRect.left, boxRect.bottom - radius, boxRect.left, boxRect.bottom - radius - cornerLen, accentPaint)
            canvas.drawLine(boxRect.left + radius, boxRect.bottom, boxRect.left + radius + cornerLen, boxRect.bottom, accentPaint)

            canvas.drawLine(boxRect.right, boxRect.bottom - radius, boxRect.right, boxRect.bottom - radius - cornerLen, accentPaint)
            canvas.drawLine(boxRect.right - radius, boxRect.bottom, boxRect.right - radius - cornerLen, boxRect.bottom, accentPaint)
        }
    }

    companion object {
        const val EXTRA_QR_RAW_VALUE = "extra_qr_raw_value"
        const val EXTRA_PERMISSION_DENIED = "extra_permission_denied"
        private const val REQ_CAMERA_PERMISSION = 4101
        private const val REQ_PICK_ALBUM_IMAGE = 4102
    }
}
