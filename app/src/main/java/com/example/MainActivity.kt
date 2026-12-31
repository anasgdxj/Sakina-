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
 * The authenticated product experience is exclusively the Sakinah Flutter UI.
 * No legacy Compose destination or fallback navigation is allowed here.
 */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        configureAppCheck(this, intent)
        enableEdgeToEdge()

        // Preserve a one-time, non-destructive archive of compatible local settings.
        lifecycleScope.launch {
            val archived = LegacyNoorArchive.archiveIfNeeded(this@MainActivity).getOrNull()
            if (archived != null) {
                LocalPreferencesDataStore(applicationContext).importCompatibleLegacyPreferences(
                    File(archived.archiveDirectory, "preferences.json")
                )
            }
        }

        setContent {
            val appContext = applicationContext
            val localPrefsStore = remember(appContext) { LocalPreferencesDataStore(appContext) }
            val localPrefs by localPrefsStore.prefsFlow.collectAsStateWithLifecycle(
                initialValue = LocalUiPrefs()
            )
            val authUser by remember { Firebase.auth.authStateFlow() }
                .collectAsStateWithLifecycle(initialValue = Firebase.auth.currentUser)
            val scope = rememberCoroutineScope()
            val currentUser = authUser

            if (currentUser != null && !currentUser.isAnonymous) {
                LaunchedEffect(currentUser.uid) {
                    startActivity(Intent(this@MainActivity, SakeenahFlutterActivity::class.java))
                    finish()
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
                                // Firebase authStateFlow launches the sole Flutter product shell.
                            }
                        )
                    }
                }
            }
        }
    }
}
