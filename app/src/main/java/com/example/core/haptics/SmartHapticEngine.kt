package com.example.core.haptics

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

object SmartHapticEngine {

    enum class TasbihPulseKind {
        SINGLE_TICK,
        MILESTONE_33,
        TARGET_COMPLETED
    }

    @Suppress("DEPRECATION")
    private fun resolveVibrator(context: Context): Vibrator? {
        val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        return vibrator?.takeIf { it.hasVibrator() }
    }

    /**
     * Subtle Taptic-style micro tick for iOS-like navigation switches, chips, and sliders.
     */
    @Suppress("DEPRECATION")
    fun triggerUiTick(context: Context) {
        val vibrator = resolveVibrator(context) ?: return
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
                vibrator.areAllPrimitivesSupported(VibrationEffect.Composition.PRIMITIVE_TICK)
            ) {
                vibrator.vibrate(
                    VibrationEffect.startComposition()
                        .addPrimitive(VibrationEffect.Composition.PRIMITIVE_TICK, 0.45f)
                        .compose()
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createOneShot(10L, 65))
            } else {
                vibrator.vibrate(10L)
            }
        }
    }

    /**
     * Crisp selection click for context menus, ayah highlight, or action confirmation.
     */
    @Suppress("DEPRECATION")
    fun triggerSelectionClick(context: Context) {
        val vibrator = resolveVibrator(context) ?: return
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
                vibrator.areAllPrimitivesSupported(VibrationEffect.Composition.PRIMITIVE_CLICK)
            ) {
                vibrator.vibrate(
                    VibrationEffect.startComposition()
                        .addPrimitive(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.65f)
                        .compose()
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createOneShot(14L, 95))
            } else {
                vibrator.vibrate(14L)
            }
        }
    }

    /**
     * Soft double-pulse confirmation for saving bookmarks, cloud sync, or completing daily goals.
     */
    @Suppress("DEPRECATION")
    fun triggerSuccess(context: Context) {
        val vibrator = resolveVibrator(context) ?: return
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
                vibrator.areAllPrimitivesSupported(
                    VibrationEffect.Composition.PRIMITIVE_TICK,
                    VibrationEffect.Composition.PRIMITIVE_CLICK
                )
            ) {
                vibrator.vibrate(
                    VibrationEffect.startComposition()
                        .addPrimitive(VibrationEffect.Composition.PRIMITIVE_TICK, 0.5f)
                        .addPrimitive(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.8f, 55)
                        .compose()
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(
                    VibrationEffect.createWaveform(
                        longArrayOf(0, 14, 50, 22),
                        intArrayOf(0, 100, 0, 165),
                        -1
                    )
                )
            } else {
                vibrator.vibrate(longArrayOf(0, 14, 50, 22), -1)
            }
        }
    }

    @Suppress("DEPRECATION")
    fun triggerTasbihPulse(context: Context, kind: TasbihPulseKind) {
        val vibrator = resolveVibrator(context) ?: return

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                when (kind) {
                    TasbihPulseKind.SINGLE_TICK -> {
                        if (vibrator.areAllPrimitivesSupported(VibrationEffect.Composition.PRIMITIVE_TICK)) {
                            vibrator.vibrate(
                                VibrationEffect.startComposition()
                                    .addPrimitive(VibrationEffect.Composition.PRIMITIVE_TICK, 0.58f)
                                    .compose()
                            )
                            return
                        }
                    }
                    TasbihPulseKind.MILESTONE_33 -> {
                        if (vibrator.areAllPrimitivesSupported(
                                VibrationEffect.Composition.PRIMITIVE_CLICK,
                                VibrationEffect.Composition.PRIMITIVE_THUD
                            )
                        ) {
                            vibrator.vibrate(
                                VibrationEffect.startComposition()
                                    .addPrimitive(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.72f)
                                    .addPrimitive(VibrationEffect.Composition.PRIMITIVE_THUD, 0.85f, 65)
                                    .compose()
                            )
                            return
                        }
                    }
                    TasbihPulseKind.TARGET_COMPLETED -> {
                        if (vibrator.areAllPrimitivesSupported(
                                VibrationEffect.Composition.PRIMITIVE_TICK,
                                VibrationEffect.Composition.PRIMITIVE_THUD
                            )
                        ) {
                            vibrator.vibrate(
                                VibrationEffect.startComposition()
                                    .addPrimitive(VibrationEffect.Composition.PRIMITIVE_TICK, 0.65f)
                                    .addPrimitive(VibrationEffect.Composition.PRIMITIVE_TICK, 0.75f, 60)
                                    .addPrimitive(VibrationEffect.Composition.PRIMITIVE_THUD, 1.0f, 80)
                                    .compose()
                            )
                            return
                        }
                    }
                }
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                when (kind) {
                    TasbihPulseKind.SINGLE_TICK -> {
                        vibrator.vibrate(VibrationEffect.createOneShot(18L, 110))
                    }
                    TasbihPulseKind.MILESTONE_33 -> {
                        vibrator.vibrate(
                            VibrationEffect.createWaveform(
                                longArrayOf(0, 35, 65, 55),
                                intArrayOf(0, 150, 0, 210),
                                -1
                            )
                        )
                    }
                    TasbihPulseKind.TARGET_COMPLETED -> {
                        vibrator.vibrate(
                            VibrationEffect.createWaveform(
                                longArrayOf(0, 45, 70, 45, 70, 95),
                                intArrayOf(0, 160, 0, 190, 0, 240),
                                -1
                            )
                        )
                    }
                }
            } else {
                when (kind) {
                    TasbihPulseKind.SINGLE_TICK -> vibrator.vibrate(18L)
                    TasbihPulseKind.MILESTONE_33 -> vibrator.vibrate(longArrayOf(0, 35, 65, 55), -1)
                    TasbihPulseKind.TARGET_COMPLETED -> vibrator.vibrate(longArrayOf(0, 45, 70, 45, 70, 95), -1)
                }
            }
        } catch (_: Throwable) {
        }
    }
}
