package com.voxellence.besin

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.FileOutputStream
import java.io.IOException
import java.util.concurrent.Executors

/**
 * The folder for automatic backups, through the Storage Access Framework. The
 * Dart side is `lib/services/backup_folder.dart`; it decides which files are
 * backups and which of them to delete.
 */
class BackupFolderChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private class Problem(val code: String, message: String) : Exception(message)

    private val channel = MethodChannel(messenger, "com.voxellence.besin/backup_folder")
    private val resolver: ContentResolver = activity.applicationContext.contentResolver
    private val executor = Executors.newSingleThreadExecutor()
    private val mainThread = Handler(Looper.getMainLooper())
    private var pendingPick: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        pendingPick = null
        executor.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "pick") return pick(result)
        val uri = Uri.parse(call.argument<String>("uri") ?: "")
        when (call.method) {
            "release" -> inBackground(result) { release(uri) }
            "list" -> inBackground(result) { list(uri) }
            "create" -> inBackground(result) { create(uri, call.argument<String>("name")!!) }
            "write" -> inBackground(result) { write(uri, call.argument<ByteArray>("bytes")!!) }
            "read" -> inBackground(result) { read(uri) }
            "delete" -> inBackground(result) { delete(uri) }
            else -> result.notImplemented()
        }
    }

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        executor.execute {
            val answer = runCatching(work)
            mainThread.post {
                answer.fold(
                    onSuccess = { result.success(if (it == Unit) null else it) },
                    onFailure = { result.error(codeOf(it), it.toString(), null) },
                )
            }
        }
    }

    private fun codeOf(error: Throwable): String {
        for (cause in generateSequence(error) { it.cause }.take(10)) {
            when {
                cause is Problem -> return cause.code
                cause is SecurityException -> return "permission_lost"
                cause is ErrnoException &&
                    (cause.errno == OsConstants.ENOSPC || cause.errno == OsConstants.EDQUOT) ->
                    return "no_space"
            }
        }
        // Creating a file on a full phone fails without giving the reason.
        val free = runCatching { StatFs(Environment.getDataDirectory().path).availableBytes }
        return if (free.getOrDefault(Long.MAX_VALUE) < FULL_BELOW) "no_space" else "other"
    }

    // ── Choosing the folder ───────────────────────

    private fun pick(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("other", "The folder picker is already open", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
            ACCESS or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                Intent.FLAG_GRANT_PREFIX_URI_PERMISSION,
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Only a hint: start in Documents.
            intent.putExtra(
                DocumentsContract.EXTRA_INITIAL_URI,
                DocumentsContract.buildDocumentUri(
                    "com.android.externalstorage.documents",
                    "primary:Documents",
                ),
            )
        }
        pendingPick = result
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, PICK_REQUEST)
        } catch (e: ActivityNotFoundException) {
            pendingPick = null
            result.error("no_picker", e.toString(), null)
        }
    }

    /** Returns whether the result belonged to the folder picker. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_REQUEST) return false
        // Null when Android restarted the app behind the picker; the user has
        // to choose again then.
        val result = pendingPick ?: return true
        pendingPick = null
        val tree = data?.data
        if (resultCode != Activity.RESULT_OK || tree == null) {
            result.success(null)
            return true
        }
        inBackground(result) {
            resolver.takePersistableUriPermission(tree, ACCESS)
            mapOf("uri" to tree.toString(), "name" to nameOfFolder(tree))
        }
        return true
    }

    private fun release(tree: Uri) {
        val held = resolver.persistedUriPermissions.any { it.uri == tree }
        if (held) resolver.releasePersistableUriPermission(tree, ACCESS)
    }

    // ── Files ─────────────────────────────────────

    private fun rootOf(tree: Uri): Uri = DocumentsContract.buildDocumentUriUsingTree(
        tree,
        DocumentsContract.getTreeDocumentId(tree),
    )

    /** Throws a [Problem] unless [tree] is a folder the app may write to. */
    private fun nameOfFolder(tree: Uri): String {
        val allowed = resolver.persistedUriPermissions.any {
            it.uri == tree && it.isReadPermission && it.isWritePermission
        }
        if (!allowed) throw Problem("permission_lost", "No access to $tree")
        val columns = arrayOf(Document.COLUMN_DISPLAY_NAME, Document.COLUMN_MIME_TYPE)
        try {
            resolver.query(rootOf(tree), columns, null, null, null)?.use {
                if (it.moveToFirst() && it.getString(1) == Document.MIME_TYPE_DIR) {
                    return it.getString(0) ?: ""
                }
            }
        } catch (e: IllegalArgumentException) {
            throw Problem("folder_missing", e.toString())
        }
        throw Problem("folder_missing", "Not a folder: $tree")
    }

    private fun list(tree: Uri): List<Map<String, String>> {
        nameOfFolder(tree)
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(
            tree,
            DocumentsContract.getTreeDocumentId(tree),
        )
        val columns = arrayOf(
            Document.COLUMN_DOCUMENT_ID,
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_MIME_TYPE,
        )
        val cursor = resolver.query(children, columns, null, null, null)
            ?: throw IOException("The folder could not be read")
        val files = mutableListOf<Map<String, String>>()
        cursor.use {
            while (it.moveToNext()) {
                if (it.getString(2) == Document.MIME_TYPE_DIR) continue
                val name = it.getString(1) ?: continue
                val uri = DocumentsContract.buildDocumentUriUsingTree(tree, it.getString(0))
                files += mapOf("uri" to uri.toString(), "name" to name)
            }
        }
        return files
    }

    private fun create(tree: Uri, name: String): Map<String, String> {
        val file = DocumentsContract.createDocument(
            resolver,
            rootOf(tree),
            "application/json",
            name,
        ) ?: throw IOException("The file could not be created")
        val columns = arrayOf(Document.COLUMN_DISPLAY_NAME)
        val given = resolver.query(file, columns, null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        }
        return mapOf("uri" to file.toString(), "name" to (given ?: ""))
    }

    private fun write(file: Uri, bytes: ByteArray) {
        val descriptor = resolver.openFileDescriptor(file, "w")
            ?: throw IOException("The file could not be opened")
        descriptor.use {
            val stream = FileOutputStream(it.fileDescriptor)
            stream.write(bytes)
            try {
                Os.fsync(it.fileDescriptor)
            } catch (e: ErrnoException) {
                // Not every provider hands out a real file.
                if (e.errno != OsConstants.EINVAL && e.errno != OsConstants.EROFS) throw e
            }
        }
    }

    private fun read(file: Uri): ByteArray =
        resolver.openInputStream(file)?.use { it.readBytes() }
            ?: throw IOException("The file could not be opened")

    private fun delete(file: Uri) {
        if (!DocumentsContract.deleteDocument(resolver, file)) {
            throw IOException("The file could not be deleted")
        }
    }

    private companion object {
        const val PICK_REQUEST = 0xBE51
        const val FULL_BELOW = 1024 * 1024L
        const val ACCESS =
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
    }
}
