package com.atmos.weather.update

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.content.FileProvider
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest

object GithubApkUpdater {
    private const val RELEASE_API = "https://api.github.com/repos/tahsenahmmed/weather-app/releases/latest"

    suspend fun downloadIfNewer(context: Context): File? = withContext(Dispatchers.IO) {
        val release = JSONObject(readText(RELEASE_API, "application/vnd.github+json"))
        val latestVersion = release.optString("tag_name").removePrefix("v")
        val currentVersion = if (Build.VERSION.SDK_INT >= 28) {
            context.packageManager.getPackageInfo(context.packageName, PackageManager.PackageInfoFlags.of(0)).versionName
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.getPackageInfo(context.packageName, 0).versionName
        }.orEmpty()

        if (compareVersions(latestVersion, currentVersion) <= 0) return@withContext null

        val assets = release.optJSONArray("assets") ?: error("This release has no APK assets.")
        var apkUrl: String? = null
        var checksumUrl: String? = null
        for (i in 0 until assets.length()) {
            val asset = assets.getJSONObject(i)
            val name = asset.optString("name")
            if (name.endsWith(".apk", ignoreCase = true)) apkUrl = asset.optString("browser_download_url")
            if (name.endsWith(".apk.sha256", ignoreCase = true)) checksumUrl = asset.optString("browser_download_url")
        }
        val apk = apkUrl ?: error("The latest release does not contain an APK.")
        val checksum = checksumUrl ?: error("Release checksum is missing; refusing an unverified APK.")

        val expectedHash = readText(checksum).trim().substringBefore(" ").lowercase()
        if (!expectedHash.matches(Regex("[a-f0-9]{64}"))) error("Release checksum is invalid.")

        val target = File(context.cacheDir, "atmos-update.apk")
        download(apk, target)
        val actualHash = MessageDigest.getInstance("SHA-256").digest(target.readBytes())
            .joinToString("") { "%02x".format(it) }
        if (actualHash != expectedHash) {
            target.delete()
            error("APK verification failed. The download was discarded.")
        }
        target
    }

    fun install(context: Context, apk: File) {
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", apk)
        val intent = android.content.Intent(android.content.Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    private fun compareVersions(a: String, b: String): Int {
        val left = a.split(".").map { it.toIntOrNull() ?: 0 }
        val right = b.split(".").map { it.toIntOrNull() ?: 0 }
        for (i in 0 until maxOf(left.size, right.size)) {
            val diff = (left.getOrElse(i) { 0 }).compareTo(right.getOrElse(i) { 0 })
            if (diff != 0) return diff
        }
        return 0
    }

    private fun readText(url: String, accept: String? = null): String {
        val connection = URL(url).openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = 15_000
            connection.readTimeout = 30_000
            connection.setRequestProperty("User-Agent", "Atmos-Android")
            if (accept != null) connection.setRequestProperty("Accept", accept)
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            val body = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            if (status !in 200..299) error("GitHub returned HTTP $status.")
            return body
        } finally { connection.disconnect() }
    }

    private fun download(url: String, target: File) {
        val connection = URL(url).openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = 15_000
            connection.readTimeout = 60_000
            connection.setRequestProperty("User-Agent", "Atmos-Android")
            val status = connection.responseCode
            if (status !in 200..299) error("APK download failed (HTTP $status).")
            connection.inputStream.use { input -> target.outputStream().use { output -> input.copyTo(output) } }
        } finally { connection.disconnect() }
    }
}
