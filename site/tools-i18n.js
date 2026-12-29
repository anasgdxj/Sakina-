(() => {
  "use strict";

  const locales = window.SakinaToolLocales || {};
  const fallbackLanguage = "en";
  const root = document.documentElement;
  const page = document.body?.dataset.toolsPage || root.dataset.toolsPage || "";
  const pageMetaKeys = {
    directory: ["directoryTitle", "directoryDescription"],
    prayer: ["prayerTitle", "prayerDescription"],
    qibla: ["qiblaTitle", "qiblaDescription"],
    tasbih: ["tasbihTitle", "tasbihDescription"]
  };

  const readPath = (object, path) => path.split(".").reduce((value, part) => value?.[part], object);
  const currentLanguage = () => {
    const preferred = window.SakinaI18n?.getLang?.() || root.lang || fallbackLanguage;
    return Object.prototype.hasOwnProperty.call(locales, preferred) ? preferred : fallbackLanguage;
  };

  const translate = (key, fallback = "") => {
    const language = currentLanguage();
    const value = readPath(locales[language], key) ?? readPath(locales[fallbackLanguage], key);
    return typeof value === "string" && value.length ? value : fallback;
  };

  const applyText = (language) => {
    const locale = locales[language] || locales[fallbackLanguage];
    if (!locale) return;

    root.lang = language;
    root.dir = locale.dir;
    root.dataset.lang = language;

    document.querySelectorAll("[data-tool-i18n]").forEach((element) => {
      const key = element.getAttribute("data-tool-i18n");
      const value = readPath(locale, key);
      if (typeof value === "string") element.textContent = value;
    });

    document.querySelectorAll("[data-tool-i18n-attr]").forEach((element) => {
      const spec = element.getAttribute("data-tool-i18n-attr") || "";
      spec.split(";").forEach((pair) => {
        const separator = pair.indexOf(":");
        if (separator < 1) return;
        const attribute = pair.slice(0, separator).trim();
        const key = pair.slice(separator + 1).trim();
        const value = readPath(locale, key);
        if (typeof value === "string") element.setAttribute(attribute, value);
      });
    });

    document.querySelectorAll("[data-tool-language]").forEach((selector) => {
      selector.value = language;
      selector.setAttribute("aria-label", locale.common.languageLabel);
      selector.querySelectorAll("option[data-language-option]").forEach((option) => {
        option.textContent = locale.meta.languages.find((item) => item.code === option.value)?.name || option.value;
      });
    });

    const dhikr = document.querySelector("#dhikr");
    if (dhikr && Array.isArray(locale.tasbih.dhikr)) {
      const selectedIndex = Math.max(0, dhikr.selectedIndex);
      dhikr.replaceChildren(...locale.tasbih.dhikr.map((label, index) => {
        const option = document.createElement("option");
        option.value = String(index);
        option.textContent = label;
        return option;
      }));
      dhikr.selectedIndex = Math.min(selectedIndex, locale.tasbih.dhikr.length - 1);
    }

    const metaKeys = pageMetaKeys[page];
    if (metaKeys) {
      const [titleKey, descriptionKey] = metaKeys;
      const title = locale.meta[titleKey];
      const description = locale.meta[descriptionKey];
      if (title) document.title = title;
      const setContent = (selector, value) => {
        const element = document.head.querySelector(selector);
        if (element && value) element.setAttribute("content", value);
      };
      setContent('meta[name="description"]', description);
      setContent('meta[property="og:title"]', title);
      setContent('meta[property="og:description"]', description);
      setContent('meta[name="twitter:title"]', title);
      setContent('meta[name="twitter:description"]', description);
      setContent('meta[property="og:locale"]', window.SakinaI18n?.getMeta?.(language)?.ogLocale || language);
      const canonical = document.head.querySelector('link[rel="canonical"]');
      if (canonical) setContent('meta[property="og:url"]', canonical.href);
      const structuredData = document.head.querySelector('script[type="application/ld+json"]');
      if (structuredData?.textContent) {
        try {
          const json = JSON.parse(structuredData.textContent);
          json.inLanguage = language;
          json.name = title || json.name;
          json.description = description || json.description;
          structuredData.textContent = JSON.stringify(json);
        } catch (_) {}
      }
    }
  };

  const languageSelector = document.querySelector("[data-tool-language]");
  if (languageSelector) {
    languageSelector.addEventListener("change", () => {
      const nextLanguage = languageSelector.value;
      if (window.SakinaI18n?.setLanguage) {
        window.SakinaI18n.setLanguage(nextLanguage, { persist: true, updateUrl: true });
      } else {
        const locale = locales[nextLanguage];
        if (locale) {
          root.lang = nextLanguage;
          root.dir = locale.dir;
          try { localStorage.setItem("sakina-site-lang", nextLanguage); } catch (_) {}
          const url = new URL(window.location.href);
          url.searchParams.set("lang", nextLanguage);
          window.history.replaceState(window.history.state, "", url.pathname + url.search + url.hash);
          applyText(nextLanguage);
        }
      }
    });
  }

  window.SakinaToolsI18n = {
    t: translate,
    getLanguage: currentLanguage,
    applyLanguage: applyText
  };

  window.addEventListener("sakina:langchange", (event) => {
    const language = event.detail?.lang || currentLanguage();
    applyText(Object.prototype.hasOwnProperty.call(locales, language) ? language : fallbackLanguage);
  });

  applyText(currentLanguage());
})();