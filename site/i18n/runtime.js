(() => {
  "use strict";

  const STORAGE_KEY = "sakina-site-lang";
  const DEFAULT_LANG = "ar";
  const BASE_ORIGIN = "https://sakina-site-36x.pages.dev";

  const LANGUAGES = {
    ar: { code: "ar", name: "العربية", flag: "🇸🇦", dir: "rtl", ogLocale: "ar_AR", intl: "ar" },
    en: { code: "en", name: "English", flag: "🇬🇧", dir: "ltr", ogLocale: "en_US", intl: "en" }
  };

  const LANG_ORDER = ["ar", "en"];
  const locales = Object.create(null);

  let activeLang = "ar";
  let bootComplete = false;
  const switcherCleanups = [];

  function normalizeLangTag(tag) {
    if (!tag || typeof tag !== "string") return "";
    const base = tag.trim().toLowerCase().split(/[-_]/)[0];
    if (base === "in") return "id";
    return Object.prototype.hasOwnProperty.call(LANGUAGES, base) ? base : "";
  }

  function readUrlLang() {
    try {
      const params = new URLSearchParams(window.location.search || "");
      return normalizeLangTag(params.get("lang") || "");
    } catch (_) {
      return "";
    }
  }

  function readStoredLang() {
    try {
      return normalizeLangTag(window.localStorage.getItem(STORAGE_KEY) || "");
    } catch (_) {
      return "";
    }
  }

  function saveStoredLang(code) {
    try {
      window.localStorage.setItem(STORAGE_KEY, code);
    } catch (_) {}
  }

  function detectBrowserLang() {
    const candidates = [];
    if (typeof navigator !== "undefined") {
      if (Array.isArray(navigator.languages)) {
        for (let i = 0; i < navigator.languages.length; i += 1) {
          candidates.push(navigator.languages[i]);
        }
      }
      if (navigator.language) {
        candidates.push(navigator.language);
      }
    }
    for (let i = 0; i < candidates.length; i += 1) {
      const normalized = normalizeLangTag(candidates[i]);
      if (normalized) return normalized;
    }
    return DEFAULT_LANG;
  }

  function detectInitialLang() {
    return readUrlLang() || readStoredLang() || DEFAULT_LANG;
  }

  function register(code, dictionary) {
    const normalized = normalizeLangTag(code);
    if (!normalized || !dictionary || typeof dictionary !== "object") return;
    locales[normalized] = dictionary;
  }

  function getValue(obj, path) {
    if (!obj || !path) return undefined;
    const parts = path.split(".");
    let cur = obj;
    for (let i = 0; i < parts.length; i += 1) {
      if (cur == null || typeof cur !== "object") return undefined;
      cur = cur[parts[i]];
    }
    return cur;
  }

  function formatParams(str, params) {
    if (!params || typeof str !== "string") return str;
    return str.replace(/\{([a-zA-Z0-9_]+)\}/g, (match, key) => (
      Object.prototype.hasOwnProperty.call(params, key) ? String(params[key]) : match
    ));
  }

  function t(key, params, langOverride) {
    const code = normalizeLangTag(langOverride) || activeLang;
    let val = getValue(locales[code], key);
    if (val === undefined) val = getValue(locales.en, key);
    if (val === undefined) val = getValue(locales.ar, key);
    if (typeof val === "string") return formatParams(val, params);
    return val;
  }

  function getMeta(code) {
    return LANGUAGES[normalizeLangTag(code) || activeLang] || LANGUAGES[DEFAULT_LANG];
  }

  function getLang() {
    return activeLang;
  }

  function getSupportedLanguages() {
    return LANG_ORDER.map(code => LANGUAGES[code]);
  }

  function formatNumber(value) {
    const meta = getMeta(activeLang);
    try {
      return new Intl.NumberFormat(meta.intl).format(Number(value) || 0);
    } catch (_) {
      return String(Number(value) || 0);
    }
  }

  function formatDate(value) {
    if (!value) return "";
    const parsed = new Date(value);
    if (Number.isNaN(parsed.getTime())) return "";
    const meta = getMeta(activeLang);
    try {
      return new Intl.DateTimeFormat(meta.intl, { dateStyle: "medium" }).format(parsed);
    } catch (_) {
      return parsed.toISOString().slice(0, 10);
    }
  }

  function getPageKey() {
    const attr = document.documentElement.dataset.i18nPage;
    if (attr) return attr;
    const p = (window.location && window.location.pathname) || "/";
    if (p.indexOf("/privacy") === 0) return "privacy";
    if (p.indexOf("/tv") === 0) return "tv";
    if (p.indexOf("/sitemap") === 0) return "sitemap";
    if (p.indexOf("/404") === 0) return "notFound";
    return "home";
  }

  function getCanonicalBase(pageKey) {
    if (pageKey === "privacy") return BASE_ORIGIN + "/privacy/";
    if (pageKey === "tv") return BASE_ORIGIN + "/tv/";
    if (pageKey === "sitemap") return BASE_ORIGIN + "/sitemap.html";
    return BASE_ORIGIN + "/";
  }

  function updateSeoHead(langCode) {
    const pageKey = getPageKey();
    const meta = getMeta(langCode);
    const titleText = t("meta." + pageKey + ".title", null, langCode);
    const descText = t("meta." + pageKey + ".description", null, langCode);
    const keywordsText = t("meta." + pageKey + ".keywords", null, langCode);
    const ogTitleText = t("meta." + pageKey + ".ogTitle", null, langCode) || titleText;
    const ogDescText = t("meta." + pageKey + ".ogDescription", null, langCode) || descText;
    const ogImageAlt = t("meta." + pageKey + ".ogImageAlt", null, langCode);
    const twTitleText = t("meta." + pageKey + ".twitterTitle", null, langCode) || ogTitleText;
    const twDescText = t("meta." + pageKey + ".twitterDescription", null, langCode) || ogDescText;

    if (typeof titleText === "string" && titleText) document.title = titleText;

    const setMeta = (selector, value) => {
      if (typeof value !== "string" || !value) return;
      const el = document.head.querySelector(selector);
      if (el) el.setAttribute("content", value);
    };

    setMeta('meta[name="description"]', descText);
    setMeta('meta[name="keywords"]', keywordsText);
    setMeta('meta[property="og:title"]', ogTitleText);
    setMeta('meta[property="og:description"]', ogDescText);
    setMeta('meta[property="og:image:alt"]', ogImageAlt);
    setMeta('meta[property="og:locale"]', meta.ogLocale);
    setMeta('meta[name="twitter:title"]', twTitleText);
    setMeta('meta[name="twitter:description"]', twDescText);

    const baseCanonical = getCanonicalBase(pageKey);
    const currentUrl = langCode === "ar" && !readUrlLang()
      ? baseCanonical
      : baseCanonical + "?lang=" + langCode;

    const canonical = document.head.querySelector('link[rel="canonical"]');
    if (canonical) canonical.setAttribute("href", currentUrl);
    setMeta('meta[property="og:url"]', currentUrl);

    const ldNode = document.head.querySelector('script[type="application/ld+json"]');
    if (ldNode && ldNode.textContent) {
      try {
        const jsonLd = JSON.parse(ldNode.textContent);
        const schemaDesc = t("meta." + pageKey + ".schemaDescription", null, langCode);
        jsonLd.inLanguage = langCode;
        if (typeof schemaDesc === "string" && schemaDesc) jsonLd.description = schemaDesc;
        ldNode.textContent = JSON.stringify(jsonLd);
      } catch (_) {}
    }
  }

  function updateInternalNavigationLinks(langCode) {
    const explicitOrStored = readUrlLang() || readStoredLang();
    document.querySelectorAll("a[data-i18n-keep-lang]").forEach(anchor => {
      const rawHref = anchor.getAttribute("data-base-href") || anchor.getAttribute("href");
      if (!rawHref || rawHref.startsWith("http") || rawHref.startsWith("#") || rawHref.startsWith("mailto:")) return;
      if (!anchor.hasAttribute("data-base-href")) {
        anchor.setAttribute("data-base-href", rawHref);
      }
      const hashIdx = rawHref.indexOf("#");
      const pathPart = hashIdx >= 0 ? rawHref.slice(0, hashIdx) : rawHref;
      const hashPart = hashIdx >= 0 ? rawHref.slice(hashIdx) : "";
      if (!explicitOrStored && langCode === "ar") {
        anchor.setAttribute("href", pathPart + hashPart);
        return;
      }
      const sep = pathPart.indexOf("?") >= 0 ? "&" : "?";
      anchor.setAttribute("href", pathPart + sep + "lang=" + encodeURIComponent(langCode) + hashPart);
    });
  }

  function applyDomTranslations(langCode) {
    document.querySelectorAll("[data-i18n]").forEach(el => {
      const key = el.getAttribute("data-i18n");
      const value = t(key, null, langCode);
      if (typeof value === "string") el.textContent = value;
    });

    document.querySelectorAll("[data-i18n-html]").forEach(el => {
      const key = el.getAttribute("data-i18n-html");
      const value = t(key, null, langCode);
      if (typeof value === "string") el.innerHTML = value;
    });

    document.querySelectorAll("[data-i18n-attr]").forEach(el => {
      const spec = el.getAttribute("data-i18n-attr");
      if (!spec) return;
      spec.split(";").forEach(pair => {
        const idx = pair.indexOf(":");
        if (idx <= 0) return;
        const attrName = pair.slice(0, idx).trim();
        const key = pair.slice(idx + 1).trim();
        const value = t(key, null, langCode);
        if (typeof value === "string") el.setAttribute(attrName, value);
      });
    });

    document.querySelectorAll("[data-i18n-topic]").forEach(el => {
      const key = el.getAttribute("data-i18n-topic");
      const value = t(key, null, langCode);
      if (typeof value === "string") el.setAttribute("data-topic-prompt", value);
    });
  }

  function renderSwitcherState(langCode) {
    const meta = getMeta(langCode);
    const selectLabel = t("common.languageSelectorLabel", null, langCode) || "Change language";
    const menuLabel = t("common.languageMenuLabel", null, langCode) || "Select language";

    document.querySelectorAll("[data-lang-switcher]").forEach(wrapper => {
      const toggle = wrapper.querySelector(".lang-toggle");
      const flagEl = wrapper.querySelector("[data-current-lang-flag]");
      const nameEl = wrapper.querySelector("[data-current-lang-name]");
      const menu = wrapper.querySelector(".lang-menu");

      if (flagEl) flagEl.textContent = meta.flag;
      if (nameEl) nameEl.textContent = meta.name;
      if (toggle) {
        toggle.setAttribute("aria-label", selectLabel + ": " + meta.name);
        toggle.setAttribute("title", selectLabel);
      }
      if (menu) {
        menu.setAttribute("aria-label", menuLabel);
        menu.querySelectorAll("[data-lang-option]").forEach(option => {
          const optCode = option.getAttribute("data-lang-option");
          const isCurrent = optCode === langCode;
          option.classList.toggle("is-active", isCurrent);
          option.setAttribute("aria-selected", String(isCurrent));
        });
      }
    });
  }

  function mountSwitchers() {
    while (switcherCleanups.length) {
      const fn = switcherCleanups.pop();
      try { fn(); } catch (_) {}
    }

    document.querySelectorAll("[data-lang-switcher]").forEach(wrapper => {
      const toggle = wrapper.querySelector(".lang-toggle");
      const menu = wrapper.querySelector(".lang-menu");
      if (!toggle || !menu) return;

      menu.replaceChildren();
      LANG_ORDER.forEach(code => {
        const info = LANGUAGES[code];
        const option = document.createElement("button");
        option.type = "button";
        option.className = "lang-option ui-motion-target";
        option.setAttribute("role", "option");
        option.setAttribute("data-lang-option", info.code);
        option.setAttribute("aria-selected", String(info.code === activeLang));

        const flag = document.createElement("span");
        flag.className = "lang-option-flag";
        flag.setAttribute("aria-hidden", "true");
        flag.textContent = info.flag;

        const label = document.createElement("span");
        label.className = "lang-option-name";
        label.textContent = info.name;

        const mark = document.createElement("span");
        mark.className = "lang-option-check";
        mark.setAttribute("aria-hidden", "true");
        mark.textContent = "✓";

        option.append(flag, label, mark);
        option.addEventListener("click", () => {
          setLanguage(info.code, { persist: true, updateUrl: true });
          closeMenu();
          toggle.focus();
        });
        menu.append(option);
      });

      const closeMenu = () => {
        menu.hidden = true;
        wrapper.classList.remove("is-open");
        toggle.setAttribute("aria-expanded", "false");
      };

      const openMenu = () => {
        menu.hidden = false;
        wrapper.classList.add("is-open");
        toggle.setAttribute("aria-expanded", "true");
        const activeOption = menu.querySelector('[data-lang-option="' + activeLang + '"]') || menu.querySelector("[data-lang-option]");
        if (activeOption) activeOption.focus();
      };

      const onToggleClick = event => {
        event.stopPropagation();
        if (menu.hidden) openMenu();
        else closeMenu();
      };

      const onKeyDown = event => {
        if (menu.hidden) return;
        const options = Array.from(menu.querySelectorAll("[data-lang-option]"));
        const idx = options.indexOf(document.activeElement);
        if (event.key === "Escape") {
          event.preventDefault();
          closeMenu();
          toggle.focus();
        } else if (event.key === "ArrowDown") {
          event.preventDefault();
          const next = options[(idx + 1) % options.length];
          if (next) next.focus();
        } else if (event.key === "ArrowUp") {
          event.preventDefault();
          const prev = options[(idx - 1 + options.length) % options.length];
          if (prev) prev.focus();
        }
      };

      const onDocPointerDown = event => {
        if (!menu.hidden && !wrapper.contains(event.target)) {
          closeMenu();
        }
      };

      toggle.addEventListener("click", onToggleClick);
      wrapper.addEventListener("keydown", onKeyDown);
      document.addEventListener("pointerdown", onDocPointerDown);

      switcherCleanups.push(() => {
        toggle.removeEventListener("click", onToggleClick);
        wrapper.removeEventListener("keydown", onKeyDown);
        document.removeEventListener("pointerdown", onDocPointerDown);
      });
    });
  }

  function updateBrowserUrl(langCode) {
    try {
      const url = new URL(window.location.href);
      url.searchParams.set("lang", langCode);
      window.history.replaceState(window.history.state, "", url.pathname + url.search + url.hash);
    } catch (_) {}
  }

  function applyLanguage(code) {
    const normalized = normalizeLangTag(code) || DEFAULT_LANG;
    const meta = getMeta(normalized);
    activeLang = normalized;

    const root = document.documentElement;
    root.lang = meta.code;
    root.dir = meta.dir;
    root.dataset.lang = meta.code;

    applyDomTranslations(meta.code);
    updateSeoHead(meta.code);
    updateInternalNavigationLinks(meta.code);
    renderSwitcherState(meta.code);
    root.removeAttribute("data-i18n-pending");

    window.dispatchEvent(new CustomEvent("sakina:langchange", {
      detail: { lang: meta.code, dir: meta.dir, intl: meta.intl }
    }));
  }

  function setLanguage(code, options) {
    const opts = options || {};
    const normalized = normalizeLangTag(code) || DEFAULT_LANG;
    if (opts.persist !== false) saveStoredLang(normalized);
    if (opts.updateUrl !== false) updateBrowserUrl(normalized);
    applyLanguage(normalized);
  }

  function boot() {
    if (bootComplete) {
      renderSwitcherState(activeLang);
      return;
    }
    bootComplete = true;
    const initial = detectInitialLang();
    mountSwitchers();
    applyLanguage(initial);
  }

  window.SakinaI18n = {
    LANGUAGES,
    LANG_ORDER,
    STORAGE_KEY,
    DEFAULT_LANG,
    normalizeLangTag,
    detectBrowserLang,
    detectInitialLang,
    register,
    t,
    getLang,
    getMeta,
    getSupportedLanguages,
    setLanguage,
    formatNumber,
    formatDate,
    boot
  };
})();
