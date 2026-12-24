const GOOGLE_SECURE_TOKEN_JWKS =
  "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";

let cachedJwks = null;
let jwksExpiresAt = 0;

const json = (data, status = 200, headers = {}) =>
  new Response(JSON.stringify(data), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      "x-content-type-options": "nosniff",
      "referrer-policy": "no-referrer",
      ...headers,
    },
  });

function allowedOrigins(env) {
  return String(env.SAKINA_ALLOWED_ORIGINS || "https://sakina-site-36x.pages.dev")
    .split(",")
    .map((value) => value.trim())
    .filter(Boolean);
}

function corsHeaders(request, env) {
  const requestOrigin = request.headers.get("Origin");
  if (!requestOrigin) return {};
  const ownOrigin = new URL(request.url).origin;
  if (requestOrigin !== ownOrigin && !allowedOrigins(env).includes(requestOrigin)) return {};
  return {
    "access-control-allow-origin": requestOrigin,
    "access-control-allow-methods": "GET, POST, PATCH, OPTIONS",
    "access-control-allow-headers": "Authorization, Content-Type, Accept",
    "access-control-max-age": "600",
    "vary": "Origin",
  };
}

function isOriginAllowed(request, env) {
  const origin = request.headers.get("Origin");
  if (!origin) return true;
  return origin === new URL(request.url).origin || allowedOrigins(env).includes(origin);
}

function decodeBase64Url(value) {
  const normalized = value.replace(/-/g, "+").replace(/_/g, "/");
  const padded = normalized.padEnd(Math.ceil(normalized.length / 4) * 4, "=");
  const binary = atob(padded);
  return Uint8Array.from(binary, (character) => character.charCodeAt(0));
}

function decodeJsonPart(value) {
  const bytes = decodeBase64Url(value);
  return JSON.parse(new TextDecoder().decode(bytes));
}

async function getJwks() {
  if (cachedJwks && Date.now() < jwksExpiresAt) return cachedJwks;
  const response = await fetch(GOOGLE_SECURE_TOKEN_JWKS, {
    headers: { Accept: "application/json" },
  });
  if (!response.ok) throw new Error("Firebase signing keys are unavailable.");
  const payload = await response.json();
  if (!Array.isArray(payload.keys)) throw new Error("Firebase signing keys are invalid.");
  const maxAge = Number((response.headers.get("cache-control") || "").match(/max-age=(\d+)/)?.[1] || 300);
  cachedJwks = payload.keys;
  jwksExpiresAt = Date.now() + Math.max(60, Math.min(maxAge, 3600)) * 1000;
  return cachedJwks;
}

async function verifyFirebaseIdToken(token, projectId) {
  const parts = token.split(".");
  if (parts.length !== 3 || token.length > 12000) {
    throw new Response("جلسة Google غير صالحة.", { status: 401 });
  }

  let header;
  let claims;
  try {
    header = decodeJsonPart(parts[0]);
    claims = decodeJsonPart(parts[1]);
  } catch {
    throw new Response("تعذر قراءة رمز المصادقة.", { status: 401 });
  }

  if (header.alg !== "RS256" || typeof header.kid !== "string") {
    throw new Response("خوارزمية رمز المصادقة غير مدعومة.", { status: 401 });
  }

  const keys = await getJwks();
  const jwk = keys.find((candidate) => candidate.kid === header.kid);
  if (!jwk) throw new Response("مفتاح توقيع الجلسة غير معروف.", { status: 401 });

  const publicKey = await crypto.subtle.importKey(
    "jwk",
    jwk,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"],
  );
  const signedContent = new TextEncoder().encode(parts[0] + "." + parts[1]);
  const signature = decodeBase64Url(parts[2]);
  const validSignature = await crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5",
    publicKey,
    signature,
    signedContent,
  );
  if (!validSignature) throw new Response("توقيع جلسة Google غير صالح.", { status: 401 });

  const now = Math.floor(Date.now() / 1000);
  const expectedIssuer = "https://securetoken.google.com/" + projectId;
  if (
    claims.iss !== expectedIssuer ||
    claims.aud !== projectId ||
    typeof claims.sub !== "string" ||
    claims.sub.length < 1 ||
    claims.sub.length > 128 ||
    Number(claims.exp) <= now ||
    Number(claims.iat) > now + 60 ||
    Number(claims.auth_time) > now + 60
  ) {
    throw new Response("جلسة المستخدم لا تخص مشروع سكينة المعتمد أو انتهت صلاحيتها.", { status: 401 });
  }

  if (
    claims.email_verified !== true ||
    typeof claims.email !== "string" ||
    claims.firebase?.sign_in_provider !== "google.com"
  ) {
    throw new Response("يجب تسجيل الدخول بحساب Google موثّق.", { status: 403 });
  }

  return claims;
}

function bearerToken(request) {
  const header = request.headers.get("Authorization") || "";
  if (!header.startsWith("Bearer ")) return "";
  const token = header.slice(7).trim();
  return token.length <= 12000 ? token : "";
}

async function requireAdmin(request, env) {
  const projectId = String(env.SAKINA_FIREBASE_PROJECT_ID || "").trim();
  if (!projectId) {
    throw new Response("إعداد Firebase Project ID غير مكتمل. تم إيقاف لوحة الإدارة للحماية.", { status: 503 });
  }

  const token = bearerToken(request);
  if (!token) throw new Response("سجّل الدخول باستخدام Google للمتابعة.", { status: 401 });

  const claims = await verifyFirebaseIdToken(token, projectId);
  let roleRow = await env.DB.prepare(
    "SELECT role FROM sakina_admin_roles WHERE uid = ? LIMIT 1",
  ).bind(claims.sub).first();

  const ownerEmail = String(env.SAKINA_OWNER_EMAIL || "").trim().toLowerCase();
  if (!roleRow && ownerEmail && claims.email.toLowerCase() === ownerEmail) {
    await env.DB.prepare(
      "INSERT OR IGNORE INTO sakina_admin_roles (uid, role, created_at, created_by) VALUES (?, 'owner', ?, 'verified-owner-email-bootstrap')",
    ).bind(claims.sub, new Date().toISOString()).run();
    roleRow = await env.DB.prepare(
      "SELECT role FROM sakina_admin_roles WHERE uid = ? LIMIT 1",
    ).bind(claims.sub).first();
  }

  if (!roleRow) throw new Response("هذا الحساب غير مخوّل للوصول إلى لوحة إدارة سكينة.", { status: 403 });
  return { claims, role: String(roleRow.role || "viewer") };
}

function requireWriteRole(auth) {
  if (!["owner", "admin", "support"].includes(auth.role)) {
    throw new Response("صلاحية القراءة فقط. لا يمكنك تعديل هذه البيانات.", { status: 403 });
  }
}

async function readCount(db, sql) {
  const result = await db.prepare(sql).first();
  return Number(result?.count || 0);
}

async function writeAudit(env, auth, action, targetType, targetId, reason = null) {
  await env.DB.prepare(
    "INSERT INTO sakina_admin_audit_log (id, actor_uid, action, target_type, target_id, reason, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)",
  ).bind(
    crypto.randomUUID(),
    auth.claims.sub,
    action,
    targetType,
    targetId || null,
    reason,
    new Date().toISOString(),
  ).run();
}

async function consumePublicRateLimit(request, env, scope, limit, windowMs) {
  const ip = request.headers.get("CF-Connecting-IP");
  const salt = String(env.SAKINA_RATE_LIMIT_SALT || "");
  if (!ip || salt.length < 24) {
    throw new Response("خدمة الإرسال غير مهيأة للحماية بعد.", { status: 503 });
  }

  const input = new TextEncoder().encode(salt + ":" + ip);
  const digest = await crypto.subtle.digest("SHA-256", input);
  const keyHash = Array.from(new Uint8Array(digest))
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
  const windowStartMs = Math.floor(Date.now() / windowMs) * windowMs;
  const windowStart = new Date(windowStartMs).toISOString();
  const expiresAt = new Date(windowStartMs + windowMs * 2).toISOString();

  const result = await env.DB.prepare(
    "INSERT INTO sakina_rate_limits (scope, key_hash, window_start, request_count, expires_at) VALUES (?, ?, ?, 1, ?) ON CONFLICT(scope, key_hash, window_start) DO UPDATE SET request_count = request_count + 1 RETURNING request_count",
  ).bind(scope, keyHash, windowStart, expiresAt).first();

  if (Number(result?.request_count || 0) > limit) {
    throw new Response("تجاوزت عدد المحاولات المسموح. حاول لاحقاً.", {
      status: 429,
      headers: { "retry-after": String(Math.ceil(windowMs / 1000)) },
    });
  }

  return keyHash;
}

