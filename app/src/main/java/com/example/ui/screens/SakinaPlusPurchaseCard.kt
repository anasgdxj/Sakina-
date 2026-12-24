package com.example.ui.screens

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.example.core.i18n.AppLanguage
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.theme.GoldLuminous
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.SapphireVoid
import com.google.firebase.functions.FirebaseFunctions

private fun Uri.isTrustedDodoHttpsUrl(): Boolean {
    val normalizedHost = host?.lowercase() ?: return false
    val isDodoHost = normalizedHost == "dodopayments.com" ||
        normalizedHost.endsWith(".dodopayments.com")
    return scheme.equals("https", ignoreCase = true) &&
        isDodoHost &&
        userInfo == null &&
        (port == -1 || port == 443)
}

private data class SakinaPlusPlan(
    val id: String,
    val title: String,
    val price: String,
    val description: String
)

@Composable
fun SakinaPlusPurchaseCard(
    isSignedIn: Boolean,
    language: AppLanguage
) {
    val context = LocalContext.current
    val glass = LocalSakeenahGlass.current
    var loadingPlan by remember { mutableStateOf<String?>(null) }
    var message by remember { mutableStateOf<String?>(null) }
    var membershipMessage by remember { mutableStateOf<String?>(null) }
    var isPremium by remember { mutableStateOf(false) }
    var canManageMembership by remember { mutableStateOf(false) }
    val lifecycleOwner = LocalLifecycleOwner.current

    val refreshEntitlement = remember(isSignedIn, language) {
        {
            if (isSignedIn) {
                FirebaseFunctions.getInstance()
                    .getHttpsCallable("getSakinaEntitlement")
                    .call()
                    .addOnSuccessListener { result ->
                        val data = result.data as? Map<*, *>
                        isPremium = data?.get("isPremium") as? Boolean ?: false
                        canManageMembership = data?.get("canManage") as? Boolean ?: false
                        membershipMessage = when (language) {
                            AppLanguage.ARABIC -> if (isPremium) "عضوية سكينة بلس مفعّلة على حسابك" else "لا توجد عضوية مفعّلة حالياً"
                            AppLanguage.ENGLISH -> if (isPremium) "Sakina Plus is active on your account" else "No active membership yet"
                            AppLanguage.TURKISH -> if (isPremium) "Sakina Plus hesabınızda etkin" else "Henüz etkin bir üyelik yok"
                        }
                    }
                    .addOnFailureListener {
                        membershipMessage = when (language) {
                            AppLanguage.ARABIC -> "تعذر التحقق من حالة العضوية الآن"
                            AppLanguage.ENGLISH -> "Membership status could not be checked right now"
                            AppLanguage.TURKISH -> "Üyelik durumu şu anda kontrol edilemedi"
                        }
                    }
            } else {
                isPremium = false
                canManageMembership = false
                membershipMessage = when (language) {
                    AppLanguage.ARABIC -> "سجّل الدخول لربط العضوية بحسابك"
                    AppLanguage.ENGLISH -> "Sign in to link membership to your account"
                    AppLanguage.TURKISH -> "Üyeliğinizi hesabınıza bağlamak için giriş yapın"
                }
            }
        }
    }

    LaunchedEffect(isSignedIn, refreshEntitlement) { refreshEntitlement() }

    DisposableEffect(lifecycleOwner, isSignedIn, refreshEntitlement) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) refreshEntitlement()
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
    }

    val plans = remember(language) {
        when (language) {
            AppLanguage.ARABIC -> listOf(
                SakinaPlusPlan("monthly", "شهري", "$2.99", "اشتراك يتجدد شهرياً"),
                SakinaPlusPlan("yearly", "سنوي · أفضل قيمة", "$24.99", "اشتراك يتجدد سنوياً"),
                SakinaPlusPlan("lifetime", "مدى الحياة", "$59.99", "دفعة واحدة دون تجديد")
            )
            AppLanguage.ENGLISH -> listOf(
                SakinaPlusPlan("monthly", "Monthly", "$2.99", "Billed monthly"),
                SakinaPlusPlan("yearly", "Yearly · Best value", "$24.99", "Billed annually"),
                SakinaPlusPlan("lifetime", "Lifetime", "$59.99", "One-time payment")
            )
            AppLanguage.TURKISH -> listOf(
                SakinaPlusPlan("monthly", "Aylık", "$2.99", "Aylık yenilenir"),
                SakinaPlusPlan("yearly", "Yıllık · En avantajlı", "$24.99", "Yıllık yenilenir"),
                SakinaPlusPlan("lifetime", "Ömür boyu", "$59.99", "Tek seferlik ödeme")
            )
        }
    }

    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        BentoSectionHeader(
            title = when (language) {
                AppLanguage.ARABIC -> "سكينة بلس"
                AppLanguage.ENGLISH -> "Sakina Plus"
                AppLanguage.TURKISH -> "Sakina Plus"
            },
            subtitle = when (language) {
                AppLanguage.ARABIC -> "مساحة أوسع لمتابعة رحلتك الإيمانية"
                AppLanguage.ENGLISH -> "More room for your spiritual journey"
                AppLanguage.TURKISH -> "Manevi yolculuğunuz için daha fazlası"
            }
        )

        LiquidGlassCard(isGoldAccented = isPremium) {
            Text(
                text = membershipMessage ?: when (language) {
                    AppLanguage.ARABIC -> "جارٍ التحقق من حالة العضوية…"
                    AppLanguage.ENGLISH -> "Checking membership status…"
                    AppLanguage.TURKISH -> "Üyelik durumu kontrol ediliyor…"
                },
                style = MaterialTheme.typography.titleSmall,
                color = if (isPremium) glass.accentGold else glass.textSecondary,
                fontWeight = FontWeight.SemiBold
            )
            Spacer(Modifier.height(8.dp))
            Text(
                text = when (language) {
                    AppLanguage.ARABIC -> "مزايا إضافية مع بقاء الأساسيات مجانية دائماً"
                    AppLanguage.ENGLISH -> "More features. Core worship tools stay free."
                    AppLanguage.TURKISH -> "Daha fazla özellik. Temel ibadet araçları daima ücretsiz."
                },
                style = MaterialTheme.typography.titleMedium,
                color = glass.textPrimary,
                fontWeight = FontWeight.Bold
            )
            Spacer(Modifier.height(8.dp))
            val benefits = when (language) {
                AppLanguage.ARABIC -> listOf(
                    "مزامنة سحابية للختمة والمحفوظات",
                    "5 خطوط كاملة وأيقونات بديلة",
                    "30 نمطاً للجزيرة العائمة للأذكار",
                    "تنبيهات يومية مخصصة غير محدودة",
                    "تحليلات متقدمة لتقدم الختمة والورد"
                )
                AppLanguage.ENGLISH -> listOf(
                    "Cloud sync for Quran progress and bookmarks",
                    "All 5 fonts and alternative app icons",
                    "30 floating Dhikr island styles",
                    "Unlimited personalized daily reminders",
                    "Advanced Khatmah and wird analytics"
                )
                AppLanguage.TURKISH -> listOf(
                    "Hatim ilerlemesi ve yer imleri için bulut eşitleme",
                    "5 yazı tipinin tamamı ve alternatif uygulama simgeleri",
                    "Zikir yüzen adası için 30 stil",
                    "Sınırsız kişiselleştirilmiş günlük hatırlatıcı",
                    "Gelişmiş hatim ve vird analizleri"
                )
            }
            benefits.forEach { benefit ->
                Text(
                    text = "✓  $benefit",
                    style = MaterialTheme.typography.bodyMedium,
                    color = glass.textSecondary,
                    modifier = Modifier.padding(vertical = 3.dp)
                )
            }
        }

        if (!isPremium) {
            plans.forEach { plan ->
                LiquidGlassCard(isGoldAccented = plan.id == "yearly") {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = plan.title,
                                style = MaterialTheme.typography.titleMedium,
                                color = glass.textPrimary,
                                fontWeight = FontWeight.SemiBold
                            )
                            Text(
                                text = plan.description,
                                style = MaterialTheme.typography.bodySmall,
                                color = glass.textSecondary
                            )
                        }
                        Text(
                            text = plan.price,
                            style = MaterialTheme.typography.titleLarge,
                            color = glass.accentGold,
                            fontWeight = FontWeight.Bold
                        )
                    }
                    Spacer(Modifier.height(10.dp))
                    Button(
                        onClick = {
                            if (!isSignedIn) {
                                message = when (language) {
                                    AppLanguage.ARABIC -> "سجّل الدخول أولاً لحفظ اشتراكك على حسابك."
                                    AppLanguage.ENGLISH -> "Sign in first so your membership is linked to your account."
                                    AppLanguage.TURKISH -> "Üyeliğinizi hesabınıza bağlamak için önce giriş yapın."
                                }
                            } else {
                                loadingPlan = plan.id
                                message = null
                                FirebaseFunctions.getInstance()
                                    .getHttpsCallable("createSakinaCheckout")
                                    .call(mapOf("plan" to plan.id))
                                    .addOnSuccessListener { result ->
                                        loadingPlan = null
                                        val data = result.data as? Map<*, *>
                                        val checkoutUrl = data?.get("checkoutUrl") as? String
                                        val uri = runCatching { Uri.parse(checkoutUrl ?: "") }.getOrNull()
                                        if (uri != null && uri.isTrustedDodoHttpsUrl()) {
                                            context.startActivity(Intent(Intent.ACTION_VIEW, uri))
                                        } else {
                                            message = when (language) {
                                                AppLanguage.ARABIC -> "تعذر إنشاء رابط الدفع. حاول لاحقاً."
                                                AppLanguage.ENGLISH -> "Could not create the checkout link. Please try again."
                                                AppLanguage.TURKISH -> "Ödeme bağlantısı oluşturulamadı. Lütfen tekrar deneyin."
                                            }
                                        }
                                    }
                                    .addOnFailureListener {
                                        loadingPlan = null
                                        message = it.localizedMessage ?: when (language) {
                                            AppLanguage.ARABIC -> "خدمة الاشتراكات غير جاهزة بعد."
                                            AppLanguage.ENGLISH -> "Membership checkout is not configured yet."
                                            AppLanguage.TURKISH -> "Üyelik ödemesi henüz yapılandırılmadı."
                                        }
                                    }
                            }
                        },
                        enabled = loadingPlan == null,
                        modifier = Modifier.fillMaxWidth().height(48.dp),
                        shape = RoundedCornerShape(15.dp),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = GoldLuminous,
                            contentColor = SapphireVoid
                        )
                    ) {
                        if (loadingPlan == plan.id) {
                            CircularProgressIndicator(
                                modifier = Modifier.height(18.dp),
                                strokeWidth = 2.dp,
                                color = SapphireVoid
                            )
                        } else {
                            Text(
                                text = when (language) {
                                    AppLanguage.ARABIC -> if (isSignedIn) "اشترك الآن" else "سجّل الدخول للمتابعة"
                                    AppLanguage.ENGLISH -> if (isSignedIn) "Continue to checkout" else "Sign in to continue"
                                    AppLanguage.TURKISH -> if (isSignedIn) "Ödemeye devam et" else "Devam etmek için giriş yapın"
                                },
                                fontWeight = FontWeight.Bold
                            )
                        }
                    }
                }
            }
        }

        if (isPremium && canManageMembership) {
            Button(
                onClick = {
                    loadingPlan = "portal"
                    message = null
                    FirebaseFunctions.getInstance()
                        .getHttpsCallable("createSakinaCustomerPortal")
                        .call()
                        .addOnSuccessListener { result ->
                            loadingPlan = null
                            val data = result.data as? Map<*, *>
                            val portalUrl = data?.get("portalUrl") as? String
                            val uri = runCatching { Uri.parse(portalUrl ?: "") }.getOrNull()
                            if (uri != null && uri.isTrustedDodoHttpsUrl()) {
                                context.startActivity(Intent(Intent.ACTION_VIEW, uri))
                            } else {
                                message = when (language) {
                                    AppLanguage.ARABIC -> "تعذر فتح إدارة الاشتراك. حاول لاحقاً."
                                    AppLanguage.ENGLISH -> "Could not open membership management. Please try again."
                                    AppLanguage.TURKISH -> "Üyelik yönetimi açılamadı. Lütfen tekrar deneyin."
                                }
                            }
                        }
                        .addOnFailureListener { error ->
                            loadingPlan = null
                            message = error.localizedMessage ?: when (language) {
                                AppLanguage.ARABIC -> "إدارة الاشتراك غير متاحة حالياً."
                                AppLanguage.ENGLISH -> "Membership management is unavailable right now."
                                AppLanguage.TURKISH -> "Üyelik yönetimi şu anda kullanılamıyor."
                            }
                        }
                },
                enabled = loadingPlan == null,
                modifier = Modifier.fillMaxWidth().height(48.dp),
                shape = RoundedCornerShape(15.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = SapphireVoid,
                    contentColor = GoldLuminous
                )
            ) {
                if (loadingPlan == "portal") {
                    CircularProgressIndicator(
                        modifier = Modifier.height(18.dp),
                        strokeWidth = 2.dp,
                        color = GoldLuminous
                    )
                } else {
                    Text(
                        text = when (language) {
                            AppLanguage.ARABIC -> "إدارة الاشتراك والفواتير"
                            AppLanguage.ENGLISH -> "Manage subscription and billing"
                            AppLanguage.TURKISH -> "Aboneliği ve ödemeleri yönet"
                        },
                        fontWeight = FontWeight.Bold
                    )
                }
            }
        }

        if (message != null) {
            Text(
                text = message.orEmpty(),
                style = MaterialTheme.typography.bodySmall,
                color = glass.textSecondary
            )
        }

        Text(
            text = when (language) {
                AppLanguage.ARABIC -> "القرآن والصلاة والأذكار الأساسية تبقى مجانية. لا يتم تفعيل بلس إلا بعد تأكيد الدفع من الخادم."
                AppLanguage.ENGLISH -> "Quran, prayer, and core Dhikr features remain free. Plus activates only after server payment confirmation."
                AppLanguage.TURKISH -> "Kur'an, namaz ve temel zikir özellikleri ücretsiz kalır. Plus yalnızca sunucu ödeme onayından sonra etkinleşir."
            },
            style = MaterialTheme.typography.bodySmall,
            color = glass.textMuted
        )
    }
}
