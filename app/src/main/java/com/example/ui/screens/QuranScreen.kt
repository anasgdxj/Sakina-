package com.example.ui.screens

import android.content.Intent
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.automirrored.rounded.MenuBook
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.BookmarkAdd
import androidx.compose.material.icons.rounded.BookmarkRemove
import androidx.compose.material.icons.rounded.CloudDownload
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.Fullscreen
import androidx.compose.material.icons.rounded.FullscreenExit
import androidx.compose.material.icons.rounded.OfflinePin
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Repeat
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Share
import androidx.compose.material.icons.rounded.Stop
import androidx.compose.material.icons.rounded.Verified
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.R
import com.example.audio.ReciterOption
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.data.local.AyahEntity
import com.example.data.local.SurahEntity
import com.example.data.model.UserProfile
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.CelestialIndigo
import com.example.ui.theme.CelestialSky
import com.example.ui.theme.GoldLuminous
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.SapphireVoid
import com.example.ui.theme.SemanticWarning
import com.example.ui.theme.quranFontFamily
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun QuranScreen(
    viewModel: SakeenahViewModel,
    initialReaderOpen: Boolean = false
) {
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current
    val surahs by viewModel.surahsState.collectAsStateWithLifecycle()
    val bookmarksState by viewModel.bookmarksState.collectAsStateWithLifecycle()
    val plansState by viewModel.khatmahPlansState.collectAsStateWithLifecycle()
    val hifzMap by viewModel.hifzProgressState.collectAsStateWithLifecycle()
    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val searchResults by viewModel.quranSearchResults.collectAsStateWithLifecycle()
    val isOnline by viewModel.isOnline.collectAsStateWithLifecycle()
    val cachedSurahCount by viewModel.cachedSurahCount.collectAsStateWithLifecycle()
    val cachedSurahNumbers by viewModel.cachedSurahNumbers.collectAsStateWithLifecycle()
    val isPrefetchingOffline by viewModel.isPrefetchingOfflinePack.collectAsStateWithLifecycle()

    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
    val language = AppLanguage.fromCode(profile.language)

    var isReaderOpen by remember(initialReaderOpen) { mutableStateOf(initialReaderOpen) }
    var activeTab by remember { mutableIntStateOf(0) } // 0=Surahs, 1=Juz, 2=Bookmarks, 3=Khatmah & Hifz
    var searchQuery by remember { mutableStateOf("") }
    var showCreatePlanDialog by remember { mutableStateOf(false) }

    val quickTopicTags = remember(language) {
        when (language) {
            AppLanguage.ARABIC -> listOf("الرحمة", "الصبر", "الدعاء", "ذكر الله", "التوكل")
            AppLanguage.ENGLISH -> listOf("Mercy", "Patience", "Prayer", "Remembrance", "Trust")
            AppLanguage.TURKISH -> listOf("Rahmet", "Sabır", "Dua", "Zikir", "Tevekkül")
        }
    }

    if (isReaderOpen) {
        BackHandler { isReaderOpen = false }
        QuranReaderView(
            viewModel = viewModel,
            surahs = surahs,
            language = language,
            onBack = { isReaderOpen = false }
        )
        return
    }

    if (showCreatePlanDialog) {
        CreateKhatmahPlanDialog(
            onDismiss = { showCreatePlanDialog = false },
            onConfirm = { title, type, days ->
                viewModel.createKhatmahPlan(title, type, days)
                showCreatePlanDialog = false
            }
        )
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            LiquidGlassCard(isGoldAccented = true, contentPadding = 0.dp) {
                Box(modifier = Modifier.fillMaxWidth()) {
                    Image(
                        painter = painterResource(id = R.drawable.img_quran_illumination),
                        contentDescription = null,
                        modifier = Modifier.matchParentSize(),
                        contentScale = ContentScale.Crop,
                        alpha = if (glass.isDark) 0.42f else 0.16f
                    )
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(18.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Verified,
                                contentDescription = null,
                                tint = glass.accentGold,
                                modifier = Modifier.size(16.dp)
                            )
                            Text(
                                text = strings.uthmaniVerifiedNote,
                                style = MaterialTheme.typography.labelMedium,
                                color = glass.accentGold
                            )
                        }
                        Text(
                            text = strings.quranTitle,
                            style = MaterialTheme.typography.headlineLarge,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.Bold
                        )
                        val lastSurah = surahs.firstOrNull { it.number == profile.lastReadSurah.toInt() }
                        FlowRow(
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            LiquidGlassPill(
                                text = "${strings.resumeLastRead}: ${lastSurah?.nameAr ?: "الفاتحة"} (${profile.lastReadAyah})",
                                icon = Icons.AutoMirrored.Rounded.MenuBook,
                                selected = true,
                                onClick = {
                                    val target = lastSurah ?: surahs.firstOrNull()
                                    if (target != null) {
                                        viewModel.selectSurah(target.number, target.ayahCount)
                                        isReaderOpen = true
                                    }
                                }
                            )
                            LiquidGlassPill(
                                text = when (language) {
                                    AppLanguage.ARABIC -> if (isPrefetchingOffline) "جاري التحميل..." else "حفظ للعمل دون إنترنت ($cachedSurahCount/114)"
                                    AppLanguage.ENGLISH -> if (isPrefetchingOffline) "Caching..." else "Offline Ready ($cachedSurahCount/114)"
                                    AppLanguage.TURKISH -> if (isPrefetchingOffline) "İndiriliyor..." else "Çevrimdışı ($cachedSurahCount/114)"
                                },
                                icon = if (isOnline) Icons.Rounded.CloudDownload else Icons.Rounded.OfflinePin,
                                selected = !isOnline || cachedSurahCount >= 40,
                                onClick = { viewModel.downloadEssentialOfflinePack() },
                                modifier = Modifier.testTag("quran_offline_pack_pill")
                            )
                        }
                    }
                }
            }
        }

        // Search field + Topic Quick Pills
        item {
            OutlinedTextField(
                value = searchQuery,
                onValueChange = {
                    searchQuery = it
                    viewModel.searchQuran(it)
                },
                placeholder = { Text(strings.searchQuranHint) },
                leadingIcon = { Icon(Icons.Rounded.Search, contentDescription = null) },
                singleLine = true,
                shape = RoundedCornerShape(18.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("quran_search_input")
            )
            Spacer(Modifier.height(8.dp))
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(quickTopicTags) { topic ->
                    LiquidGlassPill(
                        text = topic,
                        selected = searchQuery == topic,
                        onClick = {
                            val next = if (searchQuery == topic) "" else topic
                            searchQuery = next
                            viewModel.searchQuran(next)
                        }
                    )
                }
            }
        }

        if (searchQuery.isNotBlank()) {
            val matchingSurahs = surahs.filter {
                it.nameAr.contains(searchQuery, ignoreCase = true) ||
                    it.nameEn.contains(searchQuery, ignoreCase = true) ||
                    it.nameTr.contains(searchQuery, ignoreCase = true) ||
                    it.number.toString() == searchQuery.trim()
            }
            items(matchingSurahs, key = { "search_surah_${it.number}" }) { surah ->
                SurahListRow(
                    surah = surah,
                    language = language,
                    isOfflineCached = surah.number in cachedSurahNumbers,
                    onClick = {
                        viewModel.selectSurah(surah.number, surah.ayahCount)
                        isReaderOpen = true
                    }
                )
            }
            items(searchResults, key = { "search_ayah_${it.id}" }) { ayah ->
                LiquidGlassCard(
                    onClick = {
                        val surah = surahs.firstOrNull { it.number == ayah.surahNumber }
                        viewModel.selectSurah(ayah.surahNumber, surah?.ayahCount ?: 7)
                        isReaderOpen = true
                    }
                ) {
                    StatusBadge("${ayah.surahNumber}:${ayah.ayahNumber}", glass.accentGold)
                    Spacer(Modifier.height(6.dp))
                    Text(
                        text = ayah.uthmaniText,
                        fontFamily = quranFontFamily(viewModel.localUiPrefs.value.quranFont),
                        fontSize = 20.sp,
                        color = glass.textPrimary
                    )
                    if (ayah.translationEn.isNotBlank()) {
                        Spacer(Modifier.height(4.dp))
                        Text(
                            text = if (language == AppLanguage.TURKISH) ayah.translationTr else ayah.translationEn,
                            style = MaterialTheme.typography.bodyMedium,
                            color = glass.textSecondary
                        )
                    }
                }
            }
        } else {
            item {
                LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    val tabs = listOf(strings.surahsTab, strings.juzTab, strings.bookmarksTab, strings.khatmahTab)
                    itemsIndexed(tabs) { idx, label ->
                        LiquidGlassPill(
                            text = label,
                            selected = activeTab == idx,
                            onClick = { activeTab = idx },
                            modifier = Modifier.testTag("quran_tab_$idx")
                        )
                    }
                }
            }

            when (activeTab) {
                0 -> {
                    items(surahs, key = { it.number }) { surah ->
                        SurahListRow(
                            surah = surah,
                            language = language,
                            isOfflineCached = surah.number in cachedSurahNumbers,
                            onClick = {
                                viewModel.selectSurah(surah.number, surah.ayahCount)
                                isReaderOpen = true
                            }
                        )
                    }
                }

                1 -> {
                    items((1..30).toList(), key = { "juz_$it" }) { juzNum ->
                        val startSurah = surahs.firstOrNull { it.juzStart == juzNum }
                            ?: surahs.lastOrNull { it.juzStart <= juzNum }
                        LiquidGlassCard(
                            onClick = {
                                if (startSurah != null) {
                                    viewModel.selectSurah(startSurah.number, startSurah.ayahCount)
                                    isReaderOpen = true
                                }
                            }
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    text = "${strings.juzTab} $juzNum",
                                    style = MaterialTheme.typography.titleMedium,
                                    color = glass.textPrimary,
                                    fontWeight = FontWeight.Bold
                                )
                                if (startSurah != null) {
                                    StatusBadge(
                                        label = "${startSurah.nameAr} • p.${startSurah.pageStart}",
                                        accentColor = glass.accentGold
                                    )
                                }
                            }
                        }
                    }
                }

                2 -> {
                    val bookmarks = (bookmarksState as? ResourceState.Success)?.data.orEmpty()
                        .filter { it.itemType == "QURAN_AYAH" }
                    if (bookmarks.isEmpty()) {
                        item {
                            LiquidGlassCard {
                                Text(
                                    text = when (language) {
                                        AppLanguage.ARABIC -> "لا توجد علامات مرجعية محفوظة بعد. افتح أي سورة لإضافة آية."
                                        AppLanguage.ENGLISH -> "No Quran bookmarks saved yet. Open any Surah to bookmark an Ayah."
                                        AppLanguage.TURKISH -> "Henüz yer imi kaydedilmedi. Bir sure açarak ayet ekleyebilirsiniz."
                                    },
                                    style = MaterialTheme.typography.bodyLarge,
                                    color = glass.textSecondary
                                )
                            }
                        }
                    } else {
                        items(bookmarks, key = { it.id }) { bm ->
                            LiquidGlassCard(
                                onClick = {
                                    val s = surahs.firstOrNull { it.number == bm.surahNumber.toInt() }
                                    viewModel.selectSurah(bm.surahNumber.toInt().coerceIn(1, 114), s?.ayahCount ?: 7)
                                    isReaderOpen = true
                                }
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text(
                                            text = bm.title,
                                            style = MaterialTheme.typography.titleMedium,
                                            color = glass.accentGold,
                                            fontWeight = FontWeight.Bold
                                        )
                                        Text(
                                            text = bm.subtitle,
                                            style = MaterialTheme.typography.bodyMedium,
                                            color = glass.textSecondary
                                        )
                                    }
                                    IconButton(
                                        onClick = { viewModel.deleteBookmark(bm.id) },
                                        modifier = Modifier.minimumInteractiveComponentSize()
                                    ) {
                                        Icon(
                                            imageVector = Icons.Rounded.BookmarkRemove,
                                            contentDescription = "Remove bookmark",
                                            tint = glass.textMuted
                                        )
                                    }
                                }
                            }
                        }
                    }
                }

                3 -> {
                    // Spaced Repetition Hifz Summary Card
                    item {
                        val now = System.currentTimeMillis()
                        val masteredCount = hifzMap.values.count { it.masteryLevel == "MASTERED" }
                        val reviewingCount = hifzMap.values.count { it.masteryLevel == "REVIEWING" }
                        val dueCount = hifzMap.values.count { it.nextReviewAtMs <= now }
                        LiquidGlassCard(isGoldAccented = true) {
                            Text(
                                text = when (language) {
                                    AppLanguage.ARABIC -> "مراجعة الحفظ بالتكرار المتباعد"
                                    AppLanguage.ENGLISH -> "Spaced Repetition Hifz Review"
                                    AppLanguage.TURKISH -> "Aralıklı Tekrar Ezber Takibi"
                                },
                                style = MaterialTheme.typography.titleMedium,
                                color = glass.accentGold,
                                fontWeight = FontWeight.Bold
                            )
                            Spacer(Modifier.height(8.dp))
                            FlowRow(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                                verticalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                StatusBadge(
                                    label = when (language) {
                                        AppLanguage.ARABIC -> "متقن: $masteredCount"
                                        AppLanguage.ENGLISH -> "Mastered: $masteredCount"
                                        AppLanguage.TURKISH -> "Sağlam: $masteredCount"
                                    },
                                    accentColor = CelestialSky
                                )
                                StatusBadge(
                                    label = when (language) {
                                        AppLanguage.ARABIC -> "قيد التثبيت: $reviewingCount"
                                        AppLanguage.ENGLISH -> "Reviewing: $reviewingCount"
                                        AppLanguage.TURKISH -> "Tekrarda: $reviewingCount"
                                    },
                                    accentColor = CelestialIndigo
                                )
                                StatusBadge(
                                    label = when (language) {
                                        AppLanguage.ARABIC -> "مستحق الآن: $dueCount"
                                        AppLanguage.ENGLISH -> "Due: $dueCount"
                                        AppLanguage.TURKISH -> "Bekleyen: $dueCount"
                                    },
                                    accentColor = if (dueCount > 0) SemanticWarning else glass.accentGold
                                )
                            }
                        }
                    }

                    item {
                        Button(
                            onClick = { showCreatePlanDialog = true },
                            colors = ButtonDefaults.buttonColors(
                                containerColor = GoldLuminous,
                                contentColor = SapphireVoid
                            ),
                            shape = RoundedCornerShape(16.dp),
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(50.dp)
                                .testTag("create_khatmah_button")
                        ) {
                            Icon(Icons.Rounded.Add, contentDescription = null)
                            Spacer(Modifier.width(8.dp))
                            Text(strings.createKhatmahPlan, fontWeight = FontWeight.Bold)
                        }
                    }

                    val plans = (plansState as? ResourceState.Success)?.data.orEmpty()
                    items(plans, key = { it.id }) { plan ->
                        val ratio = (plan.completedPages.toFloat() / plan.totalPages.coerceAtLeast(1L)).coerceIn(0f, 1f)
                        LiquidGlassCard(isGoldAccented = plan.status == "COMPLETED") {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(
                                        text = plan.title,
                                        style = MaterialTheme.typography.titleMedium,
                                        color = glass.textPrimary,
                                        fontWeight = FontWeight.Bold
                                    )
                                    Text(
                                        text = "${plan.completedPages} / ${plan.totalPages} pages • ${plan.dailyTargetPages}/day",
                                        style = MaterialTheme.typography.bodyMedium,
                                        color = glass.textSecondary
                                    )
                                }
                                StatusBadge(
                                    label = plan.status,
                                    accentColor = if (plan.status == "COMPLETED") CelestialSky else glass.accentGold
                                )
                            }
                            Spacer(Modifier.height(10.dp))
                            LinearProgressIndicator(
                                progress = { ratio },
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(8.dp)
                                    .clip(RoundedCornerShape(50)),
                                color = glass.accentGold,
                                trackColor = glass.glassBorder
                            )
                            Spacer(Modifier.height(10.dp))
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                if (plan.status != "COMPLETED") {
                                    LiquidGlassPill(
                                        text = "+${plan.dailyTargetPages} pages",
                                        selected = true,
                                        onClick = {
                                            viewModel.advanceKhatmahPlan(plan, plan.dailyTargetPages.toInt())
                                        }
                                    )
                                } else {
                                    Spacer(Modifier.width(1.dp))
                                }
                                IconButton(onClick = { viewModel.deleteKhatmahPlan(plan.id) }) {
                                    Icon(Icons.Rounded.Delete, contentDescription = "Delete plan", tint = glass.textMuted)
                                }
                            }
                        }
                    }
                }
            }
        }

        item { Spacer(Modifier.height(84.dp)) }
    }
}

