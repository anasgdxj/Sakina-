package com.example.flutter

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class FloatingAdhkarAccessPolicyTest {

    @Test
    fun allThirtyStylesAreAvailableWithoutPlusMembership() {
        assertTrue((1..30).all { FloatingAdhkarAccessPolicy.isStyleAllowed(it) })
    }

    @Test
    fun invalidStyleIdsAreRejected() {
        assertFalse(FloatingAdhkarAccessPolicy.isStyleAllowed(0))
        assertFalse(FloatingAdhkarAccessPolicy.isStyleAllowed(31))
    }
}
