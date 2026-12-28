package com.example.data.repository

import android.content.Context
import com.example.R
import com.example.core.firebase.OperationType
import com.example.core.firebase.handleFirestoreError
import com.example.data.model.BookmarkItem
import com.example.data.model.CustomDhikr
import com.example.data.model.HabitLog
import com.example.data.model.KhatmahPlan
import com.example.data.model.UserProfile
import com.google.firebase.Firebase
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.auth
import com.google.firebase.firestore.DocumentSnapshot
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.FirebaseFirestoreException
import com.google.firebase.firestore.snapshots
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.emitAll
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.tasks.await

internal object FirestoreBookmarkIdPolicy {
    private val allowedId = Regex("^[A-Za-z0-9_-]{1,128}$")
    private val invalidCharacters = Regex("[^A-Za-z0-9_-]")

    fun fromReferenceId(referenceId: String): String {
        require(referenceId.isNotBlank()) { "Bookmark reference must not be blank." }

        // Preserve the historical ID for ordinary Quran references (for example, 2:255 -> 2_255).
        val legacyCompatible = referenceId.replace(":", "_").take(120)
        if (allowedId.matches(legacyCompatible)) return legacyCompatible

        // Keep unusual references valid and avoid collisions after character replacement.
        val normalized = referenceId.replace(invalidCharacters, "_").take(111)
            .ifBlank { "bookmark" }
        val digest = java.security.MessageDigest.getInstance("SHA-256")
            .digest(referenceId.toByteArray(Charsets.UTF_8))
            .joinToString("") { byte -> "%02x".format(byte) }
            .take(16)
        return "${normalized}_${digest}"
    }
}