@Composable
private fun SurahListRow(
    surah: SurahEntity,
    language: AppLanguage,
    isOfflineCached: Boolean = false,
    onClick: () -> Unit
) {
    val glass = LocalSakeenahGlass.current
    LiquidGlassCard(onClick = onClick, contentPadding = 14.dp) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .background(glass.accentGold.copy(alpha = 0.16f)),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = surah.number.toString(),
                    style = MaterialTheme.typography.labelLarge,
                    color = glass.accentGold,
                    fontWeight = FontWeight.Bold
                )
            }
            Spacer(Modifier.width(12.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = when (language) {
                        AppLanguage.ARABIC -> "سورة ${surah.nameAr}"
                        AppLanguage.ENGLISH -> "${surah.nameEn} (${surah.nameAr})"
                        AppLanguage.TURKISH -> "${surah.nameTr} (${surah.nameAr})"
                    },
                    style = MaterialTheme.typography.titleMedium,
                    color = glass.textPrimary,
                    fontWeight = FontWeight.Bold
                )
                Text(
                    text = "${surah.revelationType} • ${surah.ayahCount} Ayahs • Juz ${surah.juzStart} • p.${surah.pageStart}",
                    style = MaterialTheme.typography.bodyMedium,
                    color = glass.textSecondary
                )
            }
            if (isOfflineCached) {
                Icon(
                    imageVector = Icons.Rounded.OfflinePin,
                    contentDescription = "Available offline",
                    tint = CelestialSky,
                    modifier = Modifier.size(18.dp)
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun QuranReaderView(
    viewModel: SakeenahViewModel,
    surahs: List<SurahEntity>,
    language: AppLanguage,
    onBack: () -> Unit
) {
    val context = LocalContext.current
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current
    val selectedSurahNumber by viewModel.selectedSurahNumber.collectAsStateWithLifecycle()
    val ayahs by viewModel.activeSurahAyahs.collectAsStateWithLifecycle()
    val isLoading by viewModel.isSurahLoading.collectAsStateWithLifecycle()
    val loadError by viewModel.surahLoadError.collectAsStateWithLifecycle()
    val localPrefs by viewModel.localUiPrefs.collectAsStateWithLifecycle()
    val audioState by viewModel.audioState.collectAsStateWithLifecycle()
    val hifzMap by viewModel.hifzProgressState.collectAsStateWithLifecycle()

    val surah = surahs.firstOrNull { it.number == selectedSurahNumber }
    var fontSizeSp by remember { mutableFloatStateOf(24f) }
    var zenMode by remember { mutableStateOf(false) }
    var selectedAyahForTafsir by remember { mutableStateOf<AyahEntity?>(null) }

    if (selectedAyahForTafsir != null) {
        val a = selectedAyahForTafsir!!
        ModalBottomSheet(
            onDismissRequest = { selectedAyahForTafsir = null },
            containerColor = glass.glassElevated
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .navigationBarsPadding()
                    .padding(24.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text(
                    text = "${strings.tafsir} — ${surah?.nameAr ?: ""} (${a.ayahNumber})",
                    style = MaterialTheme.typography.titleLarge,
                    color = glass.accentGold,
                    fontWeight = FontWeight.Bold
                )
                Text(
                    text = a.uthmaniText,
                    fontFamily = quranFontFamily(localPrefs.quranFont),
                    fontSize = 24.sp,
                    lineHeight = 42.sp,
                    color = glass.textPrimary
                )
                HorizontalDivider(color = glass.glassBorder)
                Text(
                    text = a.tafsirAr.ifBlank { "التفسير الميسر غير متوفر محلياً لهذه الآية بدون إنترنت." },
                    style = MaterialTheme.typography.bodyLarge,
                    color = glass.textSecondary
                )
                if (a.translationEn.isNotBlank() || a.translationTr.isNotBlank()) {
                    HorizontalDivider(color = glass.glassBorder)
                    if (a.translationEn.isNotBlank()) {
                        Text(
                            text = "EN: ${a.translationEn}",
                            style = MaterialTheme.typography.bodyMedium,
                            color = glass.textMuted
                        )
                    }
                    if (a.translationTr.isNotBlank()) {
                        Text(
                            text = "TR: ${a.translationTr}",
                            style = MaterialTheme.typography.bodyMedium,
                            color = glass.textMuted
                        )
                    }
                }
                Spacer(Modifier.height(14.dp))
            }
        }
    }

    Box(modifier = Modifier.fillMaxSize()) {
        Column(modifier = Modifier.fillMaxSize()) {
            if (!zenMode) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 12.dp, vertical = 8.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    IconButton(onClick = onBack, modifier = Modifier.minimumInteractiveComponentSize()) {
                        Icon(Icons.AutoMirrored.Rounded.ArrowBack, contentDescription = "Back", tint = glass.textPrimary)
                    }
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = if (surah != null) "سورة ${surah.nameAr}" else strings.quranTitle,
                            style = MaterialTheme.typography.titleLarge,
                            color = glass.accentGold,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            text = "${surah?.nameEn.orEmpty()} • ${ayahs.size} Ayahs",
                            style = MaterialTheme.typography.labelMedium,
                            color = glass.textSecondary
                        )
                    }
                    IconButton(
                        onClick = { zenMode = true },
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("quran_zen_toggle")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Fullscreen,
                            contentDescription = "Zen Reading Mode",
                            tint = glass.accentCelestial
                        )
                    }
                    IconButton(
                        onClick = {
                            if (audioState.activeSurahNumber == selectedSurahNumber && audioState.isPlaying) {
                                viewModel.toggleAudioPlayPause()
                            } else if (ayahs.isNotEmpty()) {
                                viewModel.playSurahFrom(selectedSurahNumber, ayahs, 0)
                            }
                        },
                        modifier = Modifier.minimumInteractiveComponentSize()
                    ) {
                        Icon(
                            imageVector = if (audioState.activeSurahNumber == selectedSurahNumber && audioState.isPlaying)
                                Icons.Rounded.Pause else Icons.Rounded.PlayArrow,
                            contentDescription = strings.listen,
                            tint = glass.accentGold
                        )
                    }
                }

                LazyRow(
                    contentPadding = PaddingValues(horizontal = 16.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    item {
                        val repeats = listOf(1, 3, 5, 10)
                        val nextRepeat = repeats[(repeats.indexOf(audioState.repeatTarget) + 1) % repeats.size]
                        LiquidGlassPill(
                            text = "${strings.memorizationRepeat}: ${audioState.repeatTarget}x",
                            icon = Icons.Rounded.Repeat,
                            selected = audioState.repeatTarget > 1,
                            onClick = { viewModel.setAudioRepeat(nextRepeat) }
                        )
                    }
                    item {
                        val reciters = ReciterOption.entries
                        val nextReciter = reciters[(reciters.indexOf(localPrefs.reciter) + 1) % reciters.size]
                        LiquidGlassPill(
                            text = if (language == AppLanguage.ARABIC) localPrefs.reciter.arabicName else localPrefs.reciter.englishName,
                            onClick = { viewModel.setReciter(nextReciter) }
                        )
                    }
                    item {
                        LiquidGlassPill(
                            text = strings.translation,
                            selected = localPrefs.showTranslation,
                            onClick = { viewModel.setShowTranslation(!localPrefs.showTranslation) }
                        )
                    }
                }

                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 18.dp, vertical = 4.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(text = "A", style = MaterialTheme.typography.labelMedium, color = glass.textMuted)
                    Slider(
                        value = fontSizeSp,
                        onValueChange = { fontSizeSp = it },
                        valueRange = 20f..34f,
                        colors = SliderDefaults.colors(
                            thumbColor = glass.accentGold,
                            activeTrackColor = glass.accentGold
                        ),
                        modifier = Modifier
                            .weight(1f)
                            .padding(horizontal = 8.dp)
                    )
                    Text(text = "A+", style = MaterialTheme.typography.titleMedium, color = glass.accentGold)
                }
            }

            if (isLoading) {
                LinearProgressIndicator(
                    modifier = Modifier.fillMaxWidth(),
                    color = glass.accentGold
                )
            }
            if (loadError != null && ayahs.isEmpty()) {
                Box(modifier = Modifier.fillMaxSize().padding(24.dp), contentAlignment = Alignment.Center) {
                    LiquidGlassCard {
                        Text(
                            text = loadError ?: "",
                            style = MaterialTheme.typography.bodyLarge,
                            color = glass.textSecondary,
                            textAlign = TextAlign.Center
                        )
                    }
                }
            } else {
                LazyColumn(
                    modifier = Modifier.weight(1f),
                    contentPadding = PaddingValues(horizontal = 16.dp, vertical = 10.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    itemsIndexed(ayahs, key = { _, a -> a.id }) { idx, ayah ->
                        val isPlayingThis = audioState.activeSurahNumber == ayah.surahNumber &&
                            audioState.activeAyahNumber == ayah.ayahNumber &&
                            (audioState.isPlaying || audioState.isBuffering)
                        val hifzLevel = hifzMap[ayah.id]?.masteryLevel ?: "NEW"
                        val nextHifz = when (hifzLevel) {
                            "NEW" -> "REVIEWING"
                            "REVIEWING" -> "MASTERED"
                            else -> "NEW"
                        }

                        LiquidGlassCard(isGoldAccented = isPlayingThis) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                                    StatusBadge(
                                        label = "${ayah.ayahNumber} • p.${ayah.page}",
                                        accentColor = if (isPlayingThis) CelestialSky else glass.accentGold
                                    )
                                    LiquidGlassPill(
                                        text = when (hifzLevel) {
                                            "MASTERED" -> when (language) {
                                                AppLanguage.ARABIC -> "متقن"
                                                AppLanguage.ENGLISH -> "Mastered"
                                                AppLanguage.TURKISH -> "Sağlam"
                                            }
                                            "REVIEWING" -> when (language) {
                                                AppLanguage.ARABIC -> "تثبيت"
                                                AppLanguage.ENGLISH -> "Review"
                                                AppLanguage.TURKISH -> "Tekrar"
                                            }
                                            else -> when (language) {
                                                AppLanguage.ARABIC -> "حفظ"
                                                AppLanguage.ENGLISH -> "Hifz"
                                                AppLanguage.TURKISH -> "Ezber"
                                            }
                                        },
                                        selected = hifzLevel != "NEW",
                                        onClick = {
                                            viewModel.updateAyahHifzMastery(ayah.surahNumber, ayah.ayahNumber, nextHifz)
                                        }
                                    )
                                }
                                Row {
                                    IconButton(
                                        onClick = {
                                            viewModel.playSurahFrom(selectedSurahNumber, ayahs, idx)
                                            viewModel.updateLastReadAyah(selectedSurahNumber, ayah.ayahNumber)
                                        }
                                    ) {
                                        Icon(
                                            imageVector = if (isPlayingThis) Icons.Rounded.Pause else Icons.Rounded.PlayArrow,
                                            contentDescription = strings.listen,
                                            tint = glass.accentGold
                                        )
                                    }
                                    IconButton(onClick = { selectedAyahForTafsir = ayah }) {
                                        Icon(
                                            imageVector = Icons.AutoMirrored.Rounded.MenuBook,
                                            contentDescription = strings.tafsir,
                                            tint = glass.textSecondary
                                        )
                                    }
                                    IconButton(
                                        onClick = {
                                            viewModel.addBookmark(
                                                itemType = "QURAN_AYAH",
                                                title = "سورة ${surah?.nameAr ?: selectedSurahNumber} - آية ${ayah.ayahNumber}",
                                                subtitle = ayah.uthmaniText.take(100),
                                                surahNumber = ayah.surahNumber,
                                                ayahNumber = ayah.ayahNumber,
                                                referenceId = ayah.id
                                            )
                                            viewModel.updateLastReadAyah(selectedSurahNumber, ayah.ayahNumber)
                                        }
                                    ) {
                                        Icon(
                                            imageVector = Icons.Rounded.BookmarkAdd,
                                            contentDescription = "Bookmark",
                                            tint = glass.textSecondary
                                        )
                                    }
                                    IconButton(
                                        onClick = {
                                            val text = "${ayah.uthmaniText}\n[${surah?.nameAr ?: selectedSurahNumber}: ${ayah.ayahNumber}]\n${ayah.tafsirAr}"
                                            val intent = Intent(Intent.ACTION_SEND).apply {
                                                type = "text/plain"
                                                putExtra(Intent.EXTRA_TEXT, text)
                                            }
                                            context.startActivity(Intent.createChooser(intent, strings.quranTitle))
                                        }
                                    ) {
                                        Icon(
                                            imageVector = Icons.Rounded.Share,
                                            contentDescription = "Share Ayah",
                                            tint = glass.textSecondary
                                        )
                                    }
                                }
                            }
                            Spacer(Modifier.height(8.dp))
                            Text(
                                text = ayah.uthmaniText,
                                fontFamily = quranFontFamily(localPrefs.quranFont),
                                fontSize = fontSizeSp.sp,
                                lineHeight = (fontSizeSp * 1.72f).sp,
                                color = glass.textPrimary,
                                textAlign = TextAlign.Start,
                                modifier = Modifier.fillMaxWidth()
                            )
                            if (localPrefs.showTranslation && !zenMode) {
                                val trans = if (language == AppLanguage.TURKISH) ayah.translationTr else ayah.translationEn
                                if (trans.isNotBlank()) {
                                    Spacer(Modifier.height(8.dp))
                                    Text(
                                        text = trans,
                                        style = MaterialTheme.typography.bodyMedium,
                                        color = glass.textSecondary
                                    )
                                }
                            }
                        }
                    }
                    item { Spacer(Modifier.height(90.dp)) }
                }
            }

            if (audioState.activeSurahNumber != 0 && !zenMode) {
                LiquidGlassCard(
                    isGoldAccented = true,
                    contentPadding = 12.dp,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp, vertical = 8.dp)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = "${surah?.nameAr ?: "Surah ${audioState.activeSurahNumber}"} • Ayah ${audioState.activeAyahNumber}",
                                style = MaterialTheme.typography.titleMedium,
                                color = glass.textPrimary,
                                fontWeight = FontWeight.Bold
                            )
                            Text(
                                text = "${localPrefs.reciter.arabicName} • ${audioState.currentRepeatIteration}/${audioState.repeatTarget}",
                                style = MaterialTheme.typography.labelMedium,
                                color = glass.accentGold
                            )
                        }
                        if (audioState.isBuffering) {
                            CircularProgressIndicator(modifier = Modifier.size(24.dp), strokeWidth = 2.dp, color = glass.accentGold)
                        } else {
                            IconButton(onClick = { viewModel.toggleAudioPlayPause() }) {
                                Icon(
                                    imageVector = if (audioState.isPlaying) Icons.Rounded.Pause else Icons.Rounded.PlayArrow,
                                    contentDescription = "Toggle playback",
                                    tint = glass.accentGold
                                )
                            }
                        }
                        IconButton(onClick = { viewModel.stopAudio() }) {
                            Icon(Icons.Rounded.Stop, contentDescription = "Stop", tint = glass.textSecondary)
                        }
                    }
                }
            }
        }

        // Floating Zen Control Pill
        if (zenMode) {
            LiquidGlassCard(
                isGoldAccented = true,
                contentPadding = 8.dp,
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .padding(bottom = 20.dp)
            ) {
                Row(
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    IconButton(
                        onClick = {
                            if (audioState.activeSurahNumber == selectedSurahNumber && audioState.isPlaying) {
                                viewModel.toggleAudioPlayPause()
                            } else if (ayahs.isNotEmpty()) {
                                viewModel.playSurahFrom(selectedSurahNumber, ayahs, 0)
                            }
                        }
                    ) {
                        Icon(
                            imageVector = if (audioState.activeSurahNumber == selectedSurahNumber && audioState.isPlaying)
                                Icons.Rounded.Pause else Icons.Rounded.PlayArrow,
                            contentDescription = strings.listen,
                            tint = glass.accentGold
                        )
                    }
                    Text(
                        text = surah?.nameAr ?: strings.quranTitle,
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.textPrimary,
                        fontWeight = FontWeight.Bold
                    )
                    IconButton(onClick = { zenMode = false }) {
                        Icon(
                            imageVector = Icons.Rounded.FullscreenExit,
                            contentDescription = "Exit Zen Mode",
                            tint = glass.accentCelestial
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun CreateKhatmahPlanDialog(
    onDismiss: () -> Unit,
    onConfirm: (String, String, Int) -> Unit
) {
    val strings = LocalStrings.current
    var title by remember { mutableStateOf("ختمة شهرية") }
    var targetDays by remember { mutableStateOf("30") }
    var planType by remember { mutableStateOf("KHATMAH") }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(strings.createKhatmahPlan) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    LiquidGlassPill(
                        text = "KHATMAH",
                        selected = planType == "KHATMAH",
                        onClick = { planType = "KHATMAH" }
                    )
                    LiquidGlassPill(
                        text = "MEMORIZATION",
                        selected = planType == "MEMORIZATION",
                        onClick = { planType = "MEMORIZATION" }
                    )
                }
                OutlinedTextField(
                    value = title,
                    onValueChange = { title = it },
                    label = { Text(strings.planTitleLabel) },
                    singleLine = true
                )
                OutlinedTextField(
                    value = targetDays,
                    onValueChange = { targetDays = it.filter { ch -> ch.isDigit() } },
                    label = { Text(strings.targetDaysLabel) },
                    singleLine = true
                )
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    val days = targetDays.toIntOrNull()?.coerceIn(1, 3650) ?: 30
                    onConfirm(title, planType, days)
                }
            ) { Text(strings.save) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(strings.cancel) }
        }
    )
}
