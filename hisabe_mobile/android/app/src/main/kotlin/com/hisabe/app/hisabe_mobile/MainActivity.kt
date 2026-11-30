package com.hisabe.app.hisabe_mobile

import android.Manifest
import android.content.pm.PackageManager
import android.net.Uri
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val PERMISSION_CHANNEL = "com.hisabe.app/sms_permission"
    private val SMS_STREAM_CHANNEL = "com.hisabe.app/sms_stream"
    private val SMS_PERMISSION_REQUEST_CODE = 4401

    private var permissionResultCallback: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // 1. Permission MethodChannel (Permission-based Scan & Incoming Real-time detection)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERMISSION_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkPermission" -> {
                    val hasRead = ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED
                    val hasReceive = ContextCompat.checkSelfPermission(this, Manifest.permission.RECEIVE_SMS) == PackageManager.PERMISSION_GRANTED
                    result.success(hasRead || hasReceive)
                }
                "requestPermission" -> {
                    val hasRead = ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED
                    val hasReceive = ContextCompat.checkSelfPermission(this, Manifest.permission.RECEIVE_SMS) == PackageManager.PERMISSION_GRANTED
                    if (hasRead && hasReceive) {
                        result.success(true)
                    } else {
                        permissionResultCallback = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.READ_SMS, Manifest.permission.RECEIVE_SMS),
                            SMS_PERMISSION_REQUEST_CODE
                        )
                    }
                }
                "scanInbox" -> {
                    val hasRead = ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED
                    if (!hasRead) {
                        result.error("PERMISSION_DENIED", "SMS read permission not granted.", null)
                        return@setMethodCallHandler
                    }

                    val senderFilter = call.argument<String>("senderFilter")
                    val startTimeMs = (call.argument<Any>("startTimeMs") as? Number)?.toLong() ?: 0L

                    Thread {
                        val messages = mutableListOf<Map<String, Any>>()
                        try {
                            val projection = arrayOf("_id", "address", "body", "date")
                            val urisToTry = listOf(
                                Uri.parse("content://sms"),
                                Uri.parse("content://sms/inbox")
                            )

                            var foundAny = false
                            for (uri in urisToTry) {
                                if (foundAny) break
                                val selection = if (uri.toString().endsWith("/inbox")) {
                                    if (startTimeMs > 0) "date >= ?" else null
                                } else {
                                    if (startTimeMs > 0) "type = 1 AND date >= ?" else "type = 1"
                                }
                                val selectionArgs = if (startTimeMs > 0) arrayOf(startTimeMs.toString()) else null
                                val sortOrder = "date DESC"

                                val cursor = contentResolver.query(uri, projection, selection, selectionArgs, sortOrder)
                                cursor?.use {
                                    val addressIdx = it.getColumnIndex("address")
                                    val bodyIdx = it.getColumnIndex("body")
                                    val dateIdx = it.getColumnIndex("date")
                                    if (addressIdx < 0 || bodyIdx < 0 || dateIdx < 0) return@use

                                    while (it.moveToNext()) {
                                        val address = it.getString(addressIdx) ?: continue
                                        val body = it.getString(bodyIdx) ?: continue
                                        val date = it.getLong(dateIdx)

                                        // Privacy Filter: Only inspect messages from supported bank senders or verified bank bodies
                                        if (BankSmsReceiver.isSupportedSender(address, body)) {
                                            if (BankSmsReceiver.matchesBankFilter(address, body, senderFilter)) {
                                                messages.add(
                                                    mapOf(
                                                        "sender" to address,
                                                        "message" to body,
                                                        "timestamp" to date
                                                    )
                                                )
                                            }
                                        }
                                    }
                                    if (messages.isNotEmpty()) {
                                        foundAny = true
                                    }
                                }
                            }

                            runOnUiThread {
                                result.success(messages)
                            }
                        } catch (e: Exception) {
                            runOnUiThread {
                                result.error("SCAN_ERROR", "Failed to scan SMS: ${e.message}", null)
                            }
                        }
                    }.start()
                }
                else -> result.notImplemented()
            }
        }

        // 2. Real-time Incoming SMS EventChannel
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, SMS_STREAM_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    BankSmsReceiver.smsListener = { sender, message, timestamp ->
                        val payload = mapOf(
                            "sender" to sender,
                            "message" to message,
                            "timestamp" to timestamp
                        )
                        runOnUiThread {
                            events?.success(payload)
                        }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    BankSmsReceiver.smsListener = null
                }
            }
        )
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == SMS_PERMISSION_REQUEST_CODE) {
            val allGranted = grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            permissionResultCallback?.success(allGranted)
            permissionResultCallback = null
        }
    }
}
