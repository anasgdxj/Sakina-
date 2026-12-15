package com.example.audio

import android.content.Context
import org.json.JSONObject

internal data class FloatingDhikrItem(
    val id: String,
    val text: String,
    val source: String = ""
)

/**
 * Loads the same curated catalogue used by Flutter, keeping Arabic text and citations in one source.
 * Flutter bundles its declared assets under assets/flutter_assets/.
 */
internal object FloatingAdhkarCatalog {
    private const val ASSET_PATH = "flutter_assets/assets/catalog/dhikr_presets.json"

    val fallback: List<FloatingDhikrItem> = listOf(
        FloatingDhikrItem("subhanallah", "سُبْحَانَ اللَّهِ", "صحيح مسلم (٢٦٩٨)"),
        FloatingDhikrItem("alhamdulillah", "الْحَمْدُ لِلَّهِ", "رواه مسلم (٢٢٣)"),
        FloatingDhikrItem("allahuakbar", "اللَّهُ أَكْبَرُ", "صحيح مسلم (٥٩٧)"),
        FloatingDhikrItem("istighfar", "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", "صحيح البخاري (٦٣٠٧)")
    )

    fun load(context: Context): List<FloatingDhikrItem> {
        val loaded = runCatching {
            context.assets.open(ASSET_PATH).bufferedReader(Charsets.UTF_8).use { reader ->
                parse(reader.readText())
            }
        }.getOrDefault(emptyList())
        return loaded.ifEmpty { fallback }
    }

    internal fun parse(json: String): List<FloatingDhikrItem> {
        val entries = runCatching {
            JSONObject(json).optJSONArray("entries")
        }.getOrNull() ?: return emptyList()

        return buildList {
            for (index in 0 until entries.length()) {
                val entry = entries.optJSONObject(index) ?: continue
                // Android org.json may stringify a missing value as "null"; reject absent IDs explicitly.
                if (!entry.has("id") || entry.isNull("id")) continue
                val id = entry.optString("id").trim()
                val text = entry.optString("textArabic")
                    .replace("\\r\\n", "\n")
                    .replace("\\n", "\n")
                    .trim()
                val source = entry.optString("sourceArabic").trim()
                if (id.isNotEmpty() && text.isNotEmpty()) {
                    add(FloatingDhikrItem(id, text, source))
                }
            }
        }
    }
}
