package com.example.ui.viewmodel

import android.util.Log
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.audio.AudioPlaybackState
import com.example.audio.QuranAudioPlayer
import com.example.audio.ReciterOption
import com.example.core.astro.CalculationMethod
import com.example.core.astro.CityPreset
import com.example.core.astro.DailyPrayerSchedule
import com.example.core.astro.NextPrayerInfo
import com.example.core.astro.PrayerCalculator
import com.example.core.astro.PrayerKey
import com.example.core.i18n.AppLanguage
import com.example.core.network.NetworkConnectivityObserver
import com.example.data.local.AyahEntity
import com.example.data.local.DhikrEntity
import com.example.data.local.KnowledgeArticleEntity
import com.example.data.local.LocalHifzProgressEntity
import com.example.data.local.LocalPreferencesDataStore
import com.example.data.local.LocalResearchNoteEntity
import com.example.data.local.LocalUiPrefs
import com.example.data.local.SurahEntity
import com.example.data.model.BookmarkItem
import com.example.data.model.CustomDhikr
import com.example.data.model.HabitLog
import com.example.data.model.KhatmahPlan
import com.example.data.model.UserProfile
import com.example.data.repository.GuestLocalRepository
import com.example.data.repository.IslamicAssistantRepository
import com.example.data.repository.QuranRepository
import com.example.data.repository.UserSyncRepository
import com.example.ui.theme.QuranFontChoice
import com.example.ui.theme.SakeenahDesignStyle
import com.example.ui.theme.SakeenahPalette
import com.google.firebase.firestore.FirebaseFirestoreException
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.TimeoutCancellationException
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

private const val TAG = "SakeenahVM"
private const val STOP_TIMEOUT_MS = 5000L

sealed interface ResourceState<out T> {
    data object Loading : ResourceState<Nothing>
    data class Success<T>(val data: T) : ResourceState<T>
    data class Error(val message: String) : ResourceState<Nothing>
}

sealed interface AssistantStreamState {
    data object Idle : AssistantStreamState
    data object Loading : AssistantStreamState
    data class Streaming(val partialText: String) : AssistantStreamState
    data class Error(val message: String) : AssistantStreamState
}

data class ChatMessage(
    val id: String,
    val role: String, // "user" or "model"
    val text: String,
    val promptContext: String = "",
    val usedDeepThinking: Boolean = false
)

