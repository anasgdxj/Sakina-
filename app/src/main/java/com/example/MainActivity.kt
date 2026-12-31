package com.example

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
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
import com.example.notifications.PrayerReminderScheduler
import com.example.ui.screens.AuthScreen
import com.example.ui.theme.SakeenahTheme
import com.google.firebase.Firebase
import com.google.firebase.auth.auth
import java.io.File
import kotlinx.coroutines.launch

/**
 * Single-entry host for the Sakinah Flutter product.
 *
 * Compose is retained only as a temporary authentication gate. Every authenticated
 * account, including anonymous sessions, enters the new Flutter experience.
 * The former native feature shell is deliberately not reachable from this activity.
 */
class MainActivity : ComponentActivity() {
    override fun onResume() {
        super.onResume()
        PrayerReminderScheduler.restoreFromSaved(this)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        configureAppCheck(this, intent)
        enableEdgeToEdge()

        // Preserve the one-time legacy archive/import so existing user data is not
        // destroyed while the new Sakinah data layer is being completed.
        lifecycleScope.launch {
            val archived = LegacyNoorArchive.archiveIfNeeded(this@MainActivity).getOrNull()
            if (archived != null) {
                LocalPreferencesDataStore(applicationContext).importCompatibleLegacyPreferences(
                    File(archived.archiveDirectory, "preferences.json")
                )
            }
        }

        setContent {
            val appContext = LocalContext.current.applicationContext
            val localPrefsStore = remember(appContext) {
                LocalPreferencesDataStore(appContext)
            }
            val localPrefs by localPrefsStore.prefsFlow.collectAsStateWithLifecycle(
                initialValue = LocalUiPrefs()
            )
            val authUser by remember { Firebase.auth.authStateFlow() }
                .collectAsStateWithLifecycle(initialValue = Firebase.auth.currentUser)
            val activeUser = authUser

            LaunchedEffect(activeUser?.uid) {
                if (activeUser != null) {
                    startActivity(Intent(this@MainActivity, SakeenahFlutterActivity::class.java))
                    finish()
                }
            }

            val language = AppLanguage.fromCode(localPrefs.localLanguageFallback)
            SakeenahTheme(themeMode = localPrefs.localThemeFallback) {
                androidx.compose.runtime.CompositionLocalProvider(
                    LocalStrings provides stringsFor(language)
                ) {
                    if (activeUser == null) {
                        AuthScreen(
                            selectedLanguage = language,
                            onLanguageSelected = { selected ->
                                lifecycleScope.launch {
                                    localPrefsStore.setLocalLanguageAndTheme(
                                        language = selected.code,
                                        themeMode = localPrefs.localThemeFallback
                                    )
                                }
                            },
                            onAuthSuccess = {
                                // Firebase authStateFlow launches the Flutter product.
                            }
                        )
                    } else {
                        Box(
                            modifier = Modifier.fillMaxSize(),
                            contentAlignment = Alignment.Center
                        ) {
                            CircularProgressIndicator()
                        }
                    }
                }
            }
        }
    }
}