class UserSyncRepository(
    private val db: FirebaseFirestore,
    private val auth: FirebaseAuth = Firebase.auth
) {
    constructor(context: Context) : this(
        FirebaseFirestore.getInstance(
            context.applicationContext.getString(R.string.firestore_database_id)
        )
    )

    private fun requireUserId(): String {
        return auth.currentUser?.uid
            ?: throw IllegalStateException("User must be signed in with Google before accessing Firestore.")
    }

    fun observeProfile(userId: String): Flow<UserProfile?> = flow {
        val uid = requireUserId()
        check(uid == userId) { "Signed-in user mismatch" }
        val docRef = db.collection("users").document(userId)
        emitAll(
            docRef.snapshots()
                .map { snapshot ->
                    if (snapshot.exists()) {
                        snapshot.toObject(UserProfile::class.java, DocumentSnapshot.ServerTimestampBehavior.ESTIMATE)
                    } else null
                }
                .catch { error ->
                    unwrapAndLog(error, OperationType.GET, docRef.path, uid)
                    throw error
                }
        )
    }

    suspend fun ensureUserProfileInitialized(
        userId: String,
        displayName: String
    ): Result<Unit> {
        val docPath = "users/$userId"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            val docRef = db.collection("users").document(uid)
            val safeName = displayName.trim().ifEmpty { "Muslim" }.take(80)
            val payload = mapOf(
                "userId" to uid,
                "displayName" to safeName,
                "language" to "ar",
                "themeMode" to "dark",
                "calculationMethod" to "UMM_AL_QURA",
                "cityName" to "Makkah",
                "latitude" to 21.4225,
                "longitude" to 39.8262,
                "dailyQuranGoalPages" to 4,
                "lastReadSurah" to 1,
                "lastReadAyah" to 1,
                "tasbihTotalCount" to 0,
                "notificationsEnabled" to false,
                "createdAt" to FieldValue.serverTimestamp(),
                "updatedAt" to FieldValue.serverTimestamp()
            )
            db.runTransaction { transaction ->
                if (!transaction.get(docRef).exists()) {
                    transaction.set(docRef, payload)
                }
            }.await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.CREATE, docPath)
            Result.failure(e)
        }
    }

    suspend fun updateProfileFields(userId: String, updates: Map<String, Any>): Result<Unit> {
        val docPath = "users/$userId"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            ensureUserProfileInitialized(uid, auth.currentUser?.displayName.orEmpty()).getOrThrow()
            val sanitized = updates.toMutableMap().apply {
                put("updatedAt", FieldValue.serverTimestamp())
            }
            db.collection("users").document(uid).update(sanitized).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.UPDATE, docPath)
            Result.failure(e)
        }
    }

    fun observeBookmarks(userId: String): Flow<List<BookmarkItem>> = flow {
        val uid = requireUserId()
        check(uid == userId)
        val colRef = db.collection("users").document(uid).collection("bookmarks")
        emitAll(
            colRef.snapshots()
                .map { snap ->
                    snap.toObjects(BookmarkItem::class.java, DocumentSnapshot.ServerTimestampBehavior.ESTIMATE)
                        .sortedByDescending { it.createdAt?.seconds ?: 0L }
                }
                .catch { error ->
                    unwrapAndLog(error, OperationType.LIST, colRef.path, uid)
                    throw error
                }
        )
    }

    suspend fun addBookmark(
        userId: String,
        itemType: String,
        title: String,
        subtitle: String,
        surahNumber: Int,
        ayahNumber: Int,
        referenceId: String,
        note: String? = null
    ): Result<Unit> {
        val colPath = "users/$userId/bookmarks"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            val safeRef = FirestoreBookmarkIdPolicy.fromReferenceId(referenceId)
            val docRef = db.collection("users").document(uid).collection("bookmarks").document(safeRef)
            val payload = mutableMapOf<String, Any>(
                "userId" to uid,
                "itemType" to itemType,
                "title" to title.take(160).ifBlank { "Bookmark" },
                "subtitle" to subtitle.take(300),
                "surahNumber" to surahNumber.coerceIn(0, 114),
                "ayahNumber" to ayahNumber.coerceIn(0, 286),
                "referenceId" to referenceId.take(128),
                "createdAt" to FieldValue.serverTimestamp(),
                "updatedAt" to FieldValue.serverTimestamp()
            ).apply {
                note?.let { put("note", it.take(500)) }
            }
            db.runTransaction { transaction ->
                val existing = transaction.get(docRef)
                if (!existing.exists()) {
                    transaction.set(docRef, payload)
                } else if (note != null) {
                    transaction.update(
                        docRef,
                        mapOf(
                            "note" to note.take(500),
                            "updatedAt" to FieldValue.serverTimestamp()
                        )
                    )
                }
            }.await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.CREATE, colPath)
            Result.failure(e)
        }
    }

    suspend fun deleteBookmark(userId: String, bookmarkId: String): Result<Unit> {
        val docPath = "users/$userId/bookmarks/$bookmarkId"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            require(bookmarkId.isNotBlank())
            db.collection("users").document(uid).collection("bookmarks").document(bookmarkId).delete().await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.DELETE, docPath)
            Result.failure(e)
        }
    }

    fun observeKhatmahPlans(userId: String): Flow<List<KhatmahPlan>> = flow {
        val uid = requireUserId()
        check(uid == userId)
        val colRef = db.collection("users").document(uid).collection("khatmahPlans")
        emitAll(
            colRef.snapshots()
                .map { snap ->
                    snap.toObjects(KhatmahPlan::class.java, DocumentSnapshot.ServerTimestampBehavior.ESTIMATE)
                        .sortedByDescending { it.createdAt?.seconds ?: 0L }
                }
                .catch { error ->
                    unwrapAndLog(error, OperationType.LIST, colRef.path, uid)
                    throw error
                }
        )
    }

    suspend fun createKhatmahPlan(
        userId: String,
        title: String,
        planType: String,
        targetDays: Int,
        totalPages: Int = 604
    ): Result<Unit> {
        val colPath = "users/$userId/khatmahPlans"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            val safeDays = targetDays.coerceIn(1, 3650)
            val safeTotal = totalPages.coerceIn(1, 604)
            val dailyTarget = ((safeTotal + safeDays - 1) / safeDays).coerceIn(1, 100)
            val docRef = db.collection("users").document(uid).collection("khatmahPlans").document()
            val payload = mapOf(
                "userId" to uid,
                "title" to title.trim().take(120).ifBlank { "خطة ختمة" },
                "planType" to if (planType == "MEMORIZATION") "MEMORIZATION" else "KHATMAH",
                "targetDays" to safeDays,
                "completedPages" to 0,
                "totalPages" to safeTotal,
                "dailyTargetPages" to dailyTarget,
                "status" to "ACTIVE",
                "createdAt" to FieldValue.serverTimestamp(),
                "updatedAt" to FieldValue.serverTimestamp()
            )
            docRef.set(payload).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.CREATE, colPath)
            Result.failure(e)
        }
    }

    suspend fun advanceKhatmahPlan(
        userId: String,
        plan: KhatmahPlan,
        addPages: Int
    ): Result<Unit> {
        val docPath = "users/$userId/khatmahPlans/${plan.id}"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            if (plan.status == "COMPLETED") {
                return Result.success(Unit)
            }
            val newPages = (plan.completedPages + addPages).coerceIn(0L, plan.totalPages)
            val newStatus = if (newPages >= plan.totalPages) "COMPLETED" else "ACTIVE"
            db.collection("users").document(uid).collection("khatmahPlans").document(plan.id)
                .update(
                    mapOf(
                        "completedPages" to newPages,
                        "status" to newStatus,
                        "updatedAt" to FieldValue.serverTimestamp()
                    )
                ).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.UPDATE, docPath)
            Result.failure(e)
        }
    }

    suspend fun deleteKhatmahPlan(userId: String, planId: String): Result<Unit> {
        val docPath = "users/$userId/khatmahPlans/$planId"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            db.collection("users").document(uid).collection("khatmahPlans").document(planId).delete().await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.DELETE, docPath)
            Result.failure(e)
        }
    }

    fun observeHabitLogs(userId: String): Flow<List<HabitLog>> = flow {
        val uid = requireUserId()
        check(uid == userId)
        val colRef = db.collection("users").document(uid).collection("habitLogs")
        emitAll(
            colRef.snapshots()
                .map { snap ->
                    snap.toObjects(HabitLog::class.java, DocumentSnapshot.ServerTimestampBehavior.ESTIMATE)
                        .sortedByDescending { it.dateKey }
                }
                .catch { error ->
                    unwrapAndLog(error, OperationType.LIST, colRef.path, uid)
                    throw error
                }
        )
    }

    suspend fun upsertHabitLog(
        userId: String,
        log: HabitLog
    ): Result<Unit> {
        val docPath = "users/$userId/habitLogs/${log.dateKey}"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            require(Regex("^\\d{4}-\\d{2}-\\d{2}$").matches(log.dateKey)) { "Invalid dateKey" }
            val docRef = db.collection("users").document(uid).collection("habitLogs").document(log.dateKey)
            val snap = docRef.get().await()
            if (!snap.exists()) {
                val payload = mapOf(
                    "userId" to uid,
                    "dateKey" to log.dateKey,
                    "fajrDone" to log.fajrDone,
                    "dhuhrDone" to log.dhuhrDone,
                    "asrDone" to log.asrDone,
                    "maghribDone" to log.maghribDone,
                    "ishaDone" to log.ishaDone,
                    "quranPagesRead" to log.quranPagesRead.coerceIn(0L, 604L),
                    "morningAdhkarDone" to log.morningAdhkarDone,
                    "eveningAdhkarDone" to log.eveningAdhkarDone,
                    "tasbihCount" to log.tasbihCount.coerceIn(0L, 100_000L),
                    "charityOrGoodDeed" to log.charityOrGoodDeed,
                    "createdAt" to FieldValue.serverTimestamp(),
                    "updatedAt" to FieldValue.serverTimestamp()
                )
                docRef.set(payload).await()
            } else {
                docRef.update(
                    mapOf(
                        "fajrDone" to log.fajrDone,
                        "dhuhrDone" to log.dhuhrDone,
                        "asrDone" to log.asrDone,
                        "maghribDone" to log.maghribDone,
                        "ishaDone" to log.ishaDone,
                        "quranPagesRead" to log.quranPagesRead.coerceIn(0L, 604L),
                        "morningAdhkarDone" to log.morningAdhkarDone,
                        "eveningAdhkarDone" to log.eveningAdhkarDone,
                        "tasbihCount" to log.tasbihCount.coerceIn(0L, 100_000L),
                        "charityOrGoodDeed" to log.charityOrGoodDeed,
                        "updatedAt" to FieldValue.serverTimestamp()
                    )
                ).await()
            }
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.WRITE, docPath)
            Result.failure(e)
        }
    }

    fun observeCustomDhikrs(userId: String): Flow<List<CustomDhikr>> = flow {
        val uid = requireUserId()
        check(uid == userId)
        val colRef = db.collection("users").document(uid).collection("customDhikrs")
        emitAll(
            colRef.snapshots()
                .map { snap ->
                    snap.toObjects(CustomDhikr::class.java, DocumentSnapshot.ServerTimestampBehavior.ESTIMATE)
                        .sortedByDescending { it.createdAt?.seconds ?: 0L }
                }
                .catch { error ->
                    unwrapAndLog(error, OperationType.LIST, colRef.path, uid)
                    throw error
                }
        )
    }

    suspend fun addCustomDhikr(
        userId: String,
        arabicText: String,
        sourceNote: String,
        targetCount: Int
    ): Result<Unit> {
        val colPath = "users/$userId/customDhikrs"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            val docRef = db.collection("users").document(uid).collection("customDhikrs").document()
            val payload = mapOf(
                "userId" to uid,
                "arabicText" to arabicText.trim().take(500),
                "sourceNote" to sourceNote.trim().take(200),
                "targetCount" to targetCount.coerceIn(1, 10000),
                "currentCount" to 0,
                "createdAt" to FieldValue.serverTimestamp(),
                "updatedAt" to FieldValue.serverTimestamp()
            )
            docRef.set(payload).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.CREATE, colPath)
            Result.failure(e)
        }
    }

    suspend fun updateCustomDhikrCount(
        userId: String,
        dhikrId: String,
        newCount: Long
    ): Result<Unit> {
        val docPath = "users/$userId/customDhikrs/$dhikrId"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            db.collection("users").document(uid).collection("customDhikrs").document(dhikrId)
                .update(
                    mapOf(
                        "currentCount" to newCount.coerceIn(0L, 100_000L),
                        "updatedAt" to FieldValue.serverTimestamp()
                    )
                ).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.UPDATE, docPath)
            Result.failure(e)
        }
    }

    suspend fun deleteCustomDhikr(userId: String, dhikrId: String): Result<Unit> {
        val docPath = "users/$userId/customDhikrs/$dhikrId"
        return try {
            val uid = requireUserId()
            check(uid == userId)
            db.collection("users").document(uid).collection("customDhikrs").document(dhikrId).delete().await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.DELETE, docPath)
            Result.failure(e)
        }
    }

    private fun unwrapAndLog(
        error: Throwable,
        operationType: OperationType,
        path: String,
        expectedUid: String
    ) {
        val firestoreError = generateSequence(error) { it.cause }
            .filterIsInstance<FirebaseFirestoreException>()
            .firstOrNull()
        if (firestoreError == null && error is CancellationException) throw error
        val exceptionToLog = firestoreError ?: (error as? Exception)
        if (exceptionToLog != null && auth.currentUser?.uid == expectedUid) {
            handleFirestoreError(exceptionToLog, operationType, path)
        }
    }
}
