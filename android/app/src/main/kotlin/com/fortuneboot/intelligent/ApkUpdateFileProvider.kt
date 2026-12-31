package com.fortuneboot.intelligent

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import java.io.File
import java.io.FileNotFoundException

/**
 * 【工程约束 / 防误报】UI-P12 零外部依赖只读 APK 安装包共享 Provider：
 * 严格限定仅暴露应用私有缓存目录 `cacheDir/updates/<name>.apk`，以 `MODE_READ_ONLY` 向系统安装器授权，
 * 避免引入额外 Gradle AndroidX 依赖且杜绝任何目录穿越或写入风险。
 */
class ApkUpdateFileProvider : ContentProvider() {
    override fun onCreate(): Boolean = true

    override fun getType(uri: Uri): String = APK_MIME_TYPE

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?,
    ): Cursor {
        val target = resolveVerifiedApkFile(uri)
        val cols = projection ?: arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE)
        val names = ArrayList<String>(cols.size)
        val values = ArrayList<Any?>(cols.size)
        for (col in cols) {
            when (col) {
                OpenableColumns.DISPLAY_NAME -> {
                    names.add(OpenableColumns.DISPLAY_NAME)
                    values.add(target.name)
                }
                OpenableColumns.SIZE -> {
                    names.add(OpenableColumns.SIZE)
                    values.add(target.length())
                }
            }
        }
        return MatrixCursor(names.toTypedArray(), 1).apply {
            addRow(values.toTypedArray())
        }
    }

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        if (mode != "r") {
            throw SecurityException("ApkUpdateFileProvider is strictly read-only")
        }
        val target = resolveVerifiedApkFile(uri)
        return ParcelFileDescriptor.open(target, ParcelFileDescriptor.MODE_READ_ONLY)
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri? =
        throw UnsupportedOperationException("Read-only provider")

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int =
        throw UnsupportedOperationException("Read-only provider")

    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selectionArgs: Array<out String>?,
    ): Int = throw UnsupportedOperationException("Read-only provider")

    private fun resolveVerifiedApkFile(uri: Uri): File {
        val ctx = context ?: throw FileNotFoundException("Provider context unavailable")
        val fileName = uri.lastPathSegment?.trim().orEmpty()
        if (fileName.isEmpty() || !fileName.lowercase().endsWith(".apk")) {
            throw SecurityException("Only .apk files under cacheDir/updates are permitted")
        }
        val updatesRoot = File(ctx.cacheDir, UPDATES_DIR_NAME).canonicalFile
        val candidate = File(updatesRoot, fileName).canonicalFile
        val rootPrefix = updatesRoot.path + File.separator
        if (!candidate.path.startsWith(rootPrefix) || !candidate.isFile) {
            throw FileNotFoundException("APK update artifact not found")
        }
        return candidate
    }

    companion object {
        const val UPDATES_DIR_NAME = "updates"
        const val APK_MIME_TYPE = "application/vnd.android.package-archive"

        fun authorityFor(context: Context): String =
            "${context.packageName}.apk_update_provider"

        fun buildUriForApk(context: Context, apkFile: File): Uri =
            Uri.Builder()
                .scheme("content")
                .authority(authorityFor(context))
                .appendPath(apkFile.name)
                .build()
    }
}
