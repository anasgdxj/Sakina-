package com.example.data.repository

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FirestoreBookmarkIdPolicyTest {
    @Test
    fun preservesLegacyQuranReferenceIds() {
        assertEquals("2_255", FirestoreBookmarkIdPolicy.fromReferenceId("2:255"))
        assertEquals("surah_1_ayah_7", FirestoreBookmarkIdPolicy.fromReferenceId("surah_1_ayah_7"))
    }

    @Test
    fun sanitizesUnsupportedCharactersAndUsesStableSuffix() {
        val first = FirestoreBookmarkIdPolicy.fromReferenceId("bookmark/with spaces?and#symbols")
        val second = FirestoreBookmarkIdPolicy.fromReferenceId("bookmark/with spaces?and#symbols")

        assertEquals(first, second)
        assertTrue(first.matches(Regex("^[A-Za-z0-9_-]{1,128}$")))
    }

    @Test
    fun boundsLongIdsToFirestoreRulesLimit() {
        val id = FirestoreBookmarkIdPolicy.fromReferenceId("x".repeat(300))
        assertTrue(id.length in 1..128)
        assertTrue(id.matches(Regex("^[A-Za-z0-9_-]{1,128}$")))
    }

    @Test
    fun rejectsBlankReferences() {
        var rejected = false
        try {
            FirestoreBookmarkIdPolicy.fromReferenceId("   ")
        } catch (_: IllegalArgumentException) {
            rejected = true
        }
        assertTrue(rejected)
    }
}