async function parsePublicJson(request, maxBytes = 12000) {
  const contentLength = Number(request.headers.get("Content-Length") || 0);
  if (contentLength > maxBytes) throw new Response("حجم الطلب أكبر من المسموح.", { status: 413 });
  const raw = await request.text();
  if (new TextEncoder().encode(raw).byteLength > maxBytes) {
    throw new Response("حجم الطلب أكبر من المسموح.", { status: 413 });
  }
  try {
    const value = JSON.parse(raw);
    if (!value || typeof value !== "object" || Array.isArray(value)) {
      throw new Error("invalid_json_object");
    }
    return value;
  } catch {
    throw new Response("بيانات الطلب غير صالحة.", { status: 400 });
  }
}

async function handlePublicApi(request, env, url, headers) {
  if (url.pathname === "/api/reviews" && request.method === "GET") {
    const result = await env.DB.prepare(
      "SELECT id, display_name, rating, comment, created_at FROM sakina_site_reviews WHERE status = 'approved' ORDER BY created_at DESC LIMIT 50",
    ).all();
    return json({ reviews: result.results || [] }, 200, headers);
  }

  if (url.pathname === "/api/site-stats" && request.method === "GET") {
    const [reviews, contactHealth] = await Promise.all([
      env.DB.prepare(
        "SELECT COUNT(*) AS count, COALESCE(ROUND(AVG(rating), 1), 0) AS average FROM sakina_site_reviews WHERE status = 'approved'",
      ).first(),
      env.DB.prepare("SELECT 1 AS ok").first(),
    ]);
    return json({
      reviews: {
        approved: Number(reviews?.count || 0),
        average: Number(reviews?.average || 0),
      },
      platform: contactHealth?.ok === 1 ? "connected" : "degraded",
    }, 200, headers);
  }

  if (url.pathname === "/api/reviews" && request.method === "POST") {
    await consumePublicRateLimit(request, env, "review", 3, 24 * 60 * 60 * 1000);
    const body = await parsePublicJson(request, 3000);
    const displayName = String(body.displayName || body.name || "").trim();
    const comment = String(body.comment || "").trim();
    const rating = Number(body.rating);

    if (displayName.length < 2 || displayName.length > 60) {
      return json({ error: "الاسم يجب أن يكون بين حرفين و60 حرفاً." }, 400, headers);
    }
    if (!Number.isInteger(rating) || rating < 1 || rating > 5) {
      return json({ error: "اختر تقييماً من نجمة إلى خمس نجوم." }, 400, headers);
    }
    if (comment.length < 12 || comment.length > 400) {
      return json({ error: "نص التقييم يجب أن يكون بين 12 و400 حرف." }, 400, headers);
    }

    const id = crypto.randomUUID();
    await env.DB.prepare(
      "INSERT INTO sakina_site_reviews (id, display_name, rating, comment, status, created_at) VALUES (?, ?, ?, ?, 'pending', ?)",
    ).bind(id, displayName, rating, comment, new Date().toISOString()).run();

    return json({ ok: true, status: "pending", message: "تم استلام تقييمك، وسيظهر بعد المراجعة." }, 201, headers);
  }

  if (url.pathname === "/api/contact" && request.method === "POST") {
    const ipDigest = await consumePublicRateLimit(request, env, "contact", 3, 60 * 60 * 1000);
    const body = await parsePublicJson(request, 6000);
    const name = String(body.name || "").trim();
    const email = String(body.email || "").trim().toLowerCase();
    const subject = String(body.subject || "").trim();
    const message = String(body.message || "").trim();

    if (name.length < 2 || name.length > 80) return json({ error: "الاسم غير صالح." }, 400, headers);
    if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return json({ error: "البريد الإلكتروني غير صالح." }, 400, headers);
    }
    if (subject.length < 3 || subject.length > 120) return json({ error: "عنوان الرسالة غير صالح." }, 400, headers);
    if (message.length < 10 || message.length > 5000) return json({ error: "نص الرسالة غير صالح." }, 400, headers);

    await env.DB.prepare(
      "INSERT INTO contact_messages (id, name, email, subject, message, created_at, status, ip_digest) VALUES (?, ?, ?, ?, ?, ?, 'NEW', ?)",
    ).bind(
      crypto.randomUUID(), name, email, subject, message, new Date().toISOString(), ipDigest,
    ).run();

    return json({ ok: true, message: "تم استلام رسالتك بنجاح." }, 201, headers);
  }

  return null;
}

