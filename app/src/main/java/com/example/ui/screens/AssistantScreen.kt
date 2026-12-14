package com.example.ui.screens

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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.MenuBook
import androidx.compose.material.icons.automirrored.rounded.Send
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.BookmarkAdd
import androidx.compose.material.icons.rounded.Bookmarks
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material.icons.rounded.Psychology
import androidx.compose.material.icons.rounded.School
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.data.local.SurahEntity
import com.example.data.model.UserProfile
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.CelestialSky
import com.example.ui.theme.GoldLuminous
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.SemanticError
import com.example.ui.viewmodel.AssistantStreamState
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

private data class DetectedInAppLink(
    val label: String,
    val surahNumber: Int? = null,
    val openKnowledge: Boolean = false
)

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun AssistantScreen(
    viewModel: SakeenahViewModel,
    onOpenSurah: (Int) -> Unit = {},
    onOpenKnowledge: () -> Unit = {}
) {
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current

    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val messages by viewModel.chatMessages.collectAsStateWithLifecycle()
    val assistantState by viewModel.assistantState.collectAsStateWithLifecycle()
    val deepThinkingEnabled by viewModel.deepThinkingEnabled.collectAsStateWithLifecycle()
    val researchNotes by viewModel.researchNotesState.collectAsStateWithLifecycle()
    val surahs by viewModel.surahsState.collectAsStateWithLifecycle()

    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
    val language = AppLanguage.fromCode(profile.language)

    var input by remember { mutableStateOf("") }
    var showArchiveTab by remember { mutableStateOf(false) }

    val starterPrompts = remember(language) {
        when (language) {
            AppLanguage.ARABIC -> listOf(
                "اشرح لي سورة العصر بالاعتماد على التفسير الميسر",
                "أنشئ لي خطة ختمة ومراجعة للقرآن في ٣٠ يوماً",
                "ما مواضع الاتفاق والخلاف الفقهي في قصر الصلاة للمسافر؟",
                "اذكر حديث إنما الأعمال بالنيات مع مصدره وتخريجه"
            )
            AppLanguage.ENGLISH -> listOf(
                "Explain Surah Al-Asr based on authentic Tafsir",
                "Build a balanced 30-day Quran Khatmah & review plan",
                "What are the agreed and differing points on shortening prayer in travel?",
                "Summarize the Hadith of Intentions with its authentic source"
            )
            AppLanguage.TURKISH -> listOf(
                "Asr suresini güvenilir tefsirlere göre açıkla",
                "30 günlük dengeli bir hatim ve ezber planı oluştur",
                "Seferde namazların kısaltılmasında ittifak ve ihtilaf noktaları nelerdir?",
                "Ameller niyetlere göredir hadisini kaynağıyla açıkla"
            )
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = 16.dp, vertical = 10.dp)
    ) {
        BentoSectionHeader(title = strings.assistantTitle)
        Spacer(Modifier.height(8.dp))

        // Segmented Pills: Conversation vs Saved Research Archive
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            LiquidGlassPill(
                text = when (language) {
                    AppLanguage.ARABIC -> "المحادثة البحثية"
                    AppLanguage.ENGLISH -> "Research Chat"
                    AppLanguage.TURKISH -> "Araştırma Sohbeti"
                },
                icon = Icons.Rounded.AutoAwesome,
                selected = !showArchiveTab,
                onClick = { showArchiveTab = false },
                modifier = Modifier.testTag("assistant_chat_tab")
            )
            LiquidGlassPill(
                text = when (language) {
                    AppLanguage.ARABIC -> "أرشيف الأبحاث (${researchNotes.size})"
                    AppLanguage.ENGLISH -> "Archive (${researchNotes.size})"
                    AppLanguage.TURKISH -> "Arşiv (${researchNotes.size})"
                },
                icon = Icons.Rounded.Bookmarks,
                selected = showArchiveTab,
                onClick = { showArchiveTab = true },
                modifier = Modifier.testTag("assistant_archive_tab")
            )
        }

        Spacer(Modifier.height(8.dp))

        if (showArchiveTab) {
            if (researchNotes.isEmpty()) {
                Box(
                    modifier = Modifier.fillMaxSize(),
                    contentAlignment = Alignment.Center
                ) {
                    LiquidGlassCard {
                        Text(
                            text = when (language) {
                                AppLanguage.ARABIC -> "لا توجد أبحاث محفوظة بعد. اضغط على أيقونة الحفظ أسفل أي إجابة للاحتفاظ بها محلياً."
                                AppLanguage.ENGLISH -> "No saved research notes yet. Tap Save on any reply to store it locally."
                                AppLanguage.TURKISH -> "Henüz kayıtlı araştırma yok. Yerel olarak saklamak için yanıtın altındaki kaydet simgesine dokunun."
                            },
                            style = MaterialTheme.typography.bodyMedium,
                            color = glass.textSecondary
                        )
                    }
                }
            } else {
                LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    contentPadding = PaddingValues(top = 6.dp, bottom = 84.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    items(researchNotes, key = { it.id }) { note ->
                        val dateText = remember(note.createdAtMs) {
                            SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.getDefault())
                                .format(Date(note.createdAtMs))
                        }
                        LiquidGlassCard(isGoldAccented = note.usedDeepThinking) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                StatusBadge(
                                    label = if (note.usedDeepThinking) strings.deepThinkingMode else dateText,
                                    accentColor = if (note.usedDeepThinking) glass.accentGold else CelestialSky
                                )
                                IconButton(
                                    onClick = { viewModel.deleteResearchNote(note.id) },
                                    modifier = Modifier.minimumInteractiveComponentSize()
                                ) {
                                    Icon(Icons.Rounded.Delete, contentDescription = "Delete note", tint = glass.textMuted)
                                }
                            }
                            if (note.prompt.isNotBlank()) {
                                Spacer(Modifier.height(4.dp))
                                Text(
                                    text = note.prompt,
                                    style = MaterialTheme.typography.titleMedium,
                                    color = glass.accentGold,
                                    fontWeight = FontWeight.Bold
                                )
                            }
                            Spacer(Modifier.height(6.dp))
                            Text(
                                text = note.answer,
                                style = MaterialTheme.typography.bodyMedium,
                                color = glass.textPrimary
                            )
                        }
                    }
                }
            }
            return@Column
        }

        // Scholarly Guardrail + Deep Thinking Mode Switch
        LiquidGlassCard(isGoldAccented = deepThinkingEnabled, contentPadding = 12.dp) {
            Row(
                verticalAlignment = Alignment.Top,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Icon(
                    imageVector = Icons.Rounded.Info,
                    contentDescription = null,
                    tint = glass.accentGold,
                    modifier = Modifier.size(18.dp)
                )
                Text(
                    text = strings.assistantDisclaimer,
                    style = MaterialTheme.typography.bodyMedium,
                    color = glass.textSecondary
                )
            }
            Spacer(Modifier.height(8.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        imageVector = Icons.Rounded.Psychology,
                        contentDescription = null,
                        tint = if (deepThinkingEnabled) GoldLuminous else glass.textMuted
                    )
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = strings.deepThinkingMode,
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.textPrimary,
                        fontWeight = FontWeight.SemiBold
                    )
                }
                Switch(
                    checked = deepThinkingEnabled,
                    onCheckedChange = { viewModel.setDeepThinkingEnabled(it) },
                    colors = SwitchDefaults.colors(checkedThumbColor = GoldLuminous),
                    modifier = Modifier.testTag("deep_thinking_switch")
                )
            }
        }

        Spacer(Modifier.height(8.dp))

        if (messages.isEmpty()) {
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(starterPrompts) { prompt ->
                    LiquidGlassPill(
                        text = prompt,
                        icon = Icons.Rounded.AutoAwesome,
                        onClick = { viewModel.sendAssistantMessage(prompt) }
                    )
                }
            }
            Spacer(Modifier.height(8.dp))
        }

        // Chat stream list
        LazyColumn(
            modifier = Modifier.weight(1f),
            contentPadding = PaddingValues(vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            items(messages, key = { it.id }) { msg ->
                val isUser = msg.role == "user"
                val smartLinks = remember(msg.text, msg.promptContext, surahs, language) {
                    if (isUser) emptyList()
                    else extractSmartInAppLinks("${msg.promptContext}\n${msg.text}", surahs, language)
                }

                LiquidGlassCard(
                    isGoldAccented = isUser,
                    contentPadding = 14.dp
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        if (msg.usedDeepThinking && !isUser) {
                            StatusBadge(
                                label = strings.deepThinkingMode,
                                accentColor = glass.accentGold
                            )
                        } else {
                            Spacer(Modifier.width(1.dp))
                        }
                        if (!isUser) {
                            IconButton(
                                onClick = {
                                    viewModel.saveResearchNote(
                                        prompt = msg.promptContext,
                                        answer = msg.text,
                                        usedDeepThinking = msg.usedDeepThinking
                                    )
                                },
                                modifier = Modifier
                                    .minimumInteractiveComponentSize()
                                    .testTag("save_research_button")
                            ) {
                                Icon(
                                    imageVector = Icons.Rounded.BookmarkAdd,
                                    contentDescription = "Save to archive",
                                    tint = glass.accentGold
                                )
                            }
                        }
                    }
                    Text(
                        text = msg.text,
                        style = MaterialTheme.typography.bodyLarge,
                        color = glass.textPrimary
                    )
                    if (smartLinks.isNotEmpty()) {
                        Spacer(Modifier.height(10.dp))
                        FlowRow(
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            smartLinks.forEach { link ->
                                LiquidGlassPill(
                                    text = link.label,
                                    icon = if (link.surahNumber != null) {
                                        Icons.AutoMirrored.Rounded.MenuBook
                                    } else {
                                        Icons.Rounded.School
                                    },
                                    selected = true,
                                    onClick = {
                                        if (link.surahNumber != null) onOpenSurah(link.surahNumber)
                                        else if (link.openKnowledge) onOpenKnowledge()
                                    }
                                )
                            }
                        }
                    }
                }
            }

            when (val st = assistantState) {
                is AssistantStreamState.Loading -> {
                    item {
                        LiquidGlassCard {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                CircularProgressIndicator(
                                    modifier = Modifier.size(20.dp),
                                    strokeWidth = 2.dp,
                                    color = glass.accentGold
                                )
                                Spacer(Modifier.width(10.dp))
                                Text(
                                    text = if (deepThinkingEnabled) "${strings.deepThinkingMode}..." else "...",
                                    style = MaterialTheme.typography.bodyMedium,
                                    color = glass.accentGold
                                )
                            }
                        }
                    }
                }
                is AssistantStreamState.Streaming -> {
                    item {
                        LiquidGlassCard {
                            Text(
                                text = st.partialText,
                                style = MaterialTheme.typography.bodyLarge,
                                color = glass.textPrimary
                            )
                        }
                    }
                }
                is AssistantStreamState.Error -> {
                    item {
                        LiquidGlassCard {
                            Text(
                                text = st.message,
                                style = MaterialTheme.typography.bodyMedium,
                                color = SemanticError
                            )
                        }
                    }
                }
                AssistantStreamState.Idle -> Unit
            }
        }

        // Input bar
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = 6.dp, bottom = 76.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            OutlinedTextField(
                value = input,
                onValueChange = { input = it },
                placeholder = { Text(strings.askQuestionHint) },
                shape = RoundedCornerShape(20.dp),
                modifier = Modifier
                    .weight(1f)
                    .testTag("assistant_input")
            )
            Spacer(Modifier.width(8.dp))
            IconButton(
                onClick = {
                    val q = input
                    input = ""
                    viewModel.sendAssistantMessage(q)
                },
                enabled = input.isNotBlank() &&
                    assistantState !is AssistantStreamState.Loading &&
                    assistantState !is AssistantStreamState.Streaming,
                modifier = Modifier
                    .minimumInteractiveComponentSize()
                    .testTag("assistant_send_button")
            ) {
                Icon(
                    imageVector = Icons.AutoMirrored.Rounded.Send,
                    contentDescription = strings.send,
                    tint = glass.accentGold
                )
            }
        }
    }
}

