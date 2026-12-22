package com.example.plus

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PlusEntitlementCacheTest {
    private val now = 1_800_000_000_000L
    private fun entitlement(
        uid: String = "u1",
        isPlus: Boolean = true,
        expires: Long? = null,
        verified: Long = now - 1_000
    ) = PlusEntitlementCache.Entitlement(uid, isPlus, "yearly", expires, verified)

    @Test fun honoursFreshVerifiedPlus() =
        assertTrue(PlusEntitlementCache.isHonoured(entitlement(), "u1", now))

    @Test fun neverHonouredForAnotherAccount() =
        assertFalse(PlusEntitlementCache.isHonoured(entitlement(), "u2", now))

    @Test fun neverHonouredWithoutSignedInUserOrCache() {
        assertFalse(PlusEntitlementCache.isHonoured(entitlement(), null, now))
        assertFalse(PlusEntitlementCache.isHonoured(null, "u1", now))
    }

    @Test fun notHonouredAfterGraceWindow() {
        val stale = entitlement(verified = now - PlusEntitlementCache.GRACE_MS - 1)
        assertFalse(PlusEntitlementCache.isHonoured(stale, "u1", now))
        val edge = entitlement(verified = now - PlusEntitlementCache.GRACE_MS + 1)
        assertTrue(PlusEntitlementCache.isHonoured(edge, "u1", now))
    }

    @Test fun notHonouredPastRealExpiry() {
        assertFalse(PlusEntitlementCache.isHonoured(entitlement(expires = now - 1), "u1", now))
        assertTrue(PlusEntitlementCache.isHonoured(entitlement(expires = now + 60_000), "u1", now))
    }

    @Test fun freeStatusNeverHonoured() =
        assertFalse(PlusEntitlementCache.isHonoured(entitlement(isPlus = false), "u1", now))

    @Test fun rejectsClockTamperingInThePast() =
        assertFalse(PlusEntitlementCache.isHonoured(entitlement(verified = now + 3_600_000), "u1", now))

    @Test fun parsesServerIsoDates() {
        assertEquals(1_798_761_600_000L, PlusEntitlementCache.parseIso("2027-01-01T00:00:00.000Z"))
        assertEquals(1_798_761_600_000L, PlusEntitlementCache.parseIso("2027-01-01T00:00:00Z"))
        assertNull(PlusEntitlementCache.parseIso(""))
        assertNull(PlusEntitlementCache.parseIso("garbage"))
    }

    @Test fun sha256IsStableHex() {
        assertEquals(64, PlusService.sha256("uid").length)
        assertEquals(PlusService.sha256("uid"), PlusService.sha256("uid"))
    }
}
