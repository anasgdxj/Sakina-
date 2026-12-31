package com.example.core.firebase

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.util.Log
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.CredentialManager
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.GetCredentialCancellationException
import com.example.R
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential.Companion.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL
import com.google.firebase.Firebase
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.auth.GoogleAuthProvider
import com.google.firebase.auth.auth
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withContext

private const val TAG = "Auth"
private const val EXPECTED_ANDROID_SHA1 = "67FDCFA6F45C047CAD84CC065AD60E09B2CACFC8"

tailrec fun Context?.findActivity(): Activity? = when (this) {
    is Activity -> this
    is ContextWrapper -> baseContext.findActivity()
    else -> null
}

fun FirebaseAuth.authStateFlow(): Flow<FirebaseUser?> = callbackFlow {
    val listener = FirebaseAuth.AuthStateListener { auth ->
        trySend(auth.currentUser)
    }
    addAuthStateListener(listener)
    awaitClose { removeAuthStateListener(listener) }
}

private fun webClientId(context: Context): String? = runCatching {
    context.getString(R.string.default_web_client_id).trim()
}.getOrNull()?.takeIf {
    it.endsWith(".apps.googleusercontent.com") && !it.startsWith("ci-only-")
}

private suspend fun requestGoogleIdToken(
    activity: Activity,
    credentialManager: CredentialManager,
    clientId: String
): String {
    val buttonRequest = GetCredentialRequest.Builder()
        .addCredentialOption(
            GetSignInWithGoogleOption.Builder(serverClientId = clientId).build()
        )
        .build()

    val credential = try {
        credentialManager.getCredential(activity, buttonRequest).credential
    } catch (cancelled: GetCredentialCancellationException) {
        throw cancelled
    } catch (primaryError: Exception) {
        Log.w(TAG, "Google button flow failed; retrying with the all-accounts selector.", primaryError)
        val allAccountsOption = GetGoogleIdOption.Builder()
            .setFilterByAuthorizedAccounts(false)
            .setServerClientId(clientId)
            .setAutoSelectEnabled(false)
            .build()
        val fallbackRequest = GetCredentialRequest.Builder()
            .addCredentialOption(allAccountsOption)
            .build()
        credentialManager.getCredential(activity, fallbackRequest).credential
    }

    if (credential !is CustomCredential || credential.type != TYPE_GOOGLE_ID_TOKEN_CREDENTIAL) {
        throw IllegalStateException("Google did not return an ID-token credential.")
    }
    return GoogleIdTokenCredential.createFrom(credential.data).idToken
}

private fun authFailureMessage(error: Exception): String {
    val detail = error.localizedMessage?.trim().orEmpty()
    val normalized = detail.lowercase()
    return when {
        normalized.contains("operation_not_allowed") ||
            normalized.contains("operation-not-allowed") ||
            normalized.contains("provider is disabled") ->
            "تسجيل الدخول بواسطة Google غير مفعّل في Firebase Authentication."

        normalized.contains("developer_error") ||
            normalized.contains("28444") ||
            Regex("\\b10\\b").containsMatchIn(normalized) ||
            normalized.contains("developer console") ||
            normalized.contains("configuration") ->
            "إعداد Google في Firebase غير مكتمل. بصمة SHA-1 المطلوبة لتطبيق Android هي ${EXPECTED_ANDROID_SHA1}. أضفها إلى إعدادات تطبيق Android، فعّل Google، ثم نزّل ملف google-services.json المحدّث."

        normalized.contains("network") ||
            normalized.contains("timeout") ||
            normalized.contains("unavailable") ->
            "تعذّر الاتصال بخدمة تسجيل الدخول. تحقّق من الإنترنت ثم أعد المحاولة."

        error.javaClass.simpleName == "NoCredentialException" ->
            "لم يُعثر على حساب Google متاح على الجهاز. أضف حساب Google إلى الهاتف ثم أعد المحاولة."

        detail.isNotBlank() -> "تعذّر تسجيل الدخول باستخدام Google: $detail"
        else -> "تعذّر تسجيل الدخول باستخدام Google. أعد المحاولة."
    }
}

fun onGoogleSignInClicked(
    context: Context,
    credentialManager: CredentialManager,
    onAuthSuccess: () -> Unit,
    onAuthError: (String) -> Unit,
    scope: CoroutineScope,
    onAuthCancelled: () -> Unit = {}
) {
    val activity = context.findActivity() ?: run {
        onAuthError("تعذّر فتح نافذة تسجيل الدخول من سياق التطبيق الحالي.")
        return
    }
    val clientId = webClientId(context) ?: run {
        onAuthError("إعداد Google غير مكتمل: لم يتم إنشاء Web OAuth Client ID صالح في Firebase.")
        return
    }

    scope.launch {
        try {
            val idToken = requestGoogleIdToken(activity, credentialManager, clientId)
            val result = Firebase.auth.signInWithCredential(
                GoogleAuthProvider.getCredential(idToken, null)
            ).await()
            if (result.user == null || result.user?.isAnonymous == true) {
                throw IllegalStateException("Firebase did not return an authenticated Google user.")
            }
            onAuthSuccess()
        } catch (cancelled: GetCredentialCancellationException) {
            Log.i(TAG, "Google Sign-In was cancelled by the user.")
            onAuthCancelled()
        } catch (cancelled: CancellationException) {
            throw cancelled
        } catch (error: Exception) {
            Log.e(TAG, "Google Sign-In failed (${error.javaClass.simpleName}).", error)
            onAuthError(authFailureMessage(error))
        }
    }
}

fun signOutUser(
    credentialManager: CredentialManager,
    scope: CoroutineScope,
    onSignOutComplete: () -> Unit = {}
) {
    scope.launch {
        withContext(NonCancellable) {
            try {
                credentialManager.clearCredentialState(ClearCredentialStateRequest())
            } catch (error: Exception) {
                Log.w(TAG, "Failed to clear credential state: ${error.message}")
            } finally {
                Firebase.auth.signOut()
                onSignOutComplete()
            }
        }
    }
}
