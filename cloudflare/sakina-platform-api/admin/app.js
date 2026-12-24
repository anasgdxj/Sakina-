import { initializeApp, getApp, getApps } from "https://www.gstatic.com/firebasejs/11.10.0/firebase-app.js";
import {
  getAuth,
  GoogleAuthProvider,
  onAuthStateChanged,
  signInWithPopup,
  signOut,
} from "https://www.gstatic.com/firebasejs/11.10.0/firebase-auth.js";

const $ = (id) => document.getElementById(id);
let auth = null;
let currentUser = null;
let currentView = "overview";
let cachedContent = [];

const viewMeta = {
  overview: { title: "حالة منصة سكينة", description: "مؤشرات موثقة عن البيانات والخدمات التي تم نقلها.", eyebrow: "OVERVIEW" },
  migration: { title: "سجل ترحيل نور الأبد", description: "الأصول القديمة المحفوظة داخل منظومة سكينة.", eyebrow: "MIGRATION" },
  reviews: { title: "مراجعة آراء سكينة", description: "اعتماد المراجعات قبل ظهورها في الموقع العام.", eyebrow: "MODERATION" },\n  contacts: { title: "رسائل التواصل", description: "مراجعة الرسائل الواردة من موقع سكينة.", eyebrow: "CONTACT INBOX" },
  publisher: { title: "مركز المحتوى والنشر", description: "مكتبة المحتوى وقائمة المنشورات المتوقفة.", eyebrow: "PUBLISHER" },
};

function escapeHtml(value) {
  return String(value ?? "").replace(/[&<>"']/g, (character) => ({
    "&": "&amp;",
    "<": "&lt;",
    ">": "&gt;",
    '"': "&quot;",
    "'": "&#39;",
  })[character]);
}

function formatDate(value) {
  if (!value) return "—";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return "—";
  return new Intl.DateTimeFormat("ar", {
    dateStyle: "medium",
    timeStyle: "short",
  }).format(date);
}

function showLoginError(message) {
  const box = $("login-error");
  box.textContent = message;
  box.hidden = !message;
}

function showDashboardError(message) {
  const box = $("dashboard-error");
  box.textContent = message;
  box.hidden = !message;
}

function showLoginScreen(message = "") {
  $("app-shell").hidden = true;
  $("login-screen").hidden = false;
  showLoginError(message);
}

function showApp() {
  $("login-screen").hidden = true;
  $("app-shell").hidden = false;
}

async function api(path, options = {}) {
  if (!currentUser) throw new Error("انتهت جلسة الدخول. سجّل الدخول مجدداً.");
  const token = await currentUser.getIdToken();
  const response = await fetch(path, {
    method: options.method || "GET",
    headers: {
      "Accept": "application/json",
      "Authorization": "Bearer " + token,
      ...(options.body ? { "Content-Type": "application/json" } : {}),
    },
    body: options.body ? JSON.stringify(options.body) : undefined,
    cache: "no-store",
  });

  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    const error = new Error(payload.error || "تعذر تنفيذ الطلب.");
    error.status = response.status;
    throw error;
  }
  return payload;
}

function activateView(view) {
  if (!viewMeta[view]) return;
  currentView = view;
  document.querySelectorAll(".nav-item").forEach((button) => {
    button.classList.toggle("active", button.dataset.view === view);
  });
  document.querySelectorAll(".view-panel").forEach((panel) => {
    const active = panel.dataset.panel === view;
    panel.hidden = !active;
    panel.classList.toggle("active", active);
  });
  $("breadcrumb-current").textContent = view === "overview" ? "نظرة عامة"
    : view === "migration" ? "سجل الترحيل"
      : view === "reviews" ? "مراجعة الآراء" : "مركز المحتوى";
  $("page-title").textContent = viewMeta[view].title;
  $("page-description").textContent = viewMeta[view].description;
  $("page-eyebrow").textContent = viewMeta[view].eyebrow;
  $("sidebar").classList.remove("open");
  showDashboardError("");
  loadView(view).catch((error) => showDashboardError(error.message));
}

async function loadView(view) {
  if (view === "overview") return loadOverview();
  if (view === "migration") return loadMigration();
  if (view === "reviews") return loadReviews();
  if (view === "publisher") return loadPublisher();
}

