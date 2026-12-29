(() => {
  "use strict";
  const $ = (s) => document.querySelector(s);
  const page = document.body.dataset.page;
  const status = $("#status");
  const t = (key, fallback) => window.SakinaToolsI18n?.t(key, fallback) || fallback;
  const say = (message, error = false) => { if (status) { status.textContent = message; status.style.color = error ? "#ffb4a9" : ""; } };
  if (page === "prayer") {
    const form = $("#prayer-form");
    const button = $("#load-times");
    const names = [["Fajr","prayer.fajr"],["Sunrise","prayer.sunrise"],["Dhuhr","prayer.dhuhr"],["Asr","prayer.asr"],["Maghrib","prayer.maghrib"],["Isha","prayer.isha"]];
    const cleanTime = value => String(value || "").split(" ")[0].slice(0,5);
    form?.addEventListener("submit", async event => {
      event.preventDefault();
      const city = $("#city").value.trim();
      const country = $("#country").value.trim();
      if (!city || !country) { say(t("prayer.cityRequired", "Enter a city and country first."), true); return; }
      button.disabled = true;
      say(t("prayer.loading", "Loading prayer times..."));
      try {
        const date = new Intl.DateTimeFormat("en-GB", {day:"2-digit",month:"2-digit",year:"numeric"}).format(new Date()).replaceAll("/","-");
        const url = new URL("https://api.aladhan.com/v1/timingsByCity/" + date);
        url.search = new URLSearchParams({city,country,method:$("#method")?.value || "13"}).toString();
        const response = await fetch(url, {headers:{Accept:"application/json"},cache:"no-store"});
        if (!response.ok) throw new Error(t("prayer.networkError", "Could not connect to the prayer-time source."));
        const payload = await response.json();
        if (!payload || typeof payload.code !== "number" || !payload.data) throw new Error(t("prayer.invalidResponse", "The prayer-time source returned an invalid response."));
        if (payload.code !== 200 || !payload.data.timings) throw new Error(t("prayer.noCity", "No times were found for this city. Check the spelling."));
        const timings = payload.data.timings;
        $("#times").replaceChildren(...names.map(([key,label]) => {
          const item = document.createElement("div"); item.className = "time";
          const time = document.createElement("strong"); time.textContent = cleanTime(timings[key]);
          const title = document.createElement("span"); title.textContent = t(label, label);
          item.append(time,title); return item;
        }));
        $("#result-title").textContent = t("prayer.resultTitle", "Prayer times for") + " " + city + (payload.data.date?.readable ? " — " + payload.data.date.readable : "");
        say(t("prayer.sourceNote", "Source: AlAdhan. Local calculation methods may differ from official timetables."));
      } catch (error) { say(error.message || t("prayer.genericError", "An unexpected error occurred. Please try again."), true); }
      finally { button.disabled = false; }
    });
  }
  if (page === "qibla") {
    const button = $("#find-qibla");
    const toRad = n => n * Math.PI / 180;
    const toDeg = n => (n * 180 / Math.PI + 360) % 360;
    button?.addEventListener("click", () => {
      if (!("geolocation" in navigator)) { say(t("qibla.unsupported", "This browser does not support geolocation."), true); return; }
      button.disabled = true; say(t("qibla.waiting", "Waiting for location permission from your device..."));
      navigator.geolocation.getCurrentPosition(position => {
        const lat = position.coords.latitude, lon = position.coords.longitude;
        const kaabaLat = 21.422487, kaabaLon = 39.826206;
        const dLon = toRad(kaabaLon - lon);
        const y = Math.sin(dLon);
        const x = Math.cos(toRad(lat))*Math.tan(toRad(kaabaLat))-Math.sin(toRad(lat))*Math.cos(dLon);
        const bearing = toDeg(Math.atan2(y,x));
        $("#bearing").textContent = bearing.toFixed(1) + "°";
        $("#needle").style.transform = "rotate(" + bearing + "deg)";
        $("#qibla-result").hidden = false;
        say(t("qibla.success", "Direction calculated on your device. Your coordinates were not sent to ANASQOR servers."));
        button.disabled = false;
      }, error => {
        const messages = {1:t("qibla.permissionDenied", "Location permission was denied."),2:t("qibla.positionUnavailable", "Your location is currently unavailable."),3:t("qibla.timeout", "Location lookup timed out. Please try again.")};
        say(messages[error.code] || t("qibla.genericError", "Could not determine your location."), true); button.disabled = false;
      }, {enableHighAccuracy:true,timeout:15000,maximumAge:60000});
    });
  }
  if (page === "tasbih") {
    const key = "sakina-web-tasbih-v1";
    let count = 0;
    try { count = Math.max(0, Number(localStorage.getItem(key)) || 0); } catch (_) {}
    const output = $("#count");
    const render = () => { output.textContent = new Intl.NumberFormat(document.documentElement.lang || "ar").format(count); };
    $("#increment")?.addEventListener("click", () => { count += 1; render(); try { localStorage.setItem(key,String(count)); } catch (_) {} });
    $("#reset")?.addEventListener("click", () => { count = 0; render(); try { localStorage.setItem(key,"0"); } catch (_) {} say(t("tasbih.resetDone", "The counter on this device has been reset.")); });
    render();
  }
})();