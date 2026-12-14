package com.example.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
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
import androidx.compose.material.icons.automirrored.rounded.Send
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material.icons.rounded.Psychology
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
import com.example.data.model.UserProfile
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.GoldLuminous
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.SemanticError
import com.example.ui.viewmodel.AssistantStreamState
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel

@Composable
fun AssistantScreen(
    viewModel: SakeenahViewModel
) {
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current

    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val messages by viewModel.chatMessages.collectAsStateWithLifecycle()
    val assistantState by viewModel.assistantState.collectAsStateWithLifecycle()
    val deepThinkingEnabled by viewModel.deepThinkingEnabled.collectAsStateWithLifecycle()

    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
    val language = AppLanguage.fromCode(profile.language)

    var input by remember { mutableStateOf("") }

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
                LiquidGlassCard(
                    isGoldAccented = isUser,
                    contentPadding = 14.dp
                ) {
                    if (msg.usedDeepThinking && !isUser) {
                        StatusBadge(
                            label = strings.deepThinkingMode,
                            accentColor = glass.accentGold
                        )
                        Spacer(Modifier.height(6.dp))
                    }
                    Text(
                        text = msg.text,
                        style = MaterialTheme.typography.bodyLarge,
                        color = glass.textPrimary
                    )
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
