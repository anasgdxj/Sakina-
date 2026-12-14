package com.example

import android.os.Build
import android.os.Bundle
import android.util.Log
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.MenuBook
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.Explore
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.MenuBook
import androidx.compose.material.icons.rounded.Mosque
import androidx.compose.material.icons.rounded.School
import androidx.compose.material.icons.rounded.SelfImprovement
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.Spa
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.NavigationRailItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Snackbar
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import java.io.File
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import com.example.audio.QuranAudioPlayer
import com.example.core.firebase.authStateFlow
import com.example.core.firebase.configureAppCheck
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.core.i18n.stringsFor
import com.example.core.network.NetworkConnectivityObserver
import com.example.data.local.LegacyNoorArchive
import com.example.data.local.LegacyNoorDataImporter
import com.example.data.local.LocalPreferencesDataStore
import com.example.data.local.LocalUiPrefs
import com.example.data.local.SakeenahDatabase
import com.example.data.model.UserProfile
import com.example.data.repository.GuestLocalRepository
import com.example.data.repository.IslamicAssistantRepository
import com.example.data.repository.QuranRepository
import com.example.data.repository.UserSyncRepository
import com.example.notifications.PrayerReminderScheduler
import com.example.ui.components.CelestialPhase
import com.example.ui.components.LiquidGlassBackground
import com.example.ui.screens.AdhkarTasbihScreen
import com.example.ui.screens.AssistantScreen
import com.example.ui.screens.AuthScreen
import com.example.ui.screens.HabitsScreen
import com.example.ui.screens.HomeDashboardScreen
import com.example.ui.screens.KnowledgeScreen
import com.example.ui.screens.PrayerQiblaScreen
import com.example.ui.screens.QuranScreen
import com.example.ui.screens.SettingsScreen
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.SakeenahTheme
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel
import com.google.firebase.Firebase
import com.google.firebase.auth.auth
import kotlinx.coroutines.launch

private object SakeenahRoutes {
    const val HOME = "home"
    const val QURAN = "quran"
    const val PRAYER = "prayer"
    const val ADHKAR = "adhkar"
    const val KNOWLEDGE = "knowledge"
    const val ASSISTANT = "assistant"
    const val HABITS = "habits"
    const val SETTINGS = "settings"
}

private data class NavDestinationItem(
    val route: String,
    val label: String,
    val icon: ImageVector
)

