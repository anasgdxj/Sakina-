package com.example.icons

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager

/** Switches launcher aliases without restarting the active Flutter activity. */
object SakeenahAppIconManager {
    private data class Style(val id: String, val alias: String)

    private val styles = listOf(
        Style("classic", "LauncherClassic"),
        Style("night", "LauncherNight"),
        Style("star", "LauncherStar")
    )

    fun currentStyleId(context: Context): String {
        val manager = context.packageManager
        styles.forEach { style ->
            val state = runCatching {
                manager.getComponentEnabledSetting(ComponentName(context.packageName, "${context.packageName}.${style.alias}"))
            }.getOrDefault(PackageManager.COMPONENT_ENABLED_STATE_DEFAULT)
            if (state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED ||
                (style.id == "classic" && state == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT)
            ) return style.id
        }
        return "classic"
    }

    fun applyStyle(context: Context, styleId: String): Boolean {
        val target = styles.firstOrNull { it.id == styleId } ?: return false
        val manager = context.packageManager
        return runCatching {
            styles.forEach { style ->
                val state = if (style == target) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                    else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                manager.setComponentEnabledSetting(
                    ComponentName(context.packageName, "${context.packageName}.${style.alias}"),
                    state,
                    PackageManager.DONT_KILL_APP
                )
            }
        }.isSuccess
    }
}
