package com.example.ui.screens

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.example.BuildConfig
import com.example.data.update.AppUpdateChecker
import com.example.data.update.AppUpdateUiState
import com.example.data.update.UpdateCheckResult
import com.example.ui.components.LiquidGlassCard
import com.example.ui.theme.LocalSakeenahGlass
import kotlinx.coroutines.launch
import java.io.File

private data class UpdateSectionCopy(
    val title: String,
    val currentVersion: String,
    val checking: String,
    val checkAgain: String,
    val upToDate: String,
    val available: String,
    val download: String,
    val downloading: String,
    val install: String,
    val allowInstall: String,
    val downloadFailed: String,
    val installFailed: String,
    val notes: String,
    val forceUpdate: String
)

@Composable
fun AppUpdateSettingsSection(language: com.example.core.i18n.AppLanguage) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val glass = LocalSakeenahGlass.current
    val lifecycleOwner = LocalLifecycleOwner.current

    val copy = when (language) {
        com.example.core.i18n.AppLanguage.ARABIC -> UpdateSectionCopy(
            title = "تحديث التطبيق",
            currentVersion = "الإصدار الحالي",
            checking = "جارٍ التحقق من وجود تحديث…",
            checkAgain = "التحقق من التحديثات",
            upToDate = "التطبيق محدّث إلى آخر إصدار متاح.",
            available = "يتوفر إصدار جديد",
            download = "تنزيل التحديث والتحقق منه",
            downloading = "جارٍ تنزيل التحديث…",
            install = "تثبيت الإصدار بعد التحقق",
            allowInstall = "السماح بتثبيت تحديث التطبيق",
            downloadFailed = "تعذر تنزيل التحديث أو التحقق من سلامته. أعد المحاولة.",
            installFailed = "تعذر فتح مثبّت الحزم. يمكنك إعادة المحاولة.",
            notes = "ملاحظات الإصدار",
            forceUpdate = "هذا التحديث مطلوب للاستمرار بأمان."
        )
        com.example.core.i18n.AppLanguage.ENGLISH -> UpdateSectionCopy(
            title = "App updates",
            currentVersion = "Current version",
            checking = "Checking for updates…",
            checkAgain = "Check for updates",
            upToDate = "The app is up to date.",
            available = "A new version is available",
            download = "Download and verify update",
            downloading = "Downloading update…",
            install = "Install verified update",
            allowInstall = "Allow app updates",
            downloadFailed = "The update could not be downloaded or verified. Please retry.",
            installFailed = "Could not open the package installer. You can retry.",
            notes = "Release notes",
            forceUpdate = "This update is required to continue safely."
        )
        com.example.core.i18n.AppLanguage.TURKISH -> UpdateSectionCopy(
            title = "Uygulama güncellemeleri",
            currentVersion = "Mevcut sürüm",
            checking = "Güncellemeler denetleniyor…",
            checkAgain = "Güncellemeleri denetle",
            upToDate = "Uygulama güncel.",
            available = "Yeni bir sürüm mevcut",
            download = "Güncellemeyi indir ve doğrula",
            downloading = "Güncelleme indiriliyor…",
            install = "Doğrulanmış güncellemeyi yükle",
            allowInstall = "Uygulama güncellemelerine izin ver",
            downloadFailed = "Güncelleme indirilemedi veya doğrulanamadı. Yeniden deneyin.",
            installFailed = "Paket yükleyici açılamadı. Yeniden deneyebilirsiniz.",
            notes = "Sürüm notları",
            forceUpdate = "Güvenli şekilde devam etmek için bu güncelleme gereklidir."
        )
    }

    var updateState by remember { mutableStateOf(AppUpdateUiState()) }
    var downloadProgress by remember { mutableFloatStateOf(0f) }
    var canInstallPackages by remember {
        mutableStateOf(
            Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                context.packageManager.canRequestPackageInstalls()
        )
    }
    var installError by remember { mutableStateOf(false) }

    DisposableEffect(lifecycleOwner, context) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) {
                canInstallPackages = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                    context.packageManager.canRequestPackageInstalls()
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
    }

    val checkForUpdates: () -> Unit = {
        scope.launch {
            updateState = updateState.copy(isChecking = true, downloadErrorArabic = null)
            val result = AppUpdateChecker.check(
                currentVersionName = BuildConfig.VERSION_NAME,
                currentVersionCode = BuildConfig.VERSION_CODE,
                expectedPackage = BuildConfig.APPLICATION_ID
            )
            val cachedFile = (result as? UpdateCheckResult.Available)?.let {
                AppUpdateChecker.findCachedVerifiedApk(it, context.cacheDir)
            }
            updateState = updateState.copy(
                checkResult = result,
                isChecking = false,
                isDownloading = false,
                downloadedBytes = if (cachedFile != null) (result as UpdateCheckResult.Available).sizeBytes else 0L,
                totalBytes = (result as? UpdateCheckResult.Available)?.sizeBytes ?: 0L,
                verifiedApkFile = cachedFile,
                checkedAtMillis = System.currentTimeMillis()
            )
            downloadProgress = if (cachedFile != null) 1f else 0f
        }
    }

    LaunchedEffect(Unit) {
        checkForUpdates()
    }

    fun installVerifiedApk(file: File) {
        try {
            if (!file.isFile || file.length() <= 0L) {
                installError = true
                return
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !context.packageManager.canRequestPackageInstalls()
            ) {
                canInstallPackages = false
                val permissionIntent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${context.packageName}")
                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(permissionIntent)
                return
            }

            val apkUri = FileProvider.getUriForFile(
                context,
                "${BuildConfig.APPLICATION_ID}.fileprovider",
                file
            )
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(apkUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(installIntent)
            installError = false
        } catch (_: Exception) {
            installError = true
        }
    }

    LiquidGlassCard {
        Text(
            text = copy.title,
            style = MaterialTheme.typography.titleMedium,
            color = glass.textPrimary,
            fontWeight = FontWeight.Bold
        )
        Text(
            text = "${copy.currentVersion}: ${BuildConfig.VERSION_NAME} (${BuildConfig.VERSION_CODE})",
            style = MaterialTheme.typography.bodyMedium,
            color = glass.textSecondary
        )

        when (val result = updateState.checkResult) {
            is UpdateCheckResult.Available -> {
                Text(
                    text = "${copy.available}: ${result.versionName} (${result.versionCode})",
                    style = MaterialTheme.typography.bodyLarge,
                    color = glass.accentGold,
                    fontWeight = FontWeight.SemiBold
                )
                if (result.forceUpdate) {
                    Text(copy.forceUpdate, color = MaterialTheme.colorScheme.error)
                }
                if (result.releaseNotes.isNotBlank()) {
                    Text(copy.notes, color = glass.textPrimary, fontWeight = FontWeight.Medium)
                    Text(result.releaseNotes, color = glass.textSecondary)
                }
                if (updateState.isDownloading) {
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        CircularProgressIndicator()
                        Text(copy.downloading, color = glass.textSecondary)
                    }
                    LinearProgressIndicator(
                        progress = { downloadProgress.coerceIn(0f, 1f) },
                        modifier = Modifier.fillMaxWidth()
                    )
                    Text(
                        text = "${(downloadProgress * 100).toInt()}%",
                        color = glass.textSecondary,
                        style = MaterialTheme.typography.labelMedium
                    )
                } else if (updateState.verifiedApkFile != null) {
                    Button(
                        onClick = { installVerifiedApk(updateState.verifiedApkFile!!) },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(if (canInstallPackages) copy.install else copy.allowInstall)
                    }
                } else {
                    Button(
                        onClick = {
                            scope.launch {
                                updateState = updateState.copy(
                                    isDownloading = true,
                                    downloadErrorArabic = null,
                                    verifiedApkFile = null
                                )
                                downloadProgress = 0f
                                try {
                                    val file = AppUpdateChecker.downloadAndVerify(
                                        update = result,
                                        cacheDir = context.cacheDir
                                    ) { downloaded, total ->
                                        downloadProgress = if (total > 0L) {
                                            downloaded.toFloat() / total.toFloat()
                                        } else 0f
                                    }
                                    updateState = updateState.copy(
                                        isDownloading = false,
                                        downloadedBytes = result.sizeBytes,
                                        totalBytes = result.sizeBytes,
                                        verifiedApkFile = file
                                    )
                                    downloadProgress = 1f
                                } catch (_: Exception) {
                                    updateState = updateState.copy(
                                        isDownloading = false,
                                        downloadErrorArabic = copy.downloadFailed
                                    )
                                }
                            }
                        },
                        enabled = !updateState.isDownloading,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(copy.download)
                    }
                }
            }
            is UpdateCheckResult.UpToDate -> {
                Text(copy.upToDate, color = glass.textSecondary)
            }
            is UpdateCheckResult.Failed -> {
                Text(result.reasonArabic, color = MaterialTheme.colorScheme.error)
            }
            null -> {
                if (updateState.isChecking) {
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        CircularProgressIndicator()
                        Text(copy.checking, color = glass.textSecondary)
                    }
                }
            }
        }

        if (updateState.downloadErrorArabic != null) {
            Text(updateState.downloadErrorArabic!!, color = MaterialTheme.colorScheme.error)
        }
        if (installError) {
            Text(copy.installFailed, color = MaterialTheme.colorScheme.error)
        }

        Spacer(Modifier.height(4.dp))
        OutlinedButton(
            onClick = checkForUpdates,
            enabled = !updateState.isChecking && !updateState.isDownloading,
            modifier = Modifier.fillMaxWidth()
        ) {
            Text(copy.checkAgain)
        }
    }
}
