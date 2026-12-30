package com.yuweinfo.eizhu_mobile

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.view.View
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID

class MainActivity : FlutterActivity() {
    private val exportRequestCode = 27134
    private val pickRequestCode = 27135
    private var exportSource: File? = null
    private var exportResult: MethodChannel.Result? = null
    private var pickResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "eizhu/updates")
            .setMethodCallHandler { call, result ->
                if (call.method != "openDownload") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val url = Uri.parse(call.arguments as? String ?: "")
                if (url.scheme != "https" || url.authority != "github.com" ||
                    url.path?.startsWith("/AfterYuWei/eizhu-mobile/releases/download/") != true
                ) {
                    result.error("url", "Invalid APK download link", null)
                    return@setMethodCallHandler
                }
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, url))
                    result.success(null)
                } catch (_: ActivityNotFoundException) {
                    result.error("browser", "Could not open the download link", null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "eizhu/files")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "export" -> handleExport(call.argument<String>("source"), result)
                    "pick" -> handlePick(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleExport(sourcePath: String?, result: MethodChannel.Result) {
        if (exportResult != null || pickResult != null) {
            result.error("busy", "A file operation is already in progress", null)
            return
        }
        try {
            val source = File(sourcePath ?: "").canonicalFile
            val parentName = source.parentFile?.name ?: ""
            if (!source.isFile || source.parentFile?.parentFile != cacheDir.canonicalFile ||
                (!parentName.startsWith("eizhu-sftp-") && !parentName.startsWith("eizhu-export-"))
            ) {
                result.error("source", "Invalid export source", null)
                return
            }
            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "application/octet-stream"
                putExtra(Intent.EXTRA_TITLE, source.name)
            }
            exportSource = source
            exportResult = result
            startActivityForResult(intent, exportRequestCode)
        } catch (error: Exception) {
            exportSource = null
            exportResult = null
            result.error("export", "Could not open the file picker", null)
        }
    }

    private fun handlePick(result: MethodChannel.Result) {
        if (exportResult != null || pickResult != null) {
            result.error("busy", "A file operation is already in progress", null)
            return
        }
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
            }
            pickResult = result
            startActivityForResult(intent, pickRequestCode)
        } catch (error: Exception) {
            pickResult = null
            result.error("pick", "Could not open the file picker", null)
        }
    }

    @Deprecated("The document picker returns through the activity result callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == pickRequestCode) {
            val result = pickResult ?: return
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                pickResult = null
                result.success(null)
                return
            }
            Thread {
                try {
                    var name = "file"
                    contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                        if (cursor.moveToFirst()) {
                            val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                            if (idx >= 0) {
                                val candidate = cursor.getString(idx)
                                if (!candidate.isNullOrBlank()) name = File(candidate).name
                            }
                        }
                    }
                    val tempDir = File(cacheDir, "eizhu-import-${UUID.randomUUID()}").apply { mkdirs() }
                    val dest = File(tempDir, name)
                    contentResolver.openInputStream(uri)?.use { input ->
                        dest.outputStream().use { output -> input.copyTo(output) }
                    } ?: error("No input stream")
                    runOnUiThread {
                        pickResult = null
                        result.success(mapOf("path" to dest.absolutePath, "name" to name))
                    }
                } catch (error: Exception) {
                    runOnUiThread {
                        pickResult = null
                        result.error("pick", "Could not read selected file", null)
                    }
                }
            }.start()
            return
        }
        if (requestCode != exportRequestCode) return
        val result = exportResult ?: return
        val source = exportSource
        val destination = data?.data
        exportSource = null
        if (resultCode != Activity.RESULT_OK || destination == null || source == null) {
            exportResult = null
            result.success(null)
            return
        }
        Thread {
            try {
                source.inputStream().use { input ->
                    val output = contentResolver.openOutputStream(destination, "w")
                        ?: error("No output stream")
                    output.use { input.copyTo(it) }
                }
                val location = runCatching { DocumentsContract.getDocumentId(destination) }
                    .getOrNull()?.substringAfter(':')?.takeIf { it.contains('/') }
                    ?: "系统文件 / ${source.name}"
                runOnUiThread { exportResult = null; result.success(location) }
            } catch (error: Exception) {
                runCatching { DocumentsContract.deleteDocument(contentResolver, destination) }
                runOnUiThread {
                    exportResult = null
                    result.error("export", "Could not save the file", null)
                }
            }
        }.start()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // 原生开启 edge-to-edge。不用 Flutter 引擎的 SystemUiMode.edgeToEdge：
        // 该模式会在运行时把 statusBarColor 强制清成透明，MIUI 随即给透明
        // 状态栏涂 25% 黑蒙层（真机 Redmi K20 Pro 实测）。
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(false)
        } else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = window.decorView.systemUiVisibility or
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE or
                View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
        }
        window.clearFlags(WindowManager.LayoutParams.FLAG_TRANSLUCENT_STATUS)
        window.statusBarColor = getColor(R.color.status_bar)
        window.navigationBarColor = Color.TRANSPARENT
    }
}
