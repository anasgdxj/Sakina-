package com.example.data.local

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.flow.first
import org.junit.Assert.assertEquals
import org.junit.FixMethodOrder
import org.junit.Test
import org.junit.runners.MethodSorters
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
@FixMethodOrder(MethodSorters.NAME_ASCENDING)
class PrayerReminderPreferencesTest {

    @Test
    fun aPrayerRemindersDefaultToOptOutUntilTheUserEnablesThem() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val store = LocalPreferencesDataStore(context)

        val snapshot = store.prayerSettingsSnapshot()
        val preferences = store.prefsFlow.first()

        assertEquals(false, snapshot["notificationsEnabled"])
        assertEquals(false, preferences.guestNotificationsEnabled)
    }

    @Test
    fun bPersistsSelectedCityAndTimeZoneForAlarmRescheduling() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val store = LocalPreferencesDataStore(context)

        store.updateGuestProfileFields(
            cityName = "إسطنبول",
            latitude = 41.0082,
            longitude = 28.9784,
            calculationMethod = "DIYANET",
            timeZoneId = "Europe/Istanbul",
            usesDeviceTimeZone = false,
            notificationsEnabled = true
        )

        val snapshot = store.prayerSettingsSnapshot()
        assertEquals(true, snapshot["hasExplicitLocation"])
        assertEquals("Europe/Istanbul", snapshot["timeZoneId"])
        assertEquals("DIYANET", snapshot["methodId"])

        val saved = store.prefsFlow.first()
        assertEquals("إسطنبول", saved.guestCityName)
        assertEquals(41.0082, saved.guestLatitude, 0.000001)
        assertEquals(28.9784, saved.guestLongitude, 0.000001)
        assertEquals("DIYANET", saved.guestCalculationMethod)
        assertEquals("Europe/Istanbul", saved.guestTimeZoneId)
        assertEquals(false, saved.guestUsesDeviceTimeZone)
        assertEquals(true, saved.guestNotificationsEnabled)
    }

    @Test
    fun cKeepsPrayerRemindersExplicitlyDisabledAfterRestoringAPrayerCity() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val store = LocalPreferencesDataStore(context)

        store.updateGuestProfileFields(
            cityName = "Bucharest",
            latitude = 44.4268,
            longitude = 26.1025,
            calculationMethod = "MWL",
            timeZoneId = "Europe/Bucharest",
            usesDeviceTimeZone = false,
            notificationsEnabled = false
        )

        val snapshot = store.prayerSettingsSnapshot()
        val saved = store.prefsFlow.first()

        assertEquals(true, snapshot["hasExplicitLocation"])
        assertEquals(false, snapshot["notificationsEnabled"])
        assertEquals(false, saved.guestNotificationsEnabled)
    }
}
