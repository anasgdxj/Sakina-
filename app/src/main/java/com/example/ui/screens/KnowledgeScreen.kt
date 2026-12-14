package com.example.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.BookmarkAdd
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.data.local.KnowledgeArticleEntity
import com.example.data.model.UserProfile
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.CelestialSky
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.SemanticWarning
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun KnowledgeScreen(
    viewModel: SakeenahViewModel
) {
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current
    val articles by viewModel.knowledgeState.collectAsStateWithLifecycle()
    val profileState by viewModel.profileState.collectAsStateWithLifecycle()

    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
    val language = AppLanguage.fromCode(profile.language)

    var selectedCategory by remember { mutableStateOf("ALL") }
    var searchQuery by remember { mutableStateOf("") }
    var activeArticle by remember { mutableStateOf<KnowledgeArticleEntity?>(null) }

    val categories = remember(language) {
        listOf(
            "ALL" to when (language) {
                AppLanguage.ARABIC -> "الكل"
                AppLanguage.ENGLISH -> "All"
                AppLanguage.TURKISH -> "Tümü"
            },
            "TAFSIR" to when (language) {
                AppLanguage.ARABIC -> "التفسير"
                AppLanguage.ENGLISH -> "Tafsir"
                AppLanguage.TURKISH -> "Tefsir"
            },
            "HADITH" to when (language) {
                AppLanguage.ARABIC -> "الحديث"
                AppLanguage.ENGLISH -> "Hadith"
                AppLanguage.TURKISH -> "Hadis"
            },
            "SEERAH" to when (language) {
                AppLanguage.ARABIC -> "السيرة"
                AppLanguage.ENGLISH -> "Seerah"
                AppLanguage.TURKISH -> "Siyer"
            },
            "PROPHETS" to when (language) {
                AppLanguage.ARABIC -> "قصص الأنبياء"
                AppLanguage.ENGLISH -> "Prophets"
                AppLanguage.TURKISH -> "Peygamberler"
            },
            "FIQH" to when (language) {
                AppLanguage.ARABIC -> "الفقه"
                AppLanguage.ENGLISH -> "Fiqh"
                AppLanguage.TURKISH -> "Fıkıh"
            },
            "AQEEDAH" to when (language) {
                AppLanguage.ARABIC -> "العقيدة"
                AppLanguage.ENGLISH -> "Aqeedah"
                AppLanguage.TURKISH -> "Akaid"
            },
            "AKHLAQ" to when (language) {
                AppLanguage.ARABIC -> "الأخلاق"
                AppLanguage.ENGLISH -> "Ethics"
                AppLanguage.TURKISH -> "Ahlâk"
            },
            "QA" to when (language) {
                AppLanguage.ARABIC -> "أسئلة شرعية"
                AppLanguage.ENGLISH -> "Q&A"
                AppLanguage.TURKISH -> "Soru-Cevap"
            }
        )
    }

    if (activeArticle != null) {
        val art = activeArticle!!
        val isAgreed = art.consensusStatus == "AGREED_UPON"
        ModalBottomSheet(
            onDismissRequest = { activeArticle = null },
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
                StatusBadge(
                    label = if (isAgreed) strings.agreedUpon else strings.scholarlyDifference,
                    accentColor = if (isAgreed) CelestialSky else SemanticWarning
                )
                Text(
                    text = localizedTitle(art, language),
                    style = MaterialTheme.typography.headlineSmall,
                    color = glass.accentGold,
                    fontWeight = FontWeight.Bold
                )
                Text(
                    text = localizedBody(art, language),
                    style = MaterialTheme.typography.bodyLarge,
                    color = glass.textPrimary
                )
                HorizontalDivider(color = glass.glassBorder)
                Text(
                    text = localizedScholarlyNote(art, language),
                    style = MaterialTheme.typography.bodyMedium,
                    color = if (isAgreed) CelestialSky else SemanticWarning
                )
                Text(
                    text = "${strings.sourcesLabel}: ${art.sources}",
                    style = MaterialTheme.typography.labelLarge,
                    color = glass.textSecondary
                )
                Spacer(Modifier.height(14.dp))
            }
        }
    }

    val filtered = remember(articles, selectedCategory, searchQuery) {
        articles.filter { art ->
            val catMatch = selectedCategory == "ALL" || art.category == selectedCategory
            val q = searchQuery.trim()
            val queryMatch = q.isEmpty() ||
                art.titleAr.contains(q, true) ||
                art.titleEn.contains(q, true) ||
                art.bodyAr.contains(q, true) ||
                art.sources.contains(q, true)
            catMatch && queryMatch
        }
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            BentoSectionHeader(title = strings.knowledgeTitle)
        }
        item {
            OutlinedTextField(
                value = searchQuery,
                onValueChange = { searchQuery = it },
                placeholder = { Text(strings.searchQuranHint) },
                leadingIcon = { Icon(Icons.Rounded.Search, contentDescription = null) },
                singleLine = true,
                shape = RoundedCornerShape(18.dp),
                modifier = Modifier.fillMaxWidth()
            )
        }
        item {
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(categories) { (key, label) ->
                    LiquidGlassPill(
                        text = label,
                        selected = selectedCategory == key,
                        onClick = { selectedCategory = key }
                    )
                }
            }
        }
        items(filtered, key = { it.id }) { art ->
            val isAgreed = art.consensusStatus == "AGREED_UPON"
            LiquidGlassCard(onClick = { activeArticle = art }) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    StatusBadge(
                        label = if (isAgreed) strings.agreedUpon else strings.scholarlyDifference,
                        accentColor = if (isAgreed) CelestialSky else SemanticWarning
                    )
                    IconButton(
                        onClick = {
                            viewModel.addBookmark(
                                itemType = "KNOWLEDGE",
                                title = localizedTitle(art, language),
                                subtitle = art.sources,
                                referenceId = art.id
                            )
                        }
                    ) {
                        Icon(Icons.Rounded.BookmarkAdd, contentDescription = "Bookmark", tint = glass.textSecondary)
                    }
                }
                Spacer(Modifier.height(6.dp))
                Text(
                    text = localizedTitle(art, language),
                    style = MaterialTheme.typography.titleLarge,
                    color = glass.textPrimary,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(4.dp))
                Text(
                    text = localizedSummary(art, language),
                    style = MaterialTheme.typography.bodyMedium,
                    color = glass.textSecondary
                )
                Spacer(Modifier.height(8.dp))
                Text(
                    text = "${strings.sourcesLabel}: ${art.sources}",
                    style = MaterialTheme.typography.labelMedium,
                    color = glass.accentGold
                )
            }
        }
        item { Spacer(Modifier.height(84.dp)) }
    }
}

private fun localizedTitle(a: KnowledgeArticleEntity, lang: AppLanguage): String = when (lang) {
    AppLanguage.ARABIC -> a.titleAr
    AppLanguage.ENGLISH -> a.titleEn
    AppLanguage.TURKISH -> a.titleTr
}

private fun localizedSummary(a: KnowledgeArticleEntity, lang: AppLanguage): String = when (lang) {
    AppLanguage.ARABIC -> a.summaryAr
    AppLanguage.ENGLISH -> a.summaryEn
    AppLanguage.TURKISH -> a.summaryTr
}

private fun localizedBody(a: KnowledgeArticleEntity, lang: AppLanguage): String = when (lang) {
    AppLanguage.ARABIC -> a.bodyAr
    AppLanguage.ENGLISH -> a.bodyEn
    AppLanguage.TURKISH -> a.bodyTr
}

private fun localizedScholarlyNote(a: KnowledgeArticleEntity, lang: AppLanguage): String = when (lang) {
    AppLanguage.ARABIC -> a.scholarlyNoteAr
    AppLanguage.ENGLISH -> a.scholarlyNoteEn
    AppLanguage.TURKISH -> a.scholarlyNoteTr
}
