package com.drdwarfstudios.swaransh_academy

import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.DocumentsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            FILE_MANAGER_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method != "openDownloads") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val downloadsUri = DocumentsContract.buildDocumentUri(
                EXTERNAL_STORAGE_PROVIDER,
                "primary:Download",
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(downloadsUri, "vnd.android.document/directory")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            try {
                startActivity(intent)
                result.success(true)
            } catch (_: ActivityNotFoundException) {
                result.success(false)
            }
        }
    }

    private companion object {
        const val FILE_MANAGER_CHANNEL =
            "com.drdwarfstudios.swaransh_academy/file_manager"
        const val EXTERNAL_STORAGE_PROVIDER =
            "com.android.externalstorage.documents"
    }
}