private fun extractSmartInAppLinks(
    combinedText: String,
    surahs: List<SurahEntity>,
    language: AppLanguage
): List<DetectedInAppLink> {
    val links = mutableListOf<DetectedInAppLink>()
    val seenSurahs = mutableSetOf<Int>()

    // Detect numeric Surah:Ayah citations like (2:255) or 103:1
    Regex("""\b(\d{1,3}):\d{1,3}\b""").findAll(combinedText).forEach { match ->
        val num = match.groupValues[1].toIntOrNull()
        if (num != null && num in 1..114 && seenSurahs.add(num)) {
            val s = surahs.firstOrNull { it.number == num }
            val name = s?.let {
                when (language) {
                    AppLanguage.ARABIC -> it.nameAr
                    AppLanguage.ENGLISH, AppLanguage.TURKISH -> it.nameEn
                }
            } ?: "#$num"
            links += DetectedInAppLink(
                label = when (language) {
                    AppLanguage.ARABIC -> "افتح $name في المصحف"
                    AppLanguage.ENGLISH -> "Open $name"
                    AppLanguage.TURKISH -> "$name Suresini Aç"
                },
                surahNumber = num
            )
        }
    }

    // Detect Arabic or English Surah name mentions
    if (seenSurahs.size < 2) {
        for (s in surahs) {
            if (links.size >= 3) break
            if (seenSurahs.contains(s.number)) continue
            val arMatched = s.nameAr.length > 3 && combinedText.contains(s.nameAr)
            val enMatched = combinedText.contains("Surah ${s.nameEn}", ignoreCase = true)
            if (arMatched || enMatched) {
                seenSurahs.add(s.number)
                links += DetectedInAppLink(
                    label = when (language) {
                        AppLanguage.ARABIC -> "افتح ${s.nameAr}"
                        AppLanguage.ENGLISH -> "Open ${s.nameEn}"
                        AppLanguage.TURKISH -> "${s.nameEn} Aç"
                    },
                    surahNumber = s.number
                )
            }
        }
    }

    // Suggest Knowledge Library if Fiqh/Hadith/Seerah/Aqeedah topics appear
    val knowledgeKeywords = listOf(
        "الفقه", "حديث", "الحديث", "السيرة", "العقيدة", "التفسير", "فقه",
        "hadith", "fiqh", "seerah", "aqeedah", "tafsir", "tefsir", "hadis", "fıkıh"
    )
    if (knowledgeKeywords.any { combinedText.contains(it, ignoreCase = true) }) {
        links += DetectedInAppLink(
            label = when (language) {
                AppLanguage.ARABIC -> "تصفح مكتبة المعرفة"
                AppLanguage.ENGLISH -> "Browse Knowledge"
                AppLanguage.TURKISH -> "İlim Kütüphanesi"
            },
            openKnowledge = true
        )
    }

    return links.take(3)
}