@OptIn(ExperimentalCoroutinesApi::class)
class SakeenahViewModel(
    val currentUserId: String?,
    private val displayName: String,
    private val quranRepository: QuranRepository,
    private val guestLocalRepository: GuestLocalRepository,
    private val userSyncRepository: UserSyncRepository?,
    private val assistantRepository: IslamicAssistantRepository,
    private val localPrefs: LocalPreferencesDataStore,
    private val audioPlayer: QuranAudioPlayer,
    private val connectivityObserver: NetworkConnectivityObserver? = null
) : ViewModel() {

    val isSignedIn: Boolean = !currentUserId.isNullOrBlank() && userSyncRepository != null

    val localUiPrefs: StateFlow<LocalUiPrefs> = localPrefs.prefsFlow
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), LocalUiPrefs())

    val profileState: StateFlow<ResourceState<UserProfile>> =
        if (isSignedIn && currentUserId != null && userSyncRepository != null) {
            userSyncRepository.observeProfile(currentUserId)
                .map<UserProfile?, ResourceState<UserProfile>> { profile ->
                    ResourceState.Success(
                        profile ?: UserProfile(
                            userId = currentUserId,
                            displayName = displayName.ifBlank { "Muslim" }
                        )
                    )
                }
                .unwrapFirestoreErrors("Failed to load profile")
                .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), ResourceState.Loading)
        } else {
            localPrefs.prefsFlow
                .map<LocalUiPrefs, ResourceState<UserProfile>> { prefs ->
                    ResourceState.Success(prefs.toGuestUserProfile())
                }
                .stateIn(
                    viewModelScope,
                    SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS),
                    ResourceState.Success(LocalUiPrefs().toGuestUserProfile())
                )
        }

    val bookmarksState: StateFlow<ResourceState<List<BookmarkItem>>> =
        if (isSignedIn && currentUserId != null && userSyncRepository != null) {
            userSyncRepository.observeBookmarks(currentUserId)
                .map<List<BookmarkItem>, ResourceState<List<BookmarkItem>>> { ResourceState.Success(it) }
                .unwrapFirestoreErrors("Failed to load bookmarks")
                .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), ResourceState.Loading)
        } else {
            guestLocalRepository.observeBookmarks()
                .map<List<BookmarkItem>, ResourceState<List<BookmarkItem>>> { ResourceState.Success(it) }
                .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), ResourceState.Loading)
        }

    val khatmahPlansState: StateFlow<ResourceState<List<KhatmahPlan>>> =
        if (isSignedIn && currentUserId != null && userSyncRepository != null) {
            userSyncRepository.observeKhatmahPlans(currentUserId)
                .map<List<KhatmahPlan>, ResourceState<List<KhatmahPlan>>> { ResourceState.Success(it) }
                .unwrapFirestoreErrors("Failed to load Khatmah plans")
                .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), ResourceState.Loading)
        } else {
            guestLocalRepository.observeKhatmahPlans()
                .map<List<KhatmahPlan>, ResourceState<List<KhatmahPlan>>> { ResourceState.Success(it) }
                .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), ResourceState.Loading)
        }

    val habitLogsState: StateFlow<ResourceState<List<HabitLog>>> =
        if (isSignedIn && currentUserId != null && userSyncRepository != null) {
            userSyncRepository.observeHabitLogs(currentUserId)
                .map<List<HabitLog>, ResourceState<List<HabitLog>>> { ResourceState.Success(it) }
                .unwrapFirestoreErrors("Failed to load habit logs")
                .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), ResourceState.Loading)
        } else {
            guestLocalRepository.observeHabitLogs()
                .map<List<HabitLog>, ResourceState<List<HabitLog>>> { ResourceState.Success(it) }
                .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), ResourceState.Loading)
        }

    val customDhikrsState: StateFlow<ResourceState<List<CustomDhikr>>> =
        if (isSignedIn && currentUserId != null && userSyncRepository != null) {
            userSyncRepository.observeCustomDhikrs(currentUserId)
                .map<List<CustomDhikr>, ResourceState<List<CustomDhikr>>> { ResourceState.Success(it) }
                .unwrapFirestoreErrors("Failed to load custom adhkar")
                .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), ResourceState.Loading)
        } else {
            guestLocalRepository.observeCustomDhikrs()
                .map<List<CustomDhikr>, ResourceState<List<CustomDhikr>>> { ResourceState.Success(it) }
                .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), ResourceState.Loading)
        }

    val hifzProgressState: StateFlow<Map<String, LocalHifzProgressEntity>> =
        guestLocalRepository.observeAllHifzProgress()
            .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), emptyMap())

    val researchNotesState: StateFlow<List<LocalResearchNoteEntity>> =
        guestLocalRepository.observeResearchNotes()
            .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), emptyList())

    val surahsState: StateFlow<List<SurahEntity>> =
        quranRepository.observeAllSurahs()
            .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), emptyList())

    val adhkarState: StateFlow<List<DhikrEntity>> =
        quranRepository.observeAllAdhkar()
            .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), emptyList())

    val knowledgeState: StateFlow<List<KnowledgeArticleEntity>> =
        quranRepository.observeAllKnowledge()
            .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), emptyList())

    private val _selectedSurahNumber = MutableStateFlow(1)
    val selectedSurahNumber: StateFlow<Int> = _selectedSurahNumber.asStateFlow()

    val activeSurahAyahs: StateFlow<List<AyahEntity>> = _selectedSurahNumber
        .flatMapLatest { surahNum -> quranRepository.observeAyahsForSurah(surahNum) }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), emptyList())

    private val _isSurahLoading = MutableStateFlow(false)
    val isSurahLoading: StateFlow<Boolean> = _isSurahLoading.asStateFlow()

    private val _surahLoadError = MutableStateFlow<String?>(null)
    val surahLoadError: StateFlow<String?> = _surahLoadError.asStateFlow()

    private val _quranSearchResults = MutableStateFlow<List<AyahEntity>>(emptyList())
    val quranSearchResults: StateFlow<List<AyahEntity>> = _quranSearchResults.asStateFlow()

    val audioState: StateFlow<AudioPlaybackState> = audioPlayer.state

    private val _tasbihSessionCount = MutableStateFlow(0)
    val tasbihSessionCount: StateFlow<Int> = _tasbihSessionCount.asStateFlow()

    private val _tasbihTarget = MutableStateFlow(33)
    val tasbihTarget: StateFlow<Int> = _tasbihTarget.asStateFlow()

    private val _chatMessages = MutableStateFlow<List<ChatMessage>>(emptyList())
    val chatMessages: StateFlow<List<ChatMessage>> = _chatMessages.asStateFlow()

    private val _assistantState = MutableStateFlow<AssistantStreamState>(AssistantStreamState.Idle)
    val assistantState: StateFlow<AssistantStreamState> = _assistantState.asStateFlow()

    private val _deepThinkingEnabled = MutableStateFlow(false)
    val deepThinkingEnabled: StateFlow<Boolean> = _deepThinkingEnabled.asStateFlow()

    private val _currentTickMinutes = MutableStateFlow(PrayerCalculator.currentMinutesOfDay())
    val currentTickMinutes: StateFlow<Int> = _currentTickMinutes.asStateFlow()

    val isOnline: StateFlow<Boolean> =
        connectivityObserver?.observeOnline()
            ?.stateIn(
                viewModelScope,
                SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS),
                connectivityObserver.isCurrentlyOnline()
            )
            ?: MutableStateFlow(true).asStateFlow()

    val cachedSurahCount: StateFlow<Int> =
        quranRepository.observeCachedSurahCount()
            .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), 0)

    val cachedSurahNumbers: StateFlow<Set<Int>> =
        quranRepository.observeCachedSurahNumbers()
            .map { it.toSet() }
            .stateIn(viewModelScope, SharingStarted.WhileSubscribed(STOP_TIMEOUT_MS), emptySet())

    private val _isPrefetchingOfflinePack = MutableStateFlow(false)
    val isPrefetchingOfflinePack: StateFlow<Boolean> = _isPrefetchingOfflinePack.asStateFlow()

    private val _statusBanner = MutableStateFlow<String?>(null)
    val statusBanner: StateFlow<String?> = _statusBanner.asStateFlow()

    init {
        viewModelScope.launch {
            quranRepository.initializeOfflineCorpus()
        }
        if (isSignedIn && currentUserId != null && userSyncRepository != null) {
            viewModelScope.launch {
                val res = userSyncRepository.ensureUserProfileInitialized(currentUserId, displayName)
                res.onFailure { e ->
                    _statusBanner.value = e.localizedMessage ?: "Cloud sync warning"
                }
            }
        }
        viewModelScope.launch {
            while (true) {
                delay(30_000L)
                _currentTickMinutes.value = PrayerCalculator.currentMinutesOfDay()
            }
        }
    }

    fun todayDateKey(): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        return sdf.format(Date())
    }

    fun clearStatusBanner() {
        _statusBanner.value = null
    }

    fun showStatusMessage(message: String) {
        _statusBanner.value = message
    }

    fun currentLanguage(): AppLanguage {
        val p = (profileState.value as? ResourceState.Success)?.data
        return AppLanguage.fromCode(p?.language ?: localUiPrefs.value.localLanguageFallback)
    }

    fun selectSurah(surahNumber: Int, expectedAyahCount: Int) {
        _selectedSurahNumber.value = surahNumber
        _surahLoadError.value = null
        viewModelScope.launch {
            _isSurahLoading.value = true
            val result = quranRepository.ensureSurahCached(surahNumber, expectedAyahCount)
            result.onFailure { e ->
                _surahLoadError.value = e.localizedMessage ?: "Offline mode — showing cached verses"
            }
            _isSurahLoading.value = false
        }
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateProfileFields(
                    currentUserId,
                    mapOf("lastReadSurah" to surahNumber)
                )
            } else {
                localPrefs.updateGuestProfileFields(lastReadSurah = surahNumber.toLong())
            }
        }
    }

    fun updateLastReadAyah(surahNumber: Int, ayahNumber: Int) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateProfileFields(
                    currentUserId,
                    mapOf("lastReadSurah" to surahNumber, "lastReadAyah" to ayahNumber)
                )
            } else {
                localPrefs.updateGuestProfileFields(
                    lastReadSurah = surahNumber.toLong(),
                    lastReadAyah = ayahNumber.toLong()
                )
            }
        }
    }

    fun searchQuran(query: String) {
        viewModelScope.launch {
            _quranSearchResults.value = quranRepository.searchAyahs(query)
        }
    }

    fun updateAyahHifzMastery(surahNumber: Int, ayahNumber: Int, level: String) {
        viewModelScope.launch {
            guestLocalRepository.updateHifzMastery(surahNumber, ayahNumber, level)
        }
    }

    fun downloadEssentialOfflinePack() {
        if (_isPrefetchingOfflinePack.value) return
        if (!isOnline.value) {
            _statusBanner.value = when (currentLanguage()) {
                AppLanguage.ARABIC -> "الاتصال بالإنترنت مطلوب لتحميل السور الإضافية؛ السور المحفوظة متاحة حالياً."
                AppLanguage.ENGLISH -> "Internet connection required to download additional Surahs; cached content remains available offline."
                AppLanguage.TURKISH -> "Ek sureleri indirmek için internet bağlantısı gerekir; kayıtlı içerikler çevrimdışı kullanılabilir."
            }
            return
        }
        viewModelScope.launch {
            _isPrefetchingOfflinePack.value = true
            try {
                val allSurahs = surahsState.value
                val targetNumbers = (listOf(1, 18, 36, 55, 56, 67) + (78..114).toList()).distinct()
                val targets = targetNumbers.mapNotNull { num ->
                    allSurahs.firstOrNull { it.number == num }?.let { it.number to it.ayahCount }
                }
                val newlyCached = quranRepository.prefetchEssentialOfflineSurahs(targets)
                _statusBanner.value = when (currentLanguage()) {
                    AppLanguage.ARABIC -> if (newlyCached > 0) "تم تجهيز $newlyCached سورة إضافية للقراءة والتفسير دون إنترنت" else "الحزمة الأساسية جاهزة بالكامل للقراءة دون إنترنت"
                    AppLanguage.ENGLISH -> if (newlyCached > 0) "Downloaded $newlyCached essential Surahs for offline reading" else "Essential offline Quran pack is already up to date"
                    AppLanguage.TURKISH -> if (newlyCached > 0) "$newlyCached temel sure çevrimdışı okuma için indirildi" else "Temel çevrimdışı Kur'an paketi zaten güncel"
                }
            } finally {
                _isPrefetchingOfflinePack.value = false
            }
        }
    }

    fun playAyah(surahNumber: Int, ayah: AyahEntity) {
        if (!isOnline.value) {
            val msg = offlineAudioNotice()
            audioPlayer.reportError(msg)
            _statusBanner.value = msg
            return
        }
        val reciter = localUiPrefs.value.reciter
        val url = quranRepository.audioUrlForAyah(ayah.globalNumber, reciter)
        audioPlayer.playAyah(surahNumber, ayah.ayahNumber, url)
    }

    fun playSurahFrom(surahNumber: Int, ayahs: List<AyahEntity>, startIndex: Int) {
        if (!isOnline.value) {
            val msg = offlineAudioNotice()
            audioPlayer.reportError(msg)
            _statusBanner.value = msg
            return
        }
        val reciter = localUiPrefs.value.reciter
        val queue = ayahs.map { it.ayahNumber to quranRepository.audioUrlForAyah(it.globalNumber, reciter) }
        audioPlayer.playQueueFrom(surahNumber, queue, startIndex)
    }

    private fun offlineAudioNotice(): String = when (currentLanguage()) {
        AppLanguage.ARABIC -> "التلاوة الصوتية تتطلب اتصالاً بالإنترنت؛ المصحف والأذكار متاحان دون إنترنت."
        AppLanguage.ENGLISH -> "Audio streaming requires internet; Quran script & Adhkar remain available offline."
        AppLanguage.TURKISH -> "Sesli tilavet internet gerektirir; Mushaf ve zikirler çevrimdışı erişilebilir."
    }

    fun toggleAudioPlayPause() = audioPlayer.togglePlayPause()
    fun stopAudio() = audioPlayer.stop()
    fun setAudioRepeat(count: Int) = audioPlayer.setRepeatTarget(count)

    fun setReciter(reciter: ReciterOption) {
        audioPlayer.setReciter(reciter)
        viewModelScope.launch { localPrefs.setReciter(reciter) }
    }

    fun setQuranFont(choice: QuranFontChoice) {
        viewModelScope.launch { localPrefs.setQuranFont(choice) }
    }

    fun setShowTranslation(show: Boolean) {
        viewModelScope.launch { localPrefs.setShowTranslation(show) }
    }

    fun setShowTafsirInline(show: Boolean) {
        viewModelScope.launch { localPrefs.setShowTafsirInline(show) }
    }

    fun setHomeCardVisibility(card: String, visible: Boolean) {
        viewModelScope.launch { localPrefs.setHomeCardVisibility(card, visible) }
    }

    fun setFridayReminder(enabled: Boolean) {
        viewModelScope.launch { localPrefs.setFridayReminder(enabled) }
    }

    fun updateLanguage(language: AppLanguage) {
        viewModelScope.launch {
            val theme = localUiPrefs.value.localThemeFallback
            localPrefs.setLocalLanguageAndTheme(language.code, theme)
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateProfileFields(currentUserId, mapOf("language" to language.code))
                    .onFailure { _statusBanner.value = it.localizedMessage }
            }
        }
    }

    fun updateThemeMode(mode: String) {
        viewModelScope.launch {
            val lang = currentLanguage().code
            localPrefs.setLocalLanguageAndTheme(lang, mode)
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                val cloudSafeMode = if (mode == "quiet_night") "dark" else mode
                userSyncRepository.updateProfileFields(currentUserId, mapOf("themeMode" to cloudSafeMode))
                    .onFailure { _statusBanner.value = it.localizedMessage }
            }
        }
    }

    fun setColorPalette(palette: SakeenahPalette) {
        viewModelScope.launch { localPrefs.setColorPalette(palette) }
    }

    fun setDesignStyle(style: SakeenahDesignStyle) {
        viewModelScope.launch { localPrefs.setDesignStyle(style) }
    }

    fun updateCalculationMethod(method: CalculationMethod) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateProfileFields(currentUserId, mapOf("calculationMethod" to method.id))
                    .onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                localPrefs.updateGuestProfileFields(calculationMethod = method.id)
            }
        }
    }

    fun updateCityPreset(city: CityPreset) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateProfileFields(
                    currentUserId,
                    mapOf(
                        "cityName" to city.nameEn,
                        "latitude" to city.latitude,
                        "longitude" to city.longitude,
                        "calculationMethod" to city.defaultMethod.id
                    )
                ).onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                localPrefs.updateGuestProfileFields(
                    cityName = city.nameEn,
                    latitude = city.latitude,
                    longitude = city.longitude,
                    calculationMethod = city.defaultMethod.id
                )
            }
        }
    }

    fun updateCoordinates(cityName: String, latitude: Double, longitude: Double) {
        val safeCity = cityName.take(100).ifBlank { "Current Location" }
        val safeLat = latitude.coerceIn(-90.0, 90.0)
        val safeLng = longitude.coerceIn(-180.0, 180.0)
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateProfileFields(
                    currentUserId,
                    mapOf(
                        "cityName" to safeCity,
                        "latitude" to safeLat,
                        "longitude" to safeLng
                    )
                ).onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                localPrefs.updateGuestProfileFields(
                    cityName = safeCity,
                    latitude = safeLat,
                    longitude = safeLng
                )
            }
        }
    }

    fun updateNotificationsEnabled(enabled: Boolean) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateProfileFields(
                    currentUserId,
                    mapOf("notificationsEnabled" to enabled)
                ).onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                localPrefs.updateGuestProfileFields(notificationsEnabled = enabled)
            }
        }
    }

    fun updateDailyQuranGoal(pages: Int) {
        val safePages = pages.coerceIn(1, 100)
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateProfileFields(
                    currentUserId,
                    mapOf("dailyQuranGoalPages" to safePages)
                ).onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                localPrefs.updateGuestProfileFields(dailyQuranGoalPages = safePages.toLong())
            }
        }
    }

    fun addBookmark(
        itemType: String,
        title: String,
        subtitle: String,
        surahNumber: Int = 0,
        ayahNumber: Int = 0,
        referenceId: String,
        note: String? = null
    ) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.addBookmark(
                    currentUserId, itemType, title, subtitle, surahNumber, ayahNumber, referenceId, note
                ).onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                guestLocalRepository.addBookmark(
                    itemType, title, subtitle, surahNumber, ayahNumber, referenceId, note
                )
            }
        }
    }

    fun deleteBookmark(bookmarkId: String) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.deleteBookmark(currentUserId, bookmarkId)
                    .onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                guestLocalRepository.deleteBookmark(bookmarkId)
            }
        }
    }

    fun createKhatmahPlan(title: String, planType: String, targetDays: Int, totalPages: Int = 604) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.createKhatmahPlan(currentUserId, title, planType, targetDays, totalPages)
                    .onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                guestLocalRepository.createKhatmahPlan(title, planType, targetDays, totalPages)
            }
        }
    }

    fun advanceKhatmahPlan(plan: KhatmahPlan, addPages: Int) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.advanceKhatmahPlan(currentUserId, plan, addPages)
                    .onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                guestLocalRepository.advanceKhatmahPlan(plan, addPages)
            }
        }
    }

    fun deleteKhatmahPlan(planId: String) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.deleteKhatmahPlan(currentUserId, planId)
                    .onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                guestLocalRepository.deleteKhatmahPlan(planId)
            }
        }
    }

    fun toggleTodayPrayer(key: PrayerKey) {
        val current = todayHabitLogOrDefault()
        val updated = when (key) {
            PrayerKey.FAJR -> current.copy(fajrDone = !current.fajrDone)
            PrayerKey.DHUHR -> current.copy(dhuhrDone = !current.dhuhrDone)
            PrayerKey.ASR -> current.copy(asrDone = !current.asrDone)
            PrayerKey.MAGHRIB -> current.copy(maghribDone = !current.maghribDone)
            PrayerKey.ISHA -> current.copy(ishaDone = !current.ishaDone)
            PrayerKey.SUNRISE -> return
        }
        saveTodayHabit(updated)
    }

    fun toggleMorningAdhkar() {
        val current = todayHabitLogOrDefault()
        saveTodayHabit(current.copy(morningAdhkarDone = !current.morningAdhkarDone))
    }

    fun toggleEveningAdhkar() {
        val current = todayHabitLogOrDefault()
        saveTodayHabit(current.copy(eveningAdhkarDone = !current.eveningAdhkarDone))
    }

    fun toggleCharityDeed() {
        val current = todayHabitLogOrDefault()
        saveTodayHabit(current.copy(charityOrGoodDeed = !current.charityOrGoodDeed))
    }

    fun addQuranPagesReadToday(delta: Int) {
        val current = todayHabitLogOrDefault()
        val next = (current.quranPagesRead + delta).coerceIn(0L, 604L)
        saveTodayHabit(current.copy(quranPagesRead = next))
    }

    fun incrementTasbih() {
        _tasbihSessionCount.value += 1
        val current = todayHabitLogOrDefault()
        saveTodayHabit(current.copy(tasbihCount = current.tasbihCount + 1L))
        val profile = (profileState.value as? ResourceState.Success)?.data
        val total = (profile?.tasbihTotalCount ?: 0L) + 1L
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateProfileFields(
                    currentUserId,
                    mapOf("tasbihTotalCount" to total)
                )
            } else {
                localPrefs.updateGuestProfileFields(tasbihTotalCount = total)
            }
        }
    }

    fun resetTasbihSession() {
        _tasbihSessionCount.value = 0
    }

    fun setTasbihTarget(target: Int) {
        _tasbihTarget.value = target.coerceIn(1, 10000)
    }

    fun addCustomDhikr(arabicText: String, sourceNote: String, targetCount: Int) {
        if (arabicText.isBlank()) return
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.addCustomDhikr(currentUserId, arabicText, sourceNote, targetCount)
                    .onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                guestLocalRepository.addCustomDhikr(arabicText, sourceNote, targetCount)
            }
        }
    }

    fun incrementCustomDhikr(dhikr: CustomDhikr) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.updateCustomDhikrCount(currentUserId, dhikr.id, dhikr.currentCount + 1L)
                    .onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                guestLocalRepository.updateCustomDhikrCount(dhikr.id, dhikr.currentCount + 1L)
            }
        }
    }

    fun deleteCustomDhikr(dhikrId: String) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.deleteCustomDhikr(currentUserId, dhikrId)
                    .onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                guestLocalRepository.deleteCustomDhikr(dhikrId)
            }
        }
    }

    fun setDeepThinkingEnabled(enabled: Boolean) {
        _deepThinkingEnabled.value = enabled
    }

    fun saveResearchNote(prompt: String, answer: String, usedDeepThinking: Boolean) {
        viewModelScope.launch {
            guestLocalRepository.saveResearchNote(prompt, answer, usedDeepThinking)
            _statusBanner.value = when (currentLanguage()) {
                AppLanguage.ARABIC -> "تم حفظ البحث في الأرشيف المحلي"
                AppLanguage.ENGLISH -> "Saved to Research Archive"
                AppLanguage.TURKISH -> "Araştırma arşivine kaydedildi"
            }
        }
    }

    fun deleteResearchNote(id: String) {
        viewModelScope.launch {
            guestLocalRepository.deleteResearchNote(id)
        }
    }

    fun sendAssistantMessage(prompt: String) {
        val trimmed = prompt.trim()
        if (trimmed.isEmpty()) return
        val useThinking = _deepThinkingEnabled.value
        val language = currentLanguage()
        val historySnapshot = _chatMessages.value.map { it.role to it.text }

        val userMsg = ChatMessage(
            id = "u_${System.currentTimeMillis()}",
            role = "user",
            text = trimmed,
            usedDeepThinking = useThinking
        )
        _chatMessages.value = _chatMessages.value + userMsg
        _assistantState.value = AssistantStreamState.Loading

        viewModelScope.launch {
            try {
                val matchingAyahs = quranRepository.searchAyahs(trimmed).take(4)
                val matchingKnowledge = quranRepository.searchKnowledge(trimmed).take(3)
                val localContext = buildString {
                    matchingAyahs.forEach { a ->
                        append("Quran ${a.surahNumber}:${a.ayahNumber}: ${a.uthmaniText} | Tafsir: ${a.tafsirAr}\n")
                    }
                    matchingKnowledge.forEach { k ->
                        append("Library [${k.category}] ${k.titleAr}: ${k.summaryAr} (Sources: ${k.sources}; Status: ${k.consensusStatus})\n")
                    }
                }

                var latestReply = ""
                assistantRepository.streamResponse(
                    userPrompt = trimmed,
                    history = historySnapshot,
                    language = language,
                    useDeepThinking = useThinking,
                    localLibraryContext = localContext
                ).collect { accumulated ->
                    latestReply = accumulated
                    _assistantState.value = AssistantStreamState.Streaming(accumulated)
                }

                if (latestReply.isNotBlank()) {
                    _chatMessages.value = _chatMessages.value + ChatMessage(
                        id = "m_${System.currentTimeMillis()}",
                        role = "model",
                        text = latestReply,
                        promptContext = trimmed,
                        usedDeepThinking = useThinking
                    )
                    _assistantState.value = AssistantStreamState.Idle
                } else {
                    _assistantState.value = AssistantStreamState.Error("Model returned an empty response.")
                }
            } catch (e: TimeoutCancellationException) {
                Log.e(TAG, "AI Assistant timed out", e)
                _assistantState.value = AssistantStreamState.Error(
                    "Request timed out. Please retry or switch off Deep Thinking for a faster reply."
                )
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.e(TAG, "AI Assistant failed", e)
                _assistantState.value = AssistantStreamState.Error(
                    e.localizedMessage ?: "Assistant request failed."
                )
            }
        }
    }

    fun computeSchedule(profile: UserProfile): DailyPrayerSchedule {
        return PrayerCalculator.calculateToday(
            latitude = profile.latitude,
            longitude = profile.longitude,
            method = CalculationMethod.fromId(profile.calculationMethod),
            calendar = Calendar.getInstance()
        )
    }

    fun computeNextPrayer(schedule: DailyPrayerSchedule): NextPrayerInfo {
        return PrayerCalculator.nextPrayer(schedule, _currentTickMinutes.value)
    }

    fun todayHabitLogOrDefault(): HabitLog {
        val key = todayDateKey()
        val list = (habitLogsState.value as? ResourceState.Success)?.data.orEmpty()
        return list.firstOrNull { it.dateKey == key } ?: HabitLog(
            id = key,
            userId = currentUserId ?: "guest_local",
            dateKey = key
        )
    }

    private fun saveTodayHabit(log: HabitLog) {
        viewModelScope.launch {
            if (isSignedIn && currentUserId != null && userSyncRepository != null) {
                userSyncRepository.upsertHabitLog(currentUserId, log)
                    .onFailure { _statusBanner.value = it.localizedMessage }
            } else {
                guestLocalRepository.upsertHabitLog(log)
            }
        }
    }

    private fun <T> Flow<ResourceState<T>>.unwrapFirestoreErrors(
        fallbackMsg: String
    ): Flow<ResourceState<T>> = catch { error ->
        val firestoreError = generateSequence(error) { it.cause }
            .filterIsInstance<FirebaseFirestoreException>()
            .firstOrNull()
        if (firestoreError == null && error is CancellationException) throw error
        val rootError = firestoreError ?: error
        Log.w(TAG, fallbackMsg, rootError)
        emit(ResourceState.Error(rootError.localizedMessage ?: fallbackMsg))
    }

    override fun onCleared() {
        super.onCleared()
        audioPlayer.stop()
    }
}
