package com.example

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.lifecycleScope
import com.example.core.firebase.authStateFlow
import com.example.core.firebase.configureAppCheck
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.core.i18n.stringsFor
import com.example.data.local.LegacyNoorArchive
import com.example.data.local.LocalPreferencesDataStore
import com.example.data.local.LocalUiPrefs
import com.example.ui.screens.AuthScreen
import com.example.ui.theme.SakeenahTheme
import com.google.firebase.Firebase
import com.google.firebase.auth.auth
import kotlinx.coroutines.launch
import java.io.File

/**
 * Authentication-only Android entry point.
 *
 * Startup milestones and fatal exceptions are recorded locally so a cold-start
 * failure can be diagnosed without ADB or network access. The recovery view is
 * deliberately independent of Firebase and Flutter.
 */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        StartupDiagnostics.install(applicationContext)
        StartupDiagnostics.mark(applicationContext, "MainActivity.onCreate entered")

        super.onCreate(savedInstanceState)
        StartupDiagnostics.mark(applicationContext, "ComponentActivity super.onCreate completed")

        val previousCrash = StartupDiagnostics.readPreviousCrash(applicationContext)
        if (previousCrash != null) {
            StartupDiagnostics.mark(applicationContext, "Previous fatal startup report found; recovery screen shown")
            setContent {
                SakeenahTheme(themeMode = "dark") {
                    StartupRecoveryScreen(
                        report = previousCrash,
                        onContinue = {
                            StartupDiagnostics.clearPreviousCrash(applicationContext)
                            StartupDiagnostics.mark(applicationContext, "User continued after reviewing previous crash")
                            recreate()
                        }
                    )
                }
            }
            return
        }

        StartupDiagnostics.mark(applicationContext, "App Check configuration started")
        configureAppCheck(this, intent)
        StartupDiagnostics.mark(applicationContext, "App Check configuration returned")

        StartupDiagnostics.mark(applicationContext, "Edge-to-edge setup started")
        enableEdgeToEdge()
        StartupDiagnostics.mark(applicationContext, "Edge-to-edge setup completed")

        // Preserve a one-time, non-destructive archive of compatible local settings.
        lifecycleScope.launch {
            StartupDiagnostics.mark(applicationContext, "Legacy settings archive started")
            try {
                val archiveResult = LegacyNoorArchive.archiveIfNeeded(this@MainActivity)
                val archived = archiveResult.getOrNull()
                if (archiveResult.isFailure) {
                    StartupDiagnostics.warning(
                        applicationContext,
                        "Legacy settings archive returned an error",
                        archiveResult.exceptionOrNull()
                    )
                } else if (archived != null) {
                    LocalPreferencesDataStore(applicationContext).importCompatibleLegacyPreferences(
                        File(archived.archiveDirectory, "preferences.json")
                    )
                    StartupDiagnostics.mark(applicationContext, "Legacy settings archive and preference import completed")
                } else {
                    StartupDiagnostics.mark(applicationContext, "Legacy settings archive skipped; no import required")
                }
            } catch (error: Throwable) {
                StartupDiagnostics.warning(applicationContext, "Legacy settings archive failed without blocking startup", error)
            }
        }

        StartupDiagnostics.mark(applicationContext, "Compose setContent requested")
        setContent {
            LaunchedEffect(Unit) {
                StartupDiagnostics.mark(applicationContext, "Compose content entered")
            }

            val appContext = applicationContext
            val localPrefsStore = remember(appContext) {
                StartupDiagnostics.mark(appContext, "Local preferences store created")
                LocalPreferencesDataStore(appContext)
            }
            val localPrefs by localPrefsStore.prefsFlow.collectAsStateWithLifecycle(
                initialValue = LocalUiPrefs()
            )
            val authUser by remember {
                StartupDiagnostics.mark(appContext, "Firebase auth state flow created")
                Firebase.auth.authStateFlow()
            }.collectAsStateWithLifecycle(initialValue = Firebase.auth.currentUser)
            val scope = rememberCoroutineScope()
            val currentUser = authUser

            if (currentUser != null && !currentUser.isAnonymous) {
                LaunchedEffect(currentUser.uid) {
                    StartupDiagnostics.mark(appContext, "Authenticated user detected; Flutter Activity launch requested")
                    try {
                        startActivity(Intent(this@MainActivity, SakeenahFlutterActivity::class.java))
                        finish()
                        StartupDiagnostics.mark(appContext, "Flutter Activity launch requested successfully")
                    } catch (error: Throwable) {
                        StartupDiagnostics.recordFatal(appContext, "Launching SakeenahFlutterActivity", error)
                        throw error
                    }
                }
            } else {
                val language = AppLanguage.fromCode(localPrefs.localLanguageFallback)
                SakeenahTheme(themeMode = localPrefs.localThemeFallback) {
                    CompositionLocalProvider(
                        LocalLayoutDirection provides language.layoutDirection,
                        LocalStrings provides stringsFor(language)
                    ) {
                        AuthScreen(
                            selectedLanguage = language,
                            onLanguageSelected = { selected ->
                                scope.launch {
                                    localPrefsStore.setLocalLanguageAndTheme(
                                        language = selected.code,
                                        themeMode = localPrefs.localThemeFallback
                                    )
                                }
                            },
                            onAuthSuccess = {
                                StartupDiagnostics.mark(appContext, "Google authentication callback returned success")
                            }
                        )
                    }
                }
            }
        }
    }
}