class MainActivity : ComponentActivity() {
    override fun onResume() {
        super.onResume()
        PrayerReminderScheduler.restoreFromSaved(this)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        configureAppCheck(this, intent)
        enableEdgeToEdge()

        lifecycleScope.launch {
            val archiveResult = LegacyNoorArchive.archiveIfNeeded(this@MainActivity)
            archiveResult.onFailure { error ->
                Log.e("LegacyNoorMigration", "Noor archive verification failed; import was skipped", error)
            }
            archiveResult.getOrNull()?.let { archived ->
                runCatching {
                    val database = SakeenahDatabase.getInstance(applicationContext)
                    database.ensureSeeded()
                    val result = LegacyNoorDataImporter.importIfNeeded(
                        context = applicationContext,
                        archiveDirectory = File(archived.archiveDirectory),
                        database = database,
                        preferencesStore = LocalPreferencesDataStore(applicationContext)
                    )
                    result.onSuccess { report ->
                        Log.i("LegacyNoorMigration", "Import result: $report")
                    }.onFailure { error ->
                        Log.e("LegacyNoorMigration", "Import failed; verified source archive remains available for retry", error)
                    }
                }.onFailure { error ->
                    Log.e("LegacyNoorMigration", "Could not initialize Noor archive import", error)
                }
            }
        }

        setContent {
            val appContext = applicationContext
            val localPrefsStore = remember(appContext) { LocalPreferencesDataStore(appContext) }
            val localPrefs by localPrefsStore.prefsFlow.collectAsStateWithLifecycle(initialValue = LocalUiPrefs())
            val authUser by remember { Firebase.auth.authStateFlow() }
                .collectAsStateWithLifecycle(initialValue = Firebase.auth.currentUser)
            val scope = rememberCoroutineScope()

            val currentUser = authUser
            if (currentUser == null || currentUser.isAnonymous) {
                val preAuthLang = AppLanguage.fromCode(localPrefs.localLanguageFallback)
                SakeenahTheme(themeMode = localPrefs.localThemeFallback, palette = localPrefs.colorPalette, designStyle = localPrefs.designStyle) {
                    CompositionLocalProvider(
                        LocalLayoutDirection provides preAuthLang.layoutDirection,
                        LocalStrings provides stringsFor(preAuthLang)
                    ) {
                        AuthScreen(
                            selectedLanguage = preAuthLang,
                            onLanguageSelected = { lang ->
                                scope.launch {
                                    localPrefsStore.setLocalLanguageAndTheme(
                                        language = lang.code,
                                        themeMode = localPrefs.localThemeFallback
                                    )
                                }
                            },
                            onAuthSuccess = {
                                // AuthStateListener updates authUser automatically
                            }
                        )
                    }
                }
            } else {
                key(currentUser.uid) {
                    val vm: SakeenahViewModel = viewModel(
                        key = currentUser.uid,
                        factory = viewModelFactory {
                            initializer {
                                val db = SakeenahDatabase.getInstance(appContext)
                                SakeenahViewModel(
                                    currentUserId = currentUser.uid,
                                    displayName = currentUser.displayName.orEmpty(),
                                    quranRepository = QuranRepository(db),
                                    guestLocalRepository = GuestLocalRepository(db),
                                    userSyncRepository = UserSyncRepository(appContext),
                                    assistantRepository = IslamicAssistantRepository(),
                                    localPrefs = localPrefsStore,
                                    audioPlayer = QuranAudioPlayer(appContext),
                                    connectivityObserver = NetworkConnectivityObserver(appContext)
                                )
                            }
                        }
                    )

                    val profileState by vm.profileState.collectAsStateWithLifecycle()
                    val profile = (profileState as? ResourceState.Success)?.data
                    val activeLanguage = AppLanguage.fromCode(
                        profile?.language ?: localPrefs.localLanguageFallback
                    )
                    val activeTheme = profile?.themeMode ?: localPrefs.localThemeFallback

                    SakeenahTheme(themeMode = activeTheme, palette = localPrefs.colorPalette, designStyle = localPrefs.designStyle) {
                        CompositionLocalProvider(
                            LocalLayoutDirection provides activeLanguage.layoutDirection,
                            LocalStrings provides stringsFor(activeLanguage)
                        ) {
                            SakeenahMainShell(
                                viewModel = vm,
                                activeProfile = profile,
                                activeLanguage = activeLanguage,
                                onSignedOut = {
                                    // AuthStateListener switches back to AuthScreen
                                }
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun SakeenahMainShell(
    viewModel: SakeenahViewModel,
    activeProfile: UserProfile?,
    activeLanguage: AppLanguage,
    onSignedOut: () -> Unit
) {
    val context = LocalContext.current
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current
    val navController = rememberNavController()
    val backStackEntry by navController.currentBackStackEntryAsState()
    val currentRoute = backStackEntry?.destination?.route ?: SakeenahRoutes.HOME

    val surahs by viewModel.surahsState.collectAsStateWithLifecycle()
    val statusBanner by viewModel.statusBanner.collectAsStateWithLifecycle()
    val snackbarHostState = remember { SnackbarHostState() }
    var openReaderOnQuranTab by remember { mutableStateOf(false) }

    LaunchedEffect(statusBanner) {
        val msg = statusBanner
        if (!msg.isNullOrBlank()) {
            snackbarHostState.showSnackbar(msg)
            viewModel.clearStatusBanner()
        }
    }

    LaunchedEffect(
        activeProfile?.notificationsEnabled,
        activeProfile?.latitude,
        activeProfile?.longitude,
        activeProfile?.calculationMethod,
        activeLanguage
    ) {
        val profile = activeProfile ?: return@LaunchedEffect
        val schedule = viewModel.computeSchedule(profile)
        PrayerReminderScheduler.scheduleDailyReminders(
            context = context,
            schedule = schedule,
            language = activeLanguage,
            enabled = profile.notificationsEnabled,
            latitude = profile.latitude,
            longitude = profile.longitude,
            calculationMethodId = profile.calculationMethod
        )
    }

    val primaryNavItems = remember(strings) {
        listOf(
            NavDestinationItem(SakeenahRoutes.HOME, strings.navHome, Icons.Rounded.Home),
            NavDestinationItem(SakeenahRoutes.QURAN, strings.navQuran, Icons.AutoMirrored.Rounded.MenuBook),
            NavDestinationItem(SakeenahRoutes.PRAYER, strings.navPrayer, Icons.Rounded.Explore),
            NavDestinationItem(SakeenahRoutes.ADHKAR, strings.navAdhkar, Icons.Rounded.SelfImprovement),
            NavDestinationItem(SakeenahRoutes.ASSISTANT, strings.navAssistant, Icons.Rounded.AutoAwesome)
        )
    }

    val secondaryRailItems = remember(strings) {
        listOf(
            NavDestinationItem(SakeenahRoutes.KNOWLEDGE, strings.navKnowledge, Icons.Rounded.School),
            NavDestinationItem(SakeenahRoutes.HABITS, strings.navHabits, Icons.Rounded.Spa),
            NavDestinationItem(SakeenahRoutes.SETTINGS, strings.navSettings, Icons.Rounded.Settings)
        )
    }

    fun navigateTo(route: String) {
        if (route != SakeenahRoutes.QURAN) {
            openReaderOnQuranTab = false
        }
        navController.navigate(route) {
            popUpTo(navController.graph.findStartDestination().id) {
                saveState = true
            }
            launchSingleTop = true
            restoreState = true
        }
    }

    LiquidGlassBackground(phase = CelestialPhase.fromHour()) {
        BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
            val useRail = maxWidth >= 680.dp

            Scaffold(
                containerColor = Color.Transparent,
                contentWindowInsets = WindowInsets.safeDrawing,
                snackbarHost = {
                    SnackbarHost(hostState = snackbarHostState) { data ->
                        Snackbar(
                            snackbarData = data,
                            containerColor = glass.glassElevated,
                            contentColor = glass.textPrimary,
                            actionColor = glass.accentGold,
                            shape = RoundedCornerShape(16.dp)
                        )
                    }
                },
                bottomBar = {
                    if (!useRail) {
                        Surface(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 14.dp, vertical = 10.dp)
                                .clip(RoundedCornerShape(26.dp)),
                            shape = RoundedCornerShape(26.dp),
                            color = glass.glassElevated.copy(alpha = if (glass.isDark) 0.88f else 0.94f),
                            border = BorderStroke(1.dp, glass.glassBorder),
                            shadowElevation = 10.dp
                        ) {
                            NavigationBar(
                                containerColor = Color.Transparent,
                                tonalElevation = 0.dp,
                                modifier = Modifier.height(70.dp)
                            ) {
                                primaryNavItems.forEach { item ->
                                    val selected = currentRoute == item.route
                                    NavigationBarItem(
                                        selected = selected,
                                        onClick = { navigateTo(item.route) },
                                        modifier = Modifier.testTag("nav_${item.route}"),
                                        icon = {
                                            Icon(
                                                imageVector = item.icon,
                                                contentDescription = item.label
                                            )
                                        },
                                        label = {
                                            Text(
                                                text = item.label,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis,
                                                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium
                                            )
                                        },
                                        colors = NavigationBarItemDefaults.colors(
                                            selectedIconColor = glass.accentGold,
                                            selectedTextColor = glass.accentGold,
                                            indicatorColor = glass.accentGold.copy(alpha = 0.16f),
                                            unselectedIconColor = glass.textMuted,
                                            unselectedTextColor = glass.textMuted
                                        )
                                    )
                                }
                            }
                        }
                    }
                }
            ) { innerPadding ->
                Row(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                ) {
                    if (useRail) {
                        Surface(
                            modifier = Modifier
                                .fillMaxHeight()
                                .padding(start = 12.dp, top = 12.dp, bottom = 12.dp)
                                .clip(RoundedCornerShape(26.dp)),
                            shape = RoundedCornerShape(26.dp),
                            color = glass.glassElevated.copy(alpha = if (glass.isDark) 0.86f else 0.94f),
                            border = BorderStroke(1.dp, glass.glassBorder)
                        ) {
                            NavigationRail(
                                modifier = Modifier.verticalScroll(rememberScrollState()),
                                containerColor = Color.Transparent,
                                header = {
                                    Spacer(Modifier.height(10.dp))
                                    Icon(
                                        imageVector = Icons.Rounded.Mosque,
                                        contentDescription = strings.appName,
                                        tint = glass.accentGold,
                                        modifier = Modifier.size(28.dp)
                                    )
                                    Spacer(Modifier.height(6.dp))
                                }
                            ) {
                                (primaryNavItems + secondaryRailItems).forEach { item ->
                                    val selected = currentRoute == item.route
                                    NavigationRailItem(
                                        selected = selected,
                                        onClick = { navigateTo(item.route) },
                                        modifier = Modifier.testTag("rail_${item.route}"),
                                        icon = {
                                            Icon(
                                                imageVector = item.icon,
                                                contentDescription = item.label
                                            )
                                        },
                                        label = {
                                            Text(
                                                text = item.label,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis
                                            )
                                        },
                                        colors = NavigationRailItemDefaults.colors(
                                            selectedIconColor = glass.accentGold,
                                            selectedTextColor = glass.accentGold,
                                            indicatorColor = glass.accentGold.copy(alpha = 0.16f),
                                            unselectedIconColor = glass.textMuted,
                                            unselectedTextColor = glass.textMuted
                                        )
                                    )
                                }
                            }
                        }
                    }

                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .fillMaxHeight(),
                        contentAlignment = Alignment.TopCenter
                    ) {
                        NavHost(
                            navController = navController,
                            startDestination = SakeenahRoutes.HOME,
                            modifier = Modifier.widthIn(max = 880.dp).fillMaxSize()
                        ) {
                            composable(SakeenahRoutes.HOME) {
                                HomeDashboardScreen(
                                    viewModel = viewModel,
                                    onNavigateRoute = { route -> navigateTo(route) },
                                    onOpenSurah = { surahNum ->
                                        val expectedCount = surahs.firstOrNull {
                                            it.number == surahNum
                                        }?.ayahCount ?: 7
                                        viewModel.selectSurah(surahNum, expectedCount)
                                        openReaderOnQuranTab = true
                                        navController.navigate(SakeenahRoutes.QURAN) {
                                            popUpTo(navController.graph.findStartDestination().id) {
                                                saveState = true
                                            }
                                            launchSingleTop = true
                                        }
                                    }
                                )
                            }
                            composable(SakeenahRoutes.QURAN) {
                                QuranScreen(
                                    viewModel = viewModel,
                                    initialReaderOpen = openReaderOnQuranTab
                                )
                            }
                            composable(SakeenahRoutes.PRAYER) {
                                PrayerQiblaScreen(viewModel = viewModel)
                            }
                            composable(SakeenahRoutes.ADHKAR) {
                                AdhkarTasbihScreen(viewModel = viewModel)
                            }
                            composable(SakeenahRoutes.KNOWLEDGE) {
                                KnowledgeScreen(viewModel = viewModel)
                            }
                            composable(SakeenahRoutes.ASSISTANT) {
                                AssistantScreen(viewModel = viewModel)
                            }
                            composable(SakeenahRoutes.HABITS) {
                                HabitsScreen(viewModel = viewModel)
                            }
                            composable(SakeenahRoutes.SETTINGS) {
                                SettingsScreen(
                                    viewModel = viewModel,
                                    onSignedOut = onSignedOut
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