async function handleAdminApi(request, env, url, headers) {
  if (request.method === "OPTIONS") {
    if (!isOriginAllowed(request, env)) return json({ error: "Origin not allowed." }, 403);
    return new Response(null, { status: 204, headers });
  }

  if (url.pathname === "/api/health" && request.method === "GET") {
    await env.DB.prepare("SELECT 1 AS ok").first();
    return json({
      ok: true,
      service: "Sakina Platform API",
      database: "connected",
      firebaseConfigured: Boolean(env.SAKINA_FIREBASE_PROJECT_ID),
      publishingEnabled: env.PUBLISHING_ENABLED === "true",
    }, 200, headers);
  }

  if (url.pathname === "/api/config" && request.method === "GET") {
    const config = {
      apiKey: String(env.SAKINA_FIREBASE_API_KEY || ""),
      authDomain: String(env.SAKINA_FIREBASE_AUTH_DOMAIN || ""),
      projectId: String(env.SAKINA_FIREBASE_PROJECT_ID || ""),
      appId: String(env.SAKINA_FIREBASE_APP_ID || ""),
    };
    const configured = Object.values(config).every(Boolean);
    return json({
      configured,
      config: configured ? config : null,
      message: configured
        ? null
        : "لم تُربط هوية الموقع بمشروع Firebase نفسه الذي يستخدمه تطبيق سكينة بعد.",
    }, 200, headers);
  }

  if (!url.pathname.startsWith("/api/admin/")) {
    return json({ error: "المسار غير موجود." }, 404, headers);
  }

  const auth = await requireAdmin(request, env);
  const { pathname } = url;

  if (pathname === "/api/admin/overview" && request.method === "GET") {
    const [
      legacyUsers,
      legacyMemberships,
      legacyPayments,
      legacyReviews,
      content,
      pausedPosts,
      sentHistory,
      pendingReviews,
      pendingContacts,
    ] = await Promise.all([
      readCount(env.DB, "SELECT COUNT(*) AS count FROM legacy_noor_app_users"),
      readCount(env.DB, "SELECT COUNT(*) AS count FROM legacy_noor_memberships"),
      readCount(env.DB, "SELECT COUNT(*) AS count FROM legacy_noor_payment_transactions"),
      readCount(env.DB, "SELECT COUNT(*) AS count FROM legacy_noor_site_reviews"),
      readCount(env.DB, "SELECT COUNT(*) AS count FROM publisher_content_library"),
      readCount(env.DB, "SELECT COUNT(*) AS count FROM publisher_queue WHERE status = 'paused_draft'"),
      readCount(env.DB, "SELECT COUNT(*) AS count FROM publisher_delivery_log"),
      readCount(env.DB, "SELECT COUNT(*) AS count FROM sakina_site_reviews WHERE status = 'pending'"),
      readCount(env.DB, "SELECT COUNT(*) AS count FROM contact_messages WHERE status = 'NEW'"),
    ]);
    return json({
      role: auth.role,
      email: auth.claims.email,
      counts: {
        legacyUsers,
        legacyMemberships,
        legacyPayments,
        legacyReviews,
        content,
        pausedPosts,
        sentHistory,
        pendingReviews,
        pendingContacts,
      },
      publishingEnabled: env.PUBLISHING_ENABLED === "true",
      serverTime: new Date().toISOString(),
    }, 200, headers);
  }

  if (pathname === "/api/admin/migration" && request.method === "GET") {
    const [imports, metrics] = await Promise.all([
      env.DB.prepare(
        "SELECT id, source_system, source_database, imported_at, record_count, notes FROM migration_imports ORDER BY imported_at DESC",
      ).all(),
      env.DB.prepare(
        "SELECT metric, value FROM legacy_noor_site_metrics ORDER BY metric",
      ).all(),
    ]);
    return json({
      imports: imports.results || [],
      archivedMetrics: metrics.results || [],
    }, 200, headers);
  }

  if (pathname === "/api/admin/reviews" && request.method === "GET") {
    const status = url.searchParams.get("status") || "pending";
    if (!["pending", "approved", "rejected", "all"].includes(status)) {
      return json({ error: "مرشح المراجعات غير صالح." }, 400, headers);
    }
    const result = status === "all"
      ? await env.DB.prepare(
          "SELECT id, display_name, rating, comment, status, created_at, moderated_at FROM sakina_site_reviews ORDER BY created_at DESC LIMIT 100",
        ).all()
      : await env.DB.prepare(
          "SELECT id, display_name, rating, comment, status, created_at, moderated_at FROM sakina_site_reviews WHERE status = ? ORDER BY created_at DESC LIMIT 100",
        ).bind(status).all();
    return json({ reviews: result.results || [] }, 200, headers);
  }

  const reviewMatch = pathname.match(/^\/api\/admin\/reviews\/([^/]+)$/);
  if (reviewMatch && request.method === "PATCH") {
    requireWriteRole(auth);
    const id = decodeURIComponent(reviewMatch[1]);
    if (id.length > 128) return json({ error: "معرّف المراجعة غير صالح." }, 400, headers);
    const body = await request.json().catch(() => null);
    const status = body?.status;
    if (!["approved", "rejected"].includes(status)) {
      return json({ error: "اختر اعتماد المراجعة أو رفضها." }, 400, headers);
    }
    const now = new Date().toISOString();
    const update = await env.DB.prepare(
      "UPDATE sakina_site_reviews SET status = ?, moderated_at = ?, moderated_by = ? WHERE id = ?",
    ).bind(status, now, auth.claims.sub, id).run();
    if (!Number(update.meta?.changes || 0)) return json({ error: "المراجعة غير موجودة." }, 404, headers);
    await writeAudit(env, auth, "review_" + status, "review", id);
    return json({ ok: true, status }, 200, headers);
  }

  if (pathname === "/api/admin/publisher/content" && request.method === "GET") {
    const result = await env.DB.prepare(
      "SELECT id, slot, title, body, source_label, source_url, enabled, legacy_enabled, times_used, last_used, source_system FROM publisher_content_library ORDER BY slot, title LIMIT 200",
    ).all();
    return json({ content: result.results || [] }, 200, headers);
  }

  const contentMatch = pathname.match(/^\/api\/admin\/publisher\/content\/([^/]+)$/);
  if (contentMatch && request.method === "PATCH") {
    requireWriteRole(auth);
    const id = decodeURIComponent(contentMatch[1]);
    if (id.length > 128) return json({ error: "معرّف المحتوى غير صالح." }, 400, headers);
    const body = await request.json().catch(() => null);
    const title = String(body?.title || "").trim();
    const text = String(body?.body || "").trim();
    const sourceUrl = String(body?.sourceUrl || "").trim();
    if (!title || title.length > 180 || !text || text.length > 5000) {
      return json({ error: "العنوان والنص مطلوبان وبحدود الطول المسموح." }, 400, headers);
    }
    if (sourceUrl && (!/^https:\/\//i.test(sourceUrl) || sourceUrl.length > 1500)) {
      return json({ error: "رابط المصدر يجب أن يكون HTTPS." }, 400, headers);
    }
    const update = await env.DB.prepare(
      "UPDATE publisher_content_library SET title = ?, body = ?, source_url = ?, enabled = 0 WHERE id = ?",
    ).bind(title, text, sourceUrl || null, id).run();
    if (!Number(update.meta?.changes || 0)) return json({ error: "المحتوى غير موجود." }, 404, headers);
    await writeAudit(env, auth, "publisher_content_updated", "publisher_content", id);
    return json({ ok: true, enabled: false }, 200, headers);
  }

  if (pathname === "/api/admin/publisher/queue" && request.method === "GET") {
    const [queue, manual] = await Promise.all([
      env.DB.prepare(
        "SELECT id, local_date, slot, title, body, source_label, status, legacy_status, telegram_status, created_at, published_at, source_system FROM publisher_queue ORDER BY local_date DESC LIMIT 100",
      ).all(),
      env.DB.prepare(
        "SELECT id, title, body, publish_at, repeat_rule, status, created_at, sent_at, last_error FROM publisher_manual_posts ORDER BY publish_at DESC LIMIT 100",
      ).all(),
    ]);
    return json({ queue: queue.results || [], manual: manual.results || [] }, 200, headers);
  }

  const queueMatch = pathname.match(/^\/api\/admin\/publisher\/queue\/([^/]+)$/);
  if (queueMatch && request.method === "PATCH") {
    requireWriteRole(auth);
    const id = decodeURIComponent(queueMatch[1]);
    const body = await request.json().catch(() => null);
    const status = body?.status;
    if (!["paused_draft", "skipped"].includes(status)) {
      return json({
        error: "يسمح حالياً بإبقاء المنشور مسودة متوقفة أو تخطيه فقط. لم يتم تفعيل النشر في سكينة.",
      }, 409, headers);
    }
    const update = await env.DB.prepare(
      "UPDATE publisher_queue SET status = ? WHERE id = ?",
    ).bind(status, id).run();
    if (!Number(update.meta?.changes || 0)) return json({ error: "المنشور غير موجود." }, 404, headers);
    await writeAudit(env, auth, "publisher_queue_" + status, "publisher_post", id);
    return json({ ok: true, status }, 200, headers);
  }

  if (pathname === "/api/admin/contacts" && request.method === "GET") {
    const status = url.searchParams.get("status") || "NEW";
    const allowed = ["NEW", "READ", "RESOLVED", "SPAM", "all"];
    if (!allowed.includes(status)) return json({ error: "مرشح الرسائل غير صالح." }, 400, headers);
    const result = status === "all"
      ? await env.DB.prepare(
          "SELECT id, name, email, subject, message, created_at, status FROM contact_messages ORDER BY created_at DESC LIMIT 100",
        ).all()
      : await env.DB.prepare(
          "SELECT id, name, email, subject, message, created_at, status FROM contact_messages WHERE status = ? ORDER BY created_at DESC LIMIT 100",
        ).bind(status).all();
    return json({ contacts: result.results || [] }, 200, headers);
  }

  const contactMatch = pathname.match(/^\/api\/admin\/contacts\/([^/]+)$/);
  if (contactMatch && request.method === "PATCH") {
    requireWriteRole(auth);
    const id = decodeURIComponent(contactMatch[1]);
    if (id.length > 128) return json({ error: "معرّف الرسالة غير صالح." }, 400, headers);
    const body = await request.json().catch(() => null);
    const status = body?.status;
    if (!["READ", "RESOLVED", "SPAM"].includes(status)) {
      return json({ error: "حالة الرسالة غير صالحة." }, 400, headers);
    }
    const update = await env.DB.prepare(
      "UPDATE contact_messages SET status = ? WHERE id = ?",
    ).bind(status, id).run();
    if (!Number(update.meta?.changes || 0)) return json({ error: "الرسالة غير موجودة." }, 404, headers);
    await writeAudit(env, auth, "contact_" + status.toLowerCase(), "contact_message", id);
    return json({ ok: true, status }, 200, headers);
  }

  if (pathname === "/api/admin/audit" && request.method === "GET") {
    const result = await env.DB.prepare(
      "SELECT id, actor_uid, action, target_type, target_id, reason, created_at FROM sakina_admin_audit_log ORDER BY created_at DESC LIMIT 100",
    ).all();
    return json({ audit: result.results || [] }, 200, headers);
  }

  return json({ error: "المسار غير موجود." }, 404, headers);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const headers = corsHeaders(request, env);

    if (url.pathname.startsWith("/api/")) {
      if (!isOriginAllowed(request, env)) return json({ error: "Origin not allowed." }, 403);
      try {
        const publicResponse = await handlePublicApi(request, env, url, headers);
        if (publicResponse) return publicResponse;
        return await handleAdminApi(request, env, url, headers);
      } catch (error) {
        if (error instanceof Response) return json({ error: await error.text() }, error.status, headers);
        console.error("Sakina Platform API failure:", error);
        return json({ error: "تعذر تنفيذ الطلب حالياً." }, 503, headers);
      }
    }

    if (env.ASSETS) return env.ASSETS.fetch(request);
    return json({ error: "Sakina admin assets are not configured." }, 404, headers);
  },
};
