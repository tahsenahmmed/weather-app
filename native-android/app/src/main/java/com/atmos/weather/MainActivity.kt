package com.atmos.weather

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.activity.enableEdgeToEdge
import androidx.activity.SystemBarStyle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.lifecycleScope
import com.atmos.weather.ui.AtmosApp
import com.atmos.weather.update.GithubApkUpdater
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import kotlinx.coroutines.launch
import java.io.File

class MainActivity : ComponentActivity() {
    private lateinit var appUpdateManager: AppUpdateManager
    private var updateDownloaded by mutableStateOf(false)
    private var apkUpdateMessage by mutableStateOf<String?>(null)
    private var downloadedApk: File? = null
    private var checkingApkUpdate by mutableStateOf(false)

    private val updateLauncher = registerForActivityResult(
        ActivityResultContracts.StartIntentSenderForResult()
    ) { }

    private val installPermissionLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) {
        installDownloadedApkIfAllowed()
    }

    private val installListener = InstallStateUpdatedListener { state ->
        if (state.installStatus() == InstallStatus.DOWNLOADED) updateDownloaded = true
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(android.graphics.Color.BLACK),
            navigationBarStyle = SystemBarStyle.dark(android.graphics.Color.BLACK)
        )
        appUpdateManager = AppUpdateManagerFactory.create(this)
        appUpdateManager.registerListener(installListener)
        setContent {
            AtmosApp(
                updateDownloaded = updateDownloaded,
                onCompleteUpdate = { appUpdateManager.completeUpdate() },
                apkUpdateMessage = apkUpdateMessage,
                checkingApkUpdate = checkingApkUpdate,
                onCheckApkUpdate = ::checkGithubApkUpdate,
                onDismissApkUpdate = { apkUpdateMessage = null }
            )
        }
    }

    private fun checkGithubApkUpdate() {
        if (checkingApkUpdate) return
        lifecycleScope.launch {
            checkingApkUpdate = true
            apkUpdateMessage = "Checking for an APK update…"
            try {
                downloadedApk = GithubApkUpdater.downloadIfNewer(this@MainActivity)
                if (downloadedApk == null) {
                    apkUpdateMessage = "Atmos is up to date."
                } else {
                    apkUpdateMessage = "Update downloaded and verified. Android will ask you to confirm installation."
                    installDownloadedApkIfAllowed()
                }
            } catch (exception: Exception) {
                apkUpdateMessage = exception.message ?: "Could not check for updates."
            } finally {
                checkingApkUpdate = false
            }
        }
    }

    private fun installDownloadedApkIfAllowed() {
        val apk = downloadedApk ?: return
        if (android.os.Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
            apkUpdateMessage = "Allow Atmos to install APK updates in Android settings, then return here."
            val settings = Intent(
                android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName")
            )
            installPermissionLauncher.launch(settings)
            return
        }
        try {
            GithubApkUpdater.install(this, apk)
        } catch (exception: Exception) {
            apkUpdateMessage = exception.message ?: "Android could not open the installer."
        }
    }

    override fun onResume() {
        super.onResume()
        if (!::appUpdateManager.isInitialized) return
        installDownloadedApkIfAllowed()
        appUpdateManager.appUpdateInfo.addOnSuccessListener { info ->
            if (info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE &&
                info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)
            ) {
                appUpdateManager.startUpdateFlowForResult(
                    info, updateLauncher,
                    AppUpdateOptions.newBuilder(AppUpdateType.FLEXIBLE).build()
                )
            } else if (info.installStatus() == InstallStatus.DOWNLOADED) {
                updateDownloaded = true
            }
        }
    }

    override fun onDestroy() {
        if (::appUpdateManager.isInitialized) appUpdateManager.unregisterListener(installListener)
        super.onDestroy()
    }
}
