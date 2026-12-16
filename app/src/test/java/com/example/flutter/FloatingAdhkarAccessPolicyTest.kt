package com.example.flutter

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class FloatingAdhkarAccessPolicyTest {

    @Test
    fun freeAccountsCanSelectOnlyTheFirstEightStyles() {
        assertTrue((1..8).all { FloatingAdhkarAccessPolicy.isStyleAllowed(it, isPlusActive = false) })
        assertFalse(FloatingAdhkarAccessPolicy.isStyleAllowed(9, isPlusActive = false))
        assertFalse(FloatingAdhkarAccessPolicy.isStyleAllowed(30, isPlusActive = false))
    }

    @Test
    fun plusAccountsCanSelectAllThirtyStyles() {
        assertTrue((1..30).all { FloatingAdhkarAccessPolicy.isStyleAllowed(it, isPlusActive = true) })
    }

    @Test
    fun invalidStyleIdsAreRejectedForEveryAccountType() {
        assertFalse(FloatingAdhkarAccessPolicy.isStyleAllowed(0, isPlusActive = true))
        assertFalse(FloatingAdhkarAccessPolicy.isStyleAllowed(31, isPlusActive = true))
        assertFalse(FloatingAdhkarAccessPolicy.isStyleAllowed(0, isPlusActive = false))
    }
}
