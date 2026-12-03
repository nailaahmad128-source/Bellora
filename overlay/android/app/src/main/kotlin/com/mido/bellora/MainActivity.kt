package com.mido.bellora

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.database.Cursor
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val RC_PICK = 7001
    private val RC_EXPORT = 7002
    private val RC_IMPORT = 7003
    private var pending: MethodChannel.Result? = null
    private var pendingSlot = ""
    private var pendingText: String? = null
    private var preview: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bellora/engine").setMethodCallHandler { call, res ->
            try {
                when (call.method) {
                    "syncRules" -> {
                        BellStore.saveRules(this, call.arguments as String)
                        BellScheduler.schedule(this, "app-sync")
                        BelloraWidgetProvider.updateAll(this)
                        res.success(null)
                    }
                    "cancelAll" -> { BellScheduler.cancelAll(this); res.success(null) }
                    "ring" -> {
                        val m = call.arguments as Map<*, *>
                        BellService.start(this, (m["slot"] as? String) ?: "start", (m["title"] as? String) ?: "Bellora", (m["body"] as? String) ?: "")
                        res.success(null)
                    }
                    "health" -> res.success(Diagnostics.health(this))
                    "score" -> res.success(BellStore.score(this, 7).toString())
                    "requestNotif" -> {
                        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 11)
                        }
                        res.success(null)
                    }
                    "openSetting" -> { Diagnostics.openSetting(this, call.arguments as String); res.success(null) }
                    "pickSound" -> {
                        if (pending != null) { res.error("BUSY", "Another picker is open", null); return@setMethodCallHandler }
                        pending = res
                        pendingSlot = call.arguments as String
                        val i = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("audio/*")
                        startActivityForResult(i, RC_PICK)
                    }
                    "previewSound" -> {
                        val m = call.arguments as Map<*, *>
                        playPreview((m["path"] as? String) ?: "", (m["slot"] as? String) ?: "start", ((m["volume"] as? Int) ?: 100) / 100f)
                        res.success(null)
                    }
                    "stopPreview" -> { stopPreview(); res.success(null) }
                    "clearSound" -> {
                        val slot = call.arguments as String
                        BellStore.soundsDir(this).listFiles()?.forEach { if (it.name.startsWith(slot + "_")) it.delete() }
                        res.success(null)
                    }
                    "exportBackup" -> {
                        if (pending != null) { res.error("BUSY", "Another picker is open", null); return@setMethodCallHandler }
                        pending = res
                        pendingText = call.argument<String>("json")
                        val i = Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                            .setType("application/json").putExtra(Intent.EXTRA_TITLE, call.argument<String>("name") ?: "bellora-backup.json")
                        startActivityForResult(i, RC_EXPORT)
                    }
                    "importBackup" -> {
                        if (pending != null) { res.error("BUSY", "Another picker is open", null); return@setMethodCallHandler }
                        pending = res
                        val i = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
                        startActivityForResult(i, RC_IMPORT)
                    }
                    else -> res.notImplemented()
                }
            } catch (e: Exception) {
                pending = null
                res.error("ERR", e.message, null)
            }
        }
    }

    private fun displayName(uri: Uri): String {
        var name = "sound"
        var cur: Cursor? = null
        try {
            cur = contentResolver.query(uri, null, null, null, null)
            if (cur != null && cur.moveToFirst()) {
                val idx = cur.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0) name = cur.getString(idx) ?: name
            }
        } catch (e: Exception) { } finally { cur?.close() }
        return name
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != RC_PICK && requestCode != RC_EXPORT && requestCode != RC_IMPORT) return
        val res = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) { res.success(null); return }
        try {
            when (requestCode) {
                RC_PICK -> {
                    val name = displayName(uri)
                    val ext = if (name.contains('.')) name.substringAfterLast('.').lowercase().filter { it.isLetterOrDigit() }.take(5) else "mp3"
                    val dir = BellStore.soundsDir(this)
                    val dest = File(dir, pendingSlot + "_" + System.currentTimeMillis() + "." + (if (ext.isEmpty()) "mp3" else ext))
                    var total = 0L
                    contentResolver.openInputStream(uri)!!.use { input ->
                        dest.outputStream().use { out ->
                            val buf = ByteArray(64 * 1024)
                            while (true) {
                                val n = input.read(buf)
                                if (n < 0) break
                                total += n
                                if (total > 25L * 1024 * 1024) throw IllegalStateException("File too large (max 25 MB)")
                                out.write(buf, 0, n)
                            }
                        }
                    }
                    // Reject files Android cannot decode, before they replace a working sound.
                    var durationMs = 0
                    try {
                        val mr = android.media.MediaMetadataRetriever()
                        mr.setDataSource(dest.absolutePath)
                        durationMs = (mr.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_DURATION) ?: "0").toInt()
                        mr.release()
                    } catch (e: Exception) { durationMs = 0 }
                    if (durationMs <= 0) {
                        dest.delete()
                        throw IllegalStateException("Unsupported or damaged audio file")
                    }
                    // Remove older imported files of this slot.
                    dir.listFiles()?.forEach { if (it.name.startsWith(pendingSlot + "_") && it.absolutePath != dest.absolutePath) it.delete() }
                    res.success(mapOf("path" to dest.absolutePath, "name" to name))
                }
                RC_EXPORT -> {
                    contentResolver.openOutputStream(uri)!!.use { it.write((pendingText ?: "").toByteArray(Charsets.UTF_8)) }
                    pendingText = null
                    res.success(true)
                }
                RC_IMPORT -> {
                    val text = contentResolver.openInputStream(uri)!!.use { String(it.readBytes(), Charsets.UTF_8) }
                    if (text.length > 5_000_000) throw IllegalStateException("Backup file too large")
                    res.success(text)
                }
            }
        } catch (e: Exception) {
            pendingText = null
            res.error("IO", e.message, null)
        }
    }

    private fun stopPreview() {
        try { preview?.stop() } catch (e: Exception) { }
        preview?.release(); preview = null
    }

    private fun playPreview(path: String, slot: String, vol: Float) {
        stopPreview()
        val m = MediaPlayer()
        try {
            m.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            if (path.isNotEmpty() && File(path).exists()) {
                m.setDataSource(path)
            } else {
                val name = when (slot) { "start" -> "bell_start"; "warn" -> "bell_warn"; "brk" -> "bell_brk"; else -> "bell_end" }
                val afd = resources.openRawResourceFd(resources.getIdentifier(name, "raw", packageName))
                m.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
            }
            m.setVolume(vol, vol)
            m.setOnCompletionListener { stopPreview() }
            m.prepare()
            m.start()
            preview = m
        } catch (e: Exception) {
            m.release()
        }
    }

    override fun onDestroy() {
        stopPreview()
        super.onDestroy()
    }
}