async function loadOverview() {
  const data = await api("/api/admin/overview");
  const counts = data.counts || {};
  $("admin-email").textContent = data.email || currentUser?.email || "المشرف";
  $("admin-role").textContent = roleLabel(data.role);
  $("count-legacy-users").textContent = number(counts.legacyUsers);
  $("count-legacy-memberships").textContent = number(counts.legacyMemberships);
  $("count-content").textContent = number(counts.content);
  $("count-paused-posts").textContent = number(counts.pausedPosts);\n  $("contacts-count").textContent = number(counts.pendingContacts);\n  $("contacts-count").hidden = Number(counts.pendingContacts || 0) === 0;
  $("reviews-count").textContent = number(counts.pendingReviews);
  $("reviews-count").hidden = Number(counts.pendingReviews || 0) === 0;
  $("updated-at").textContent = formatDate(data.serverTime);
  $("overview-migration-list").innerHTML = [
    statusRow("الحسابات القديمة", counts.legacyUsers, "محفوظة في الأرشيف"),
    statusRow("سجلات العضوية", counts.legacyMemberships, "منفصلة عن Plus"),
    statusRow("محتوى النشر", counts.content, "معطّل"),
    statusRow("قائمة النشر", counts.pausedPosts, "مسودات متوقفة"),
    statusRow("سجل التسليم", counts.sentHistory, "للتوثيق فقط"),
  ].join("");
}

function statusRow(label, value, note) {
  return `<div class="status-row"><span>${escapeHtml(label)} · ${number(value)}</span><strong>${escapeHtml(note)}</strong></div>`;
}

function number(value) {
  return new Intl.NumberFormat("ar").format(Number(value || 0));
}

function roleLabel(role) {
  return ({ owner: "مالك المنصة", admin: "مشرف", support: "دعم", viewer: "عرض فقط" })[role] || "صلاحية محدودة";
}

async function loadMigration() {
  const data = await api("/api/admin/migration");
  const rows = Array.isArray(data.imports) ? data.imports : [];
  $("migration-body").innerHTML = rows.length ? rows.map((item) => `
    <tr>
      <td><strong>${escapeHtml(item.source_database)}</strong></td>
      <td>${escapeHtml(item.source_system)}</td>
      <td>${number(item.record_count)}</td>
      <td>${escapeHtml(formatDate(item.imported_at))}</td>
      <td><span class="status-pill">تم النسخ</span></td>
    </tr>
  `).join("") : '<tr><td class="empty-cell" colspan="5">لا توجد عمليات ترحيل مسجلة.</td></tr>';
}

async function loadContacts() {
  const data = await api("/api/admin/contacts?status=NEW");
  const contacts = Array.isArray(data.contacts) ? data.contacts : [];
  $("contacts-status-chip").textContent = number(contacts.length) + " رسائل جديدة";
  $("contacts-count").textContent = number(contacts.length);
  $("contacts-count").hidden = contacts.length === 0;
  if (!contacts.length) {
    $("contacts-list").innerHTML = '<div class="surface empty-state">لا توجد رسائل جديدة حالياً.</div>';
    return;
  }
  $("contacts-list").innerHTML = contacts.map((item) => `
    <article class="contact-card">
      <div class="contact-head">
        <div><strong>${escapeHtml(item.subject)}</strong><small>${escapeHtml(item.name)} · ${escapeHtml(item.email)}</small></div>
        <time>${escapeHtml(formatDate(item.created_at))}</time>
      </div>
      <p>${escapeHtml(item.message)}</p>
      <div class="contact-actions">
        <a class="action-button" href="mailto:${encodeURIComponent(item.email)}?subject=${encodeURIComponent("رد بخصوص: " + item.subject)}">الرد بالبريد</a>
        <button class="action-button approve" type="button" data-contact-id="${escapeHtml(item.id)}" data-contact-status="READ">تحديد كمقروءة</button>
        <button class="action-button reject" type="button" data-contact-id="${escapeHtml(item.id)}" data-contact-status="RESOLVED">إغلاق الرسالة</button>
      </div>
    </article>
  `).join("");
}

async function loadReviews() {
  const data = await api("/api/admin/reviews?status=pending");
  const reviews = Array.isArray(data.reviews) ? data.reviews : [];
  $("review-status-chip").textContent = number(reviews.length) + " بانتظار المراجعة";
  $("reviews-count").textContent = number(reviews.length);
  $("reviews-count").hidden = reviews.length === 0;
  if (!reviews.length) {
    $("reviews-list").innerHTML = '<div class="surface empty-state">لا توجد مراجعات بانتظار المراجعة حالياً.</div>';
    return;
  }
  $("reviews-list").innerHTML = reviews.map((review) => `
    <article class="review-card">
      <div class="review-card-head">
        <strong>${escapeHtml(review.display_name || "مستخدم سكينة")}</strong>
        <time>${escapeHtml(formatDate(review.created_at))}</time>
      </div>
      <div class="review-stars" aria-label="التقييم ${Number(review.rating) || 0} من 5">${"★".repeat(Math.max(0, Math.min(5, Number(review.rating) || 0)))}${"☆".repeat(5 - Math.max(0, Math.min(5, Number(review.rating) || 0)))}</div>
      <p>${escapeHtml(review.comment)}</p>
      <div class="review-actions">
        <button class="action-button approve" type="button" data-review-id="${escapeHtml(review.id)}" data-review-status="approved">اعتماد</button>
        <button class="action-button reject" type="button" data-review-id="${escapeHtml(review.id)}" data-review-status="rejected">رفض</button>
      </div>
    </article>
  `).join("");
}

async function loadPublisher() {
  const data = await api("/api/admin/publisher/content");
  cachedContent = Array.isArray(data.content) ? data.content : [];
  $("content-total").textContent = number(cachedContent.length) + " عنصر";
  $("publisher-content-list").innerHTML = cachedContent.length ? cachedContent.map((item) => `
    <div class="publisher-row">
      <div class="publisher-main">
        <strong>${escapeHtml(item.title)}</strong>
        <small>${escapeHtml(item.slot)} · ${escapeHtml(item.source_label)} · ${escapeHtml(item.source_system)}</small>
      </div>
      <span class="content-disabled">متوقف</span>
      <button class="edit-content" type="button" data-edit-content="${escapeHtml(item.id)}">مراجعة</button>
    </div>
  `).join("") : '<div class="empty-state">لا توجد عناصر في مكتبة المحتوى.</div>';

  const queueData = await api("/api/admin/publisher/queue");
  const queue = Array.isArray(queueData.queue) ? queueData.queue : [];
  const manual = Array.isArray(queueData.manual) ? queueData.manual : [];
  $("queue-total").textContent = number(queue.length + manual.length) + " منشور";
  const queueMarkup = queue.map((item) => `
    <div class="queue-row">
      <div class="queue-main">
        <strong>${escapeHtml(item.title)}</strong>
        <small>${escapeHtml(item.local_date)} · ${escapeHtml(item.slot)} · الحالة القديمة: ${escapeHtml(item.legacy_status || "—")}</small>
      </div>
      <span class="queue-paused">${escapeHtml(item.status)}</span>
      ${item.status === "paused_draft" ? `<button class="action-button reject" type="button" data-queue-id="${escapeHtml(item.id)}" data-queue-status="skipped">تخطي</button>` : ""}
    </div>
  `).join("");
  const manualMarkup = manual.map((item) => `
    <div class="queue-row">
      <div class="queue-main"><strong>${escapeHtml(item.title)}</strong><small>منشور يدوي · ${escapeHtml(formatDate(item.publish_at))}</small></div>
      <span class="queue-paused">${escapeHtml(item.status)}</span>
    </div>
  `).join("");
  $("publisher-queue-list").innerHTML = queueMarkup + manualMarkup || '<div class="empty-state">قائمة النشر فارغة.</div>';
}

function openContentEditor(id) {
  const item = cachedContent.find((candidate) => candidate.id === id);
  if (!item) return;
  $("content-id").value = item.id;
  $("content-title").value = item.title || "";
  $("content-body").value = item.body || "";
  $("content-source-url").value = item.source_url || "";
  $("content-error").textContent = "";
  $("content-dialog").showModal();
}

async function refreshCurrentView() {
  const button = $("refresh-button");
  button.disabled = true;
  try {
    await loadOverview();
    if (currentView !== "overview") await loadView(currentView);
    $("updated-at").textContent = formatDate(new Date());
    showDashboardError("");
  } catch (error) {
    showDashboardError(error.message);
  } finally {
    button.disabled = false;
  }
}

