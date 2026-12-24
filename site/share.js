(() => {
  "use strict";

  const panels = Array.from(document.querySelectorAll("[data-share-panel]"));
  if (!panels.length) return;

  const translate = (key, fallback) => {
    const toolValue = window.SakinaToolsI18n?.t(key, fallback);
    if (typeof toolValue === "string" && toolValue.trim() && toolValue !== key) return toolValue;

    const suffix = key.startsWith("share.") ? key.slice("share.".length) : key;
    const siteKey = "home.share." + suffix;
    const siteValue = window.SakinaI18n?.t(siteKey);
    return typeof siteValue === "string" && siteValue.trim() && siteValue !== siteKey
      ? siteValue
      : fallback;
  };

  const getShareContext = () => {
    const canonical = document.querySelector('link[rel="canonical"]')?.href || window.location.href.split("#")[0];
    const title = document.querySelector('meta[property="og:title"]')?.content || document.title;
    const description = document.querySelector('meta[property="og:description"]')?.content
      || document.querySelector('meta[name="description"]')?.content
      || translate("share.description", "Free tools from ANASQOR.");
    const messagePrefix = translate("share.messagePrefix", "Sharing");
    const text = messagePrefix + " " + title + " — " + description + " | ANASQOR.";
    return { canonical, title, description, text };
  };

  const makeUrl = (canonical, source) => {
    const url = new URL(canonical, window.location.origin);
    url.hash = "";
    url.searchParams.set("utm_source", source);
    url.searchParams.set("utm_medium", "organic_share");
    url.searchParams.set("utm_campaign", "sakina_growth");
    return url.toString();
  };

  const setStatus = (panel, message, error = false) => {
    const output = panel.querySelector("[data-share-status]");
    if (!output) return;
    output.textContent = message;
    output.dataset.state = error ? "error" : "success";
  };

  const refreshShareLinks = () => {
    const context = getShareContext();
    panels.forEach((panel) => {
      const whatsapp = panel.querySelector("[data-share-whatsapp]");
      const telegram = panel.querySelector("[data-share-telegram]");

      if (whatsapp) {
        whatsapp.href = "https://wa.me/?text=" + encodeURIComponent(context.text + " " + makeUrl(context.canonical, "whatsapp"));
        whatsapp.target = "_blank";
        whatsapp.rel = "noopener noreferrer";
      }
      if (telegram) {
        telegram.href = "https://t.me/share/url?" + new URLSearchParams({
          url: makeUrl(context.canonical, "telegram"),
          text: context.text
        }).toString();
        telegram.target = "_blank";
        telegram.rel = "noopener noreferrer";
      }
    });
  };

  panels.forEach((panel) => {
    const nativeButton = panel.querySelector("[data-share-native]");
    const copyButton = panel.querySelector("[data-share-copy]");

    nativeButton?.addEventListener("click", async () => {
      const context = getShareContext();
      if (!navigator.share) {
        setStatus(panel, translate("share.unavailable", "Direct sharing is not supported in this browser. Use WhatsApp, Telegram, or copy the link."));
        return;
      }
      try {
        await navigator.share({
          title: context.title,
          text: context.text,
          url: makeUrl(context.canonical, "native_share")
        });
        setStatus(panel, translate("share.opened", "Your device share sheet was opened."));
      } catch (error) {
        if (error?.name !== "AbortError") {
          setStatus(panel, translate("share.error", "Sharing failed on this device. Use another share link or copy the URL."), true);
        }
      }
    });

    copyButton?.addEventListener("click", async () => {
      const context = getShareContext();
      const value = makeUrl(context.canonical, "copy_link");
      try {
        if (navigator.clipboard?.writeText) {
          await navigator.clipboard.writeText(value);
        } else {
          const field = document.createElement("textarea");
          field.value = value;
          field.setAttribute("readonly", "");
          field.style.position = "fixed";
          field.style.opacity = "0";
          document.body.append(field);
          field.select();
          const copied = document.execCommand("copy");
          field.remove();
          if (!copied) throw new Error("clipboard_unavailable");
        }
        setStatus(panel, translate("share.copied", "Link copied. Send it to someone who may find it useful."));
      } catch (_) {
        setStatus(panel, translate("share.copyFailed", "Automatic copy failed. Copy the page URL from your browser bar."), true);
      }
    });
  });

  refreshShareLinks();
  window.addEventListener("sakina:langchange", refreshShareLinks);
})();