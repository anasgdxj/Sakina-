package com.example.widgets

import android.content.Context
import android.content.Intent
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class TasbihAppWidgetProviderTest {

    private lateinit var context: Context
    private lateinit var provider: TasbihAppWidgetProvider

    @Before
    fun setUp() {
        context = RuntimeEnvironment.getApplication()
        provider = TasbihAppWidgetProvider()
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit()
            .clear()
            .commit()
    }

    @Test
    fun homeScreenIncrementUpdatesTheFlutterSharedCounter() {
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit()
            .putLong("flutter.tasbih_count", 12L)
            .commit()

        provider.onReceive(
            context,
            Intent(context, TasbihAppWidgetProvider::class.java)
                .setAction(TasbihAppWidgetProvider.ACTION_INCREMENT)
        )

        val actual = context.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE
        ).getLong("flutter.tasbih_count", 0L)
        assertEquals(13L, actual)
    }

    @Test
    fun homeScreenResetClearsTheFlutterSharedCounter() {
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit()
            .putLong("flutter.tasbih_count", 88L)
            .commit()

        provider.onReceive(
            context,
            Intent(context, TasbihAppWidgetProvider::class.java)
                .setAction(TasbihAppWidgetProvider.ACTION_RESET)
        )

        val actual = context.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE
        ).getLong("flutter.tasbih_count", -1L)
        assertEquals(0L, actual)
    }
}