function bindEvents() {
  document.querySelectorAll("[data-view]").forEach((button) => {
    button.addEventListener("click", () => activateView(button.dataset.view));
  });

  $("google-login").addEventListener("click", async () => {
    if (!auth) return;
    showLoginError("");
    $("google-login").disabled = true;
    try {
      const provider = new GoogleAuthProvider();
      provider.setCustomParameters({ prompt: "select_account" });
      await signInWithPopup(auth, provider);
    } catch (error) {
      showLoginError(friendlyAuthError(error));
    } finally {
      $("google-login").disabled = false;
    }
  });

  $("logout-button").addEventListener("click", async () => {
    if (auth) await signOut(auth);
    currentUser = null;
    showLoginScreen();
  });

  $("refresh-button").addEventListener("click", refreshCurrentView);
  $("mobile-menu").addEventListener("click", () => $("sidebar").classList.toggle("open"));

  $("contacts-list").addEventListener("click", async (event) => {
    const button = event.target.closest("[data-contact-id]");
    if (!button) return;
    button.disabled = true;
    try {
      await api("/api/admin/contacts/" + encodeURIComponent(button.dataset.contactId), {
        method: "PATCH",
        body: { status: button.dataset.contactStatus },
      });
      await loadContacts();
      await loadOverview();
    } catch (error) {
      showDashboardError(error.message);
      button.disabled = false;
    }
  });

  $("reviews-list").addEventListener("click", async (event) => {
    const button = event.target.closest("[data-review-id]");
    if (!button) return;
    button.disabled = true;
    try {
      await api("/api/admin/reviews/" + encodeURIComponent(button.dataset.reviewId), {
        method: "PATCH",
        body: { status: button.dataset.reviewStatus },
      });
      await loadReviews();
      await loadOverview();
    } catch (error) {
      showDashboardError(error.message);
      button.disabled = false;
    }
  });

  $("publisher-content-list").addEventListener("click", (event) => {
    const button = event.target.closest("[data-edit-content]");
    if (button) openContentEditor(button.dataset.editContent);
  });

  $("publisher-queue-list").addEventListener("click", async (event) => {
    const button = event.target.closest("[data-queue-id]");
    if (!button) return;
    button.disabled = true;
    try {
      await api("/api/admin/publisher/queue/" + encodeURIComponent(button.dataset.queueId), {
        method: "PATCH",
        body: { status: button.dataset.queueStatus },
      });
      await loadPublisher();
    } catch (error) {
      showDashboardError(error.message);
      button.disabled = false;
    }
  });

  $("content-form").addEventListener("submit", async (event) => {
    event.preventDefault();
    const id = $("content-id").value;
    const save = $("content-save");
    save.disabled = true;
    $("content-error").textContent = "";
    try {
      await api("/api/admin/publisher/content/" + encodeURIComponent(id), {
        method: "PATCH",
        body: {
          title: $("content-title").value,
          body: $("content-body").value,
          sourceUrl: $("content-source-url").value,
        },
      });
      $("content-dialog").close();
      await loadPublisher();
      showDashboardError("");
    } catch (error) {
      $("content-error").textContent = error.message;
    } finally {
      save.disabled = false;
    }
  });

  $("dialog-close").addEventListener("click", () => $("content-dialog").close());
  $("dialog-cancel").addEventListener("click", () => $("content-dialog").close());
}

function friendlyAuthError(error) {
  const code = String(error?.code || "");
  if (code.includes("auth/popup-closed-by-user")) return "تم إغلاق نافذة تسجيل الدخول.";
  if (code.includes("auth/unauthorized-domain")) return "يجب إضافة نطاق لوحة سكينة إلى Authorized domains في Firebase.";
  if (code.includes("auth/popup-blocked")) return "المتصفح منع نافذة الدخول. اسمح بالنوافذ المنبثقة ثم أعد المحاولة.";
  if (code.includes("auth/network-request-failed")) return "تعذر الاتصال بخدمة تسجيل الدخول.";
  return error?.message || "تعذر تسجيل الدخول باستخدام Google.";
}

async function bootstrap() {
  bindEvents();
  try {
    const response = await fetch("/api/config", { cache: "no-store" });
    if (!response.ok) throw new Error("تعذر قراءة إعدادات هوية سكينة.");
    const result = await response.json();
    if (!result.configured || !result.config) {
      $("config-warning-text").textContent = result.message || "إعدادات Firebase غير مكتملة.";
      $("config-warning").hidden = false;
      $("google-login").disabled = true;
      return;
    }

    const app = getApps().length ? getApp() : initializeApp(result.config);
    auth = getAuth(app);
    onAuthStateChanged(auth, async (user) => {
      currentUser = user;
      if (!user) {
        showLoginScreen();
        return;
      }
      try {
        const data = await api("/api/admin/overview");
        showApp();
        $("admin-email").textContent = data.email || user.email || "المشرف";
        $("admin-role").textContent = roleLabel(data.role);
        await loadOverview();
        activateView("overview");
      } catch (error) {
        if (error.status === 401 || error.status === 403) {
          await signOut(auth);
          showLoginScreen(error.message);
        } else {
          showLoginScreen(error.message);
        }
      }
    });
  } catch (error) {
    $("config-warning-text").textContent = error.message;
    $("config-warning").hidden = false;
  }
}

bootstrap();
