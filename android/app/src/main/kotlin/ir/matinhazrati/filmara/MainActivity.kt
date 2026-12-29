package ir.matinhazrati.filmara

import android.app.UiModeManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Base64
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "ir.matinhazrati.filmara/platform"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listVideoPlayers" -> {
                        try {
                            result.success(listVideoPlayers())
                        } catch (e: Exception) {
                            result.error("LIST_ERROR", e.message, null)
                        }
                    }

                    "openVideo" -> {
                        val urlOrPath = call.argument<String>("urlOrPath") ?: ""
                        val pkg = call.argument<String>("package")
                        val mime = call.argument<String>("mime") ?: "video/*"
                        result.success(openVideo(urlOrPath, pkg, mime))
                    }

                    "deviceProfile" -> {
                        result.success(getDeviceProfile())
                    }

                    "installApk" -> {
                        val path = call.argument<String>("path") ?: ""
                        result.success(installApk(path))
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun listVideoPlayers(): List<Map<String, String?>> {
        val pm = packageManager
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(Uri.parse("https://example.com/video.mp4"), "video/*")
        }
        val flags = PackageManager.MATCH_DEFAULT_ONLY
        val resolves = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(flags.toLong()))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, flags)
        }

        val seen = HashSet<String>()
        val players = mutableListOf<Map<String, String?>>()
        for (info in resolves) {
            val actInfo = info.activityInfo ?: continue
            val pkg = actInfo.packageName ?: continue
            if (pkg == packageName || !seen.add(pkg)) continue
            val label = info.loadLabel(pm)?.toString()?.trim().orEmpty().ifEmpty { pkg }
            val iconPng = try {
                drawableToBase64Png(info.loadIcon(pm), 96)
            } catch (_: Exception) {
                null
            }
            players.add(
                mapOf(
                    "package" to pkg,
                    "label" to label,
                    "iconPng" to iconPng
                )
            )
        }
        players.sortBy { it["label"]?.lowercase() ?: "" }
        return players
    }

    private fun drawableToBase64Png(drawable: Drawable, size: Int): String {
        val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            Bitmap.createScaledBitmap(drawable.bitmap, size, size, true)
        } else {
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bmp
        }
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 90, stream)
        return Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP)
    }

    private fun openVideo(urlOrPath: String, pkg: String?, mime: String): String {
        if (urlOrPath.isBlank()) return "error"
        return try {
            val isRemoteOrContent = urlOrPath.startsWith("http://", ignoreCase = true) ||
                urlOrPath.startsWith("https://", ignoreCase = true) ||
                urlOrPath.startsWith("content://", ignoreCase = true)

            val uri: Uri = if (isRemoteOrContent) {
                Uri.parse(urlOrPath)
            } else {
                val file = File(urlOrPath)
                if (!file.exists()) return "error"
                FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
            }

            val viewIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, mime)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (!isRemoteOrContent || urlOrPath.startsWith("content://", ignoreCase = true)) {
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                if (!pkg.isNullOrBlank()) {
                    setPackage(pkg)
                }
            }

            if (pkg.isNullOrBlank()) {
                val chooser = Intent.createChooser(viewIntent, null).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(chooser)
            } else {
                startActivity(viewIntent)
            }
            "ok"
        } catch (_: ActivityNotFoundException) {
            "notFound"
        } catch (_: Exception) {
            "error"
        }
    }

    private fun getDeviceProfile(): Map<String, Any> {
        val uiModeManager = getSystemService(Context.UI_MODE_SERVICE) as? UiModeManager
        val isTvMode = uiModeManager?.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION
        val hasLeanback = packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK)
        val isTv = isTvMode || hasLeanback

        val model = Build.MODEL ?: ""
        val manufacturer = Build.MANUFACTURER ?: ""
        val isQuest = model.startsWith("Quest", ignoreCase = true) ||
            manufacturer.contains("oculus", ignoreCase = true) ||
            manufacturer.contains("meta", ignoreCase = true)

        return mapOf(
            "isTv" to isTv,
            "isQuest" to isQuest,
            "abis" to Build.SUPPORTED_ABIS.toList()
        )
    }

    private fun installApk(path: String): String {
        if (path.isBlank()) return "error"
        return try {
            val file = File(path)
            if (!file.exists()) return "error"

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                if (!packageManager.canRequestPackageInstalls()) {
                    val permIntent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                        data = Uri.parse("package:$packageName")
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(permIntent)
                    return "permissionRequired"
                }
            }

            val apkUri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(apkUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(installIntent)
            "ok"
        } catch (_: Exception) {
            "error"
        }
    }
}
