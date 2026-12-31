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

    private val knownStreamPlayerPackages = listOf(
        "org.courville.nova",
        "org.courville.nova.debug",
        "xyz.skybox.player.ovr",
        "xyz.skybox.player",
        "cn.vr4p.oculus4xvrplayerov",
        "com.rockvr.moonplayer",
        "com.rockvr.moonplayer_gvr",
        "org.videolan.vlc",
        "com.mxtech.videoplayer.pro",
        "com.mxtech.videoplayer.ad",
        "is.xyz.mpv",
        "live.mehiz.mpvkt",
        "com.brouken.player",
        "org.xbmc.kodi",
        "com.kmplayer",
    )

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
                        val title = call.argument<String>("title")
                        result.success(openVideo(urlOrPath, pkg, mime, title))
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

    private fun queryActivities(
        pm: PackageManager,
        intent: Intent,
        flags: Int
    ) = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(flags.toLong()))
    } else {
        @Suppress("DEPRECATION")
        pm.queryIntentActivities(intent, flags)
    }

    private fun listVideoPlayers(): List<Map<String, String?>> {
        val pm = packageManager
        val seen = HashSet<String>()
        val players = mutableListOf<Map<String, String?>>()

        fun addPlayer(pkg: String, label: String, iconDrawable: Drawable?) {
            if (pkg == packageName || !seen.add(pkg)) return
            val cleanLabel = label.trim().ifEmpty { pkg }
            val iconPng = try {
                iconDrawable?.let { drawableToBase64Png(it, 96) }
            } catch (_: Exception) {
                null
            }
            players.add(
                mapOf(
                    "package" to pkg,
                    "label" to cleanLabel,
                    "iconPng" to iconPng
                )
            )
        }

        val probeIntents = listOf(
            Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(Uri.parse("https://example.com/video.mp4"), "video/*")
            },
            Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(Uri.parse("http://example.com/video.mp4"), "video/*")
            },
            Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(Uri.parse("https://example.com/video.mp4"), "video/mp4")
            },
        )

        for (intent in probeIntents) {
            for (info in queryActivities(pm, intent, PackageManager.MATCH_DEFAULT_ONLY)) {
                val pkg = info.activityInfo?.packageName ?: continue
                if (pkg == packageName || seen.contains(pkg)) continue
                val label = info.loadLabel(pm)?.toString().orEmpty()
                addPlayer(pkg, label, info.loadIcon(pm))
            }
        }

        for (pkg in knownStreamPlayerPackages) {
            if (seen.contains(pkg)) continue
            val candidateIntents = listOf(
                Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(Uri.parse("https://example.com/video.mp4"), "video/*")
                    setPackage(pkg)
                },
                Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(Uri.parse("https://example.com/video.mp4"), "video/mp4")
                    setPackage(pkg)
                },
                Intent(Intent.ACTION_VIEW).apply {
                    data = Uri.parse("https://example.com/video.mp4")
                    setPackage(pkg)
                },
            )
            val matched = candidateIntents.firstNotNullOfOrNull { intent ->
                queryActivities(pm, intent, PackageManager.MATCH_DEFAULT_ONLY).firstOrNull()
                    ?: queryActivities(pm, intent, 0).firstOrNull()
            } ?: continue

            val label = try {
                matched.loadLabel(pm)?.toString()?.trim().orEmpty().ifEmpty {
                    pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
                }
            } catch (_: Exception) {
                pkg
            }
            val icon = try {
                matched.loadIcon(pm)
            } catch (_: Exception) {
                try {
                    pm.getApplicationIcon(pkg)
                } catch (_: Exception) {
                    null
                }
            }
            addPlayer(pkg, label, icon)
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

    private fun inferMimeFromUrl(urlOrPath: String): String? {
        val clean = urlOrPath.substringBefore('#').substringBefore('?').lowercase()
        return when {
            clean.endsWith(".mp4") || clean.endsWith(".m4v") -> "video/mp4"
            clean.endsWith(".mkv") -> "video/x-matroska"
            clean.endsWith(".webm") -> "video/webm"
            clean.endsWith(".avi") -> "video/x-msvideo"
            clean.endsWith(".mov") -> "video/quicktime"
            clean.endsWith(".m3u8") -> "application/vnd.apple.mpegurl"
            else -> null
        }
    }

    private fun buildViewIntent(
        uri: Uri,
        targetMime: String?,
        targetPkg: String?,
        grantRead: Boolean,
        title: String?,
    ): Intent = Intent(Intent.ACTION_VIEW).apply {
        if (targetMime != null) {
            setDataAndType(uri, targetMime)
        } else {
            data = uri
        }
        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (grantRead) {
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        if (!title.isNullOrBlank()) {
            putExtra("title", title)
        }
        if (!targetPkg.isNullOrBlank()) {
            setPackage(targetPkg)
        }
    }

    private fun openVideo(
        urlOrPath: String,
        pkg: String?,
        mime: String,
        title: String? = null,
    ): String {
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

            val grantRead = !isRemoteOrContent || urlOrPath.startsWith("content://", ignoreCase = true)

            if (pkg.isNullOrBlank()) {
                val viewIntent = buildViewIntent(uri, mime, null, grantRead, title)
                val chooser = Intent.createChooser(viewIntent, null).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(chooser)
                return "ok"
            }

            val mimeAttempts = buildList<String?> {
                add(mime)
                val inferred = inferMimeFromUrl(urlOrPath)
                if (inferred != null && inferred != mime) {
                    add(inferred)
                }
                add(null)
            }

            for (attemptMime in mimeAttempts) {
                try {
                    startActivity(buildViewIntent(uri, attemptMime, pkg, grantRead, title))
                    return "ok"
                } catch (_: ActivityNotFoundException) {
                    // Try the next MIME / data-only fallback for this package.
                }
            }
            "notFound"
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
