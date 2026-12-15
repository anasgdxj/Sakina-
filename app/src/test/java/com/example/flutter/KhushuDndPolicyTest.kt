package com.example.flutter

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class KhushuDndPolicyTest {
    @Test
    fun capturesInitialFilterBeforeFirstEnable() {
        assertTrue(
            KhushuDndPolicy.shouldCaptureBaseline(
                wasEnabled = false,
                currentFilter = 1,
                managedFilter = 2
            )
        )
    }

    @Test
    fun recapturesBaselineAfterUserChangesFilterOutsideApp() {
        assertTrue(
            KhushuDndPolicy.shouldCaptureBaseline(
                wasEnabled = true,
                currentFilter = 3,
                managedFilter = 2
            )
        )
    }

    @Test
    fun doesNotReplaceBaselineWhileAppStillOwnsPriorityFilter() {
        assertFalse(
            KhushuDndPolicy.shouldCaptureBaseline(
                wasEnabled = true,
                currentFilter = 2,
                managedFilter = 2
            )
        )
    }

    @Test
    fun restoresOnlyWhileManagedFilterIsStillActive() {
        assertTrue(KhushuDndPolicy.shouldRestorePreviousFilter(2, 2))
        assertFalse(KhushuDndPolicy.shouldRestorePreviousFilter(3, 2))
    }
}
