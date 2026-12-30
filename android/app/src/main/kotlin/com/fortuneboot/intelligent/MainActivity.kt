package com.fortuneboot.intelligent

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.fingerprint.FingerprintManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.provider.Settings
import android.view.WindowManager
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    private var pending: MethodChannel.Result? = null
    private var fingerprintCancel: CancellationSignal? = null
    private var pendingQrScanResult: MethodChannel.Result? = null
    private var pendingMediaPickerResult: MethodChannel.Result? = null
    private var pendingMediaPickerMaxCount: Int = 1
    private var pendingInstallApkPath: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // 默认开启截屏保护；Dart 侧偏好加载后可能再调整为允许截屏。
        setScreenCaptureAllowed(false)
    }

    override fun onResume() {
        super.onResume()
        // 【UI-P12】用户在系统设置开启「允许安装未知应用」后返回 App 时，自动续接拉起系统安装器完成无缝升级。
        val deferredApkPath = pendingInstallApkPath
        if (!deferredApkPath.isNullOrEmpty() && canRequestApkInstalls()) {
            pendingInstallApkPath = null
            resolveVerifiedCachedApk(deferredApkPath)?.let { apkFile ->
                launchSystemPackageInstaller(apkFile)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "availability" -> result.success(availability())
                "authenticate" -> authenticate(call, result)
                "cancel" -> {
                    finishAuth(false)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCREEN_CAPTURE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method != SET_SCREEN_CAPTURE_ALLOWED) {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val allowed = call.argument<Boolean>("allowed")
            if (allowed == null) {
                result.error("invalid_argument", "Missing allowed value", null)
                return@setMethodCallHandler
            }

            try {
                setScreenCaptureAllowed(allowed)
                result.success(null)
            } catch (exception: RuntimeException) {
                result.error(
                    "screen_capture_protection_failed",
                    exception.message,
                    null,
                )
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            QR_SCANNER_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "scanQrFromCamera" -> launchNativeQrScanner(result)
                "decodeQrFromImageBytes" -> decodeQrImageBytes(call, result)
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MEDIA_PICKER_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickImageFromGallery" -> {
                    val maxImages = (call.argument<Int>("maxImages") ?: 1).coerceIn(1, 10)
                    launchNativeGalleryImagePicker(maxImages, result)
                }
                "pickDocumentFile" -> {
                    val maxFiles = (call.argument<Int>("maxFiles") ?: 10).coerceIn(1, 10)
                    launchNativeDocumentPicker(maxFiles, result)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            APP_UPDATER_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getApkDownloadCachePath" -> {
                    val rawName = call.argument<String>("fileName").orEmpty()
                    result.success(resolveApkDownloadCachePath(rawName))
                }
                "installAndroidApk" -> {
                    val rawPath = call.argument<String>("apkFilePath").orEmpty()
                    result.success(handleInstallAndroidApk(rawPath))
                }
                "openExternalStoreOrUrl" -> {
                    val rawUrl = call.argument<String>("url").orEmpty()
                    result.success(handleOpenExternalHttpsUrl(rawUrl))
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun resolveApkDownloadCachePath(rawFileName: String): String {
        val cleaned = rawFileName
            .trim()
            .replace(Regex("[/\\\\]+"), "_")
            .replace("..", "_")
            .replace(Regex("[^a-zA-Z0-9._-]"), "_")
        val safeName = when {
            cleaned.isEmpty() || cleaned == ".apk" -> "fortuneboot-update.apk"
            cleaned.lowercase().endsWith(".apk") -> cleaned
            else -> "$cleaned.apk"
        }
        val updatesDir = File(cacheDir, ApkUpdateFileProvider.UPDATES_DIR_NAME)
        if (!updatesDir.exists()) {
            updatesDir.mkdirs()
        }
        return File(updatesDir, safeName).absolutePath
    }

    private fun canRequestApkInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun resolveVerifiedCachedApk(rawApkPath: String): File? {
        val trimmed = rawApkPath.trim()
        if (trimmed.isEmpty() || !trimmed.lowercase().endsWith(".apk")) {
            return null
        }
        return try {
            val updatesRoot = File(cacheDir, ApkUpdateFileProvider.UPDATES_DIR_NAME).canonicalFile
            val candidate = File(trimmed).canonicalFile
            val allowedPrefix = updatesRoot.path + File.separator
            if (candidate.path.startsWith(allowedPrefix) && candidate.isFile && candidate.length() > 0L) {
                candidate
            } else {
                null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun handleInstallAndroidApk(rawApkPath: String): Boolean {
        val targetApk = resolveVerifiedCachedApk(rawApkPath) ?: return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
            pendingInstallApkPath = targetApk.absolutePath
            return try {
                val settingsIntent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName"),
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(settingsIntent)
                true
            } catch (_: Exception) {
                pendingInstallApkPath = null
                false
            }
        }
        pendingInstallApkPath = null
        return launchSystemPackageInstaller(targetApk)
    }

    private fun launchSystemPackageInstaller(apkFile: File): Boolean {
        return try {
            val contentUri = ApkUpdateFileProvider.buildUriForApk(this, apkFile)
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, ApkUpdateFileProvider.APK_MIME_TYPE)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(installIntent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun handleOpenExternalHttpsUrl(rawUrl: String): Boolean {
        val trimmed = rawUrl.trim()
        if (trimmed.isEmpty()) {
            return false
        }
        return try {
            val uri = Uri.parse(trimmed)
            val scheme = uri.scheme?.lowercase().orEmpty()
            if (scheme != "https" || uri.host.isNullOrBlank()) {
                return false
            }
            val viewIntent = Intent(Intent.ACTION_VIEW, uri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(viewIntent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun launchNativeQrScanner(result: MethodChannel.Result) {
        pendingQrScanResult?.success(mapOf("cancelled" to true))
        pendingQrScanResult = result
        val intent = Intent(this, QrScannerActivity::class.java)
        @Suppress("DEPRECATION")
        startActivityForResult(intent, REQ_NATIVE_QR_SCANNER)
    }

    private fun decodeQrImageBytes(call: MethodCall, result: MethodChannel.Result) {
        val bytes = call.argument<ByteArray>("bytes")
        if (bytes == null || bytes.isEmpty()) {
            result.success(mapOf("noQrFound" to true))
            return
        }
        Thread {
            val decoded = QrZxingDecoder.decodeBitmapBytes(bytes)
            runOnUiThread {
                if (!decoded.isNullOrEmpty()) {
                    result.success(mapOf("rawValue" to decoded))
                } else {
                    result.success(mapOf("noQrFound" to true))
                }
            }
        }.start()
    }

    private fun launchNativeGalleryImagePicker(maxImages: Int, result: MethodChannel.Result) {
        pendingMediaPickerResult?.success(emptyList<Map<String, Any>>())
        pendingMediaPickerResult = result
        pendingMediaPickerMaxCount = maxImages

        val pickIntent = Intent(Intent.ACTION_PICK, MediaStore.Images.Media.EXTERNAL_CONTENT_URI).apply {
            type = "image/*"
            if (maxImages > 1) {
                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            }
        }
        val targetIntent = if (pickIntent.resolveActivity(packageManager) != null) {
            pickIntent
        } else {
            Intent(Intent.ACTION_GET_CONTENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "image/*"
                if (maxImages > 1) {
                    putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                }
            }
        }
        @Suppress("DEPRECATION")
        startActivityForResult(targetIntent, REQ_NATIVE_MEDIA_PICKER)
    }

    private fun launchNativeDocumentPicker(maxFiles: Int, result: MethodChannel.Result) {
        pendingMediaPickerResult?.success(emptyList<Map<String, Any>>())
        pendingMediaPickerResult = result
        pendingMediaPickerMaxCount = maxFiles

        val docIntent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            if (maxFiles > 1) {
                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            }
        }
        @Suppress("DEPRECATION")
        startActivityForResult(docIntent, REQ_NATIVE_MEDIA_PICKER)
    }

    private fun handleMediaPickerActivityResult(resultCode: Int, data: Intent?) {
        val reply = pendingMediaPickerResult ?: return
        pendingMediaPickerResult = null
        val maxCount = pendingMediaPickerMaxCount

        if (resultCode != Activity.RESULT_OK || data == null) {
            reply.success(emptyList<Map<String, Any>>())
            return
        }

        val uris = mutableListOf<Uri>()
        val clip = data.clipData
        if (clip != null) {
            for (i in 0 until clip.itemCount) {
                clip.getItemAt(i)?.uri?.let { uris.add(it) }
                if (uris.size >= maxCount) break
            }
        } else {
            data.data?.let { uris.add(it) }
        }

        if (uris.isEmpty()) {
            reply.success(emptyList<Map<String, Any>>())
            return
        }

        Thread {
            val items = mutableListOf<Map<String, Any>>()
            for (uri in uris.take(maxCount)) {
                try {
                    val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                    if (bytes == null || bytes.isEmpty()) continue
                    val mime = contentResolver.getType(uri) ?: "application/octet-stream"
                    val displayName = queryDisplayName(uri) ?: defaultFileNameForMime(mime)
                    items.add(
                        mapOf(
                            "fileName" to displayName,
                            "sizeBytes" to bytes.size,
                            "bytes" to bytes,
                            "mimeType" to mime,
                        ),
                    )
                } catch (_: Exception) {
                }
            }
            runOnUiThread {
                reply.success(items)
            }
        }.start()
    }

    private fun queryDisplayName(uri: Uri): String? {
        return try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) cursor.getString(idx)?.trim()?.takeIf { it.isNotEmpty() } else null
                } else {
                    null
                }
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun defaultFileNameForMime(mime: String): String {
        val ext = when (mime.lowercase()) {
            "image/png" -> "png"
            "image/gif" -> "gif"
            "image/webp" -> "webp"
            "application/pdf" -> "pdf"
            else -> "jpg"
        }
        return "picked_${System.currentTimeMillis()}.$ext"
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_NATIVE_MEDIA_PICKER) {
            handleMediaPickerActivityResult(resultCode, data)
            return
        }
        if (requestCode != REQ_NATIVE_QR_SCANNER) return
        val reply = pendingQrScanResult ?: return
        pendingQrScanResult = null

        if (resultCode == Activity.RESULT_OK) {
            val rawValue = data?.getStringExtra(QrScannerActivity.EXTRA_QR_RAW_VALUE)?.trim()
            if (!rawValue.isNullOrEmpty()) {
                reply.success(mapOf("rawValue" to rawValue))
                return
            }
        }
        val permissionDenied =
            data?.getBooleanExtra(QrScannerActivity.EXTRA_PERMISSION_DENIED, false) == true
        if (permissionDenied) {
            reply.success(mapOf("permissionDenied" to true))
        } else {
            reply.success(mapOf("cancelled" to true))
        }
    }

    private fun availability(): Map<String, Boolean> {
        val pm = packageManager
        val biometric = BiometricManager.from(this)
        val strongOk =
            biometric.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG) ==
                BiometricManager.BIOMETRIC_SUCCESS
        val weakOk =
            biometric.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK) ==
                BiometricManager.BIOMETRIC_SUCCESS
        return mapOf(
            "face" to (pm.hasSystemFeature(PackageManager.FEATURE_FACE) || weakOk),
            "fingerprint" to (hasEnrolledFingerprint() || strongOk),
            "strong" to strongOk,
            "weak" to weakOk,
        )
    }

    private fun authenticate(call: MethodCall, result: MethodChannel.Result) {
        val method = call.argument<String>("method").orEmpty()
        val reason = call.argument<String>("reason").orEmpty()
        if (method == "fingerprint") {
            authenticateFingerprint(result)
            return
        }
        authenticateFace(reason, result)
    }

    @Suppress("DEPRECATION")
    private fun hasEnrolledFingerprint(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val manager = getSystemService(FingerprintManager::class.java) ?: return false
        return manager.isHardwareDetected && manager.hasEnrolledFingerprints()
    }

    @Suppress("DEPRECATION")
    private fun authenticateFingerprint(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || !hasEnrolledFingerprint()) {
            result.success(false)
            return
        }
        val manager = getSystemService(FingerprintManager::class.java)
        if (manager == null) {
            result.success(false)
            return
        }
        finishAuth(false)
        pending = result
        val cancel = CancellationSignal()
        fingerprintCancel = cancel
        manager.authenticate(
            null,
            cancel,
            0,
            object : FingerprintManager.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(
                    authResult: FingerprintManager.AuthenticationResult?,
                ) {
                    runOnUiThread { finishAuth(true) }
                }

                override fun onAuthenticationError(
                    errorCode: Int,
                    errString: CharSequence?,
                ) {
                    runOnUiThread { finishAuth(false) }
                }
            },
            Handler(Looper.getMainLooper()),
        )
    }

    private fun authenticateFace(reason: String, result: MethodChannel.Result) {
        val authenticators = BiometricManager.Authenticators.BIOMETRIC_WEAK
        val can = BiometricManager.from(this).canAuthenticate(authenticators)
        if (can != BiometricManager.BIOMETRIC_SUCCESS) {
            result.success(false)
            return
        }
        finishAuth(false)
        pending = result
        val prompt =
            BiometricPrompt(
                this,
                ContextCompat.getMainExecutor(this),
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        authResult: BiometricPrompt.AuthenticationResult,
                    ) {
                        finishAuth(true)
                    }

                    override fun onAuthenticationError(
                        errorCode: Int,
                        errString: CharSequence,
                    ) {
                        finishAuth(false)
                    }
                },
            )
        val info =
            BiometricPrompt.PromptInfo.Builder()
                .setTitle("面容解锁")
                .setSubtitle(reason)
                .setAllowedAuthenticators(authenticators)
                .setNegativeButtonText("取消")
                .setConfirmationRequired(false)
                .build()
        prompt.authenticate(info)
    }

    private fun finishAuth(ok: Boolean) {
        val reply = pending
        pending = null
        val cancel = fingerprintCancel
        fingerprintCancel = null
        if (cancel != null && !cancel.isCanceled) {
            cancel.cancel()
        }
        reply?.success(ok)
    }

    companion object {
        private const val CHANNEL = "fortuneboot/app_lock"
        private const val SCREEN_CAPTURE_CHANNEL =
            "fortuneboot/screen_capture_protection"
        private const val SET_SCREEN_CAPTURE_ALLOWED =
            "setScreenCaptureAllowed"
        private const val QR_SCANNER_CHANNEL = "com.fortuneboot/qr_scanner"
        private const val REQ_NATIVE_QR_SCANNER = 4100
        private const val MEDIA_PICKER_CHANNEL = "com.fortuneboot/media_picker"
        private const val REQ_NATIVE_MEDIA_PICKER = 4101
        private const val APP_UPDATER_CHANNEL = "com.fortuneboot/app_updater"
    }

    private fun setScreenCaptureAllowed(allowed: Boolean) {
        if (allowed) {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}
