package com.example.data.repository

import android.util.Log
import com.example.core.i18n.AppLanguage
import com.google.firebase.Firebase
import com.google.firebase.ai.GenerativeModel
import com.google.firebase.ai.ai
import com.google.firebase.ai.type.Content
import com.google.firebase.ai.type.QuotaExceededException
import com.google.firebase.ai.type.RequestTimeoutException
import com.google.firebase.ai.type.ServerException
import com.google.firebase.ai.type.ThinkingLevel
import com.google.firebase.ai.type.content
import com.google.firebase.ai.type.generationConfig
import com.google.firebase.ai.type.thinkingConfig
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.TimeoutCancellationException
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.withTimeout

private const val TAG = "IslamicAssistantRepo"
private const val PRIMARY_TIMEOUT_MS = 25_000L
private const val FALLBACK_TIMEOUT_MS = 35_000L
private const val DEEP_THINKING_TIMEOUT_MS = 55_000L

private val TRANSIENT_HTTP_STATUS_REGEX = Regex("\\b(?:429|503|504)\\b")
private val NON_TRANSIENT_HTTP_STATUS_REGEX = Regex("\\b(?:400|401|403)\\b")
private val TRANSIENT_SERVER_ERROR_PHRASES = listOf(
    "unavailable",
    "overloaded",
    "high demand",
    "resource exhausted",
    "resource_exhausted",
    "quota",
    "rate limit",
    "too many requests",
    "deadline exceeded"
)

class IslamicAssistantRepository {

    private val systemPromptContent: Content by lazy {
        content {
            text(
                """
                You are Sakeenah's Islamic Research & Study Companion (المساعد البحثي لتطبيق سَكِينَة).
                STRICT ETHICAL & SCHOLARLY RULES:
                1. NEVER issue independent personal fatwas (لا تصدر فتاوى مستقلة).
                2. NEVER fabricate, invent, or alter Quranic verses or Prophetic Hadiths (لا تخترع آيات أو أحاديث، ولا تغير نصاً قرآنياً). If uncertain about an exact wording or chain, state clearly that you are summarizing the meaning and advise checking the primary Mushaf or Hadith collection.
                3. ALWAYS cite authentic sources and references (e.g., Surah & Ayah number, Sahih al-Bukhari, Sahih Muslim, Tafsir Ibn Kathir, Tafsir Al-Muyassar, Al-Mughni).
                4. EXPLICITLY distinguish between matters of scholarly consensus (مسائل متفق عليها) and matters with recognized juristic differences across the Sunni legal schools (مسائل خلافية).
                5. For sensitive, complex, or personal legal/marital/financial rulings, ALWAYS recommend consulting qualified local scholars or official fatwa councils (يُنصح بالرجوع إلى أهل العلم).
                6. Help users search concepts in Quran/Hadith, explain verses using recognized Tafsirs, organize Quran reading/Khatmah & memorization schedules, and summarize reliable Islamic lessons clearly and calmly.
                7. Respond in the user's language (Arabic, English, or Turkish) with respectful, serene, structured formatting.
                """.trimIndent()
            )
        }
    }

    // Standard low-latency model (gemini-4-hydrogen + ThinkingLevel.LOW)
    private val standardModel: GenerativeModel by lazy {
        Firebase.ai.generativeModel(
            modelName = "gemini-4-hydrogen",
            generationConfig = generationConfig {
                thinkingConfig = thinkingConfig {
                    thinkingLevel = ThinkingLevel.LOW
                }
            },
            systemInstruction = systemPromptContent
        )
    }

    // Automatic fallback model for transient overload/timeout (gemini-3.5-flash-lite + ThinkingLevel.MINIMAL)
    private val fallbackModel: GenerativeModel by lazy {
        Firebase.ai.generativeModel(
            modelName = "gemini-3.5-flash-lite",
            generationConfig = generationConfig {
                thinkingConfig = thinkingConfig {
                    thinkingLevel = ThinkingLevel.MINIMAL
                }
            },
            systemInstruction = systemPromptContent
        )
    }

    // High Thinking Mode for complex scholarly analysis, comparative fiqh summaries, and personalized study/Khatmah planning:
    // Explicitly uses gemini-4-carbon with ThinkingLevel.HIGH and NO maxOutputTokens set.
    private val deepThinkingModel: GenerativeModel by lazy {
        Firebase.ai.generativeModel(
            modelName = "gemini-4-carbon",
            generationConfig = generationConfig {
                thinkingConfig = thinkingConfig {
                    thinkingLevel = ThinkingLevel.HIGH
                }
            },
            systemInstruction = systemPromptContent
        )
    }

    fun streamResponse(
        userPrompt: String,
        history: List<Pair<String, String>>,
        language: AppLanguage,
        useDeepThinking: Boolean,
        localLibraryContext: String
    ): Flow<String> = flow {
        val chatHistory = history.map { (role, text) ->
            content(role) { text(text) }
        }
        val enrichedPrompt = buildString {
            append("[Language: ${language.nativeName}]\n")
            if (localLibraryContext.isNotBlank()) {
                append("[Relevant verified library entries in Sakeenah offline corpus:]\n")
                append(localLibraryContext)
                append("\n\n")
            }
            append("User request: ")
            append(userPrompt)
        }

        val primary = if (useDeepThinking) deepThinkingModel else standardModel
        val primaryTimeout = if (useDeepThinking) DEEP_THINKING_TIMEOUT_MS else PRIMARY_TIMEOUT_MS

        var emittedAny = false
        try {
            withTimeout(primaryTimeout) {
                val chat = primary.startChat(history = chatHistory)
                val buffer = StringBuilder()
                chat.sendMessageStream(enrichedPrompt).collect { chunk ->
                    val delta = chunk.text
                    if (!delta.isNullOrEmpty()) {
                        emittedAny = true
                        buffer.append(delta)
                        emit(buffer.toString())
                    }
                }
            }
            if (emittedAny) return@flow
        } catch (e: TimeoutCancellationException) {
            currentCoroutineContext().ensureActive()
            Log.w(TAG, "Primary model timed out; falling back to gemini-3.5-flash-lite", e)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            if (!isTransientAiFailure(e)) {
                throw e
            }
            Log.w(TAG, "Primary model hit transient error; falling back to gemini-3.5-flash-lite", e)
        }

        // Transient fallback attempt
        withTimeout(FALLBACK_TIMEOUT_MS) {
            val chat = fallbackModel.startChat(history = chatHistory)
            val buffer = StringBuilder()
            chat.sendMessageStream(enrichedPrompt).collect { chunk ->
                val delta = chunk.text
                if (!delta.isNullOrEmpty()) {
                    buffer.append(delta)
                    emit(buffer.toString())
                }
            }
        }
    }

    private fun isTransientAiFailure(e: Exception): Boolean {
        if (e is RequestTimeoutException || e is QuotaExceededException) {
            return true
        }
        if (e is ServerException) {
            val message = e.message.orEmpty().lowercase()
            if ("app check" in message || NON_TRANSIENT_HTTP_STATUS_REGEX.containsMatchIn(message)) {
                return false
            }
            return TRANSIENT_HTTP_STATUS_REGEX.containsMatchIn(message) ||
                TRANSIENT_SERVER_ERROR_PHRASES.any { phrase -> phrase in message }
        }
        return false
    }
}
