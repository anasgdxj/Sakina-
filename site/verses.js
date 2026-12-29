(() => {
"use strict";
const locales=window.SakinaVerseLocales||{};
const supported=["ar","en"];
const params=new URLSearchParams(location.search);
const fromUrl=(params.get("lang")||"").toLowerCase().split("-")[0];
let lang=supported.includes(fromUrl)?fromUrl:"";
if(!lang){const runtimeLang=window.SakinaI18n?.getLang?.();if(supported.includes(runtimeLang))lang=runtimeLang;}
if(!lang){try{const saved=localStorage.getItem("sakina-site-lang");if(supported.includes(saved))lang=saved;}catch(_){}}
if(!lang){const documentLang=(document.documentElement.lang||"").toLowerCase().split("-")[0];if(supported.includes(documentLang))lang=documentLang;}
if(!lang)lang="ar";
const root=document.documentElement;
const page=document.body.dataset.versePage||"directory";
const ids=["kursi","ikhlas","falaq","nas"];
const text={
kursi:"ٱللَّهُ لَآ إِلَـٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُۥ مَا فِى ٱلسَّمَـٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَىْءٍ مِّنْ عِلْمِهِۦٓ إِلَّا بِمَا شَآءَ ۚ وَسِعَ كُرْسِيُّهُ ٱلسَّمَـٰوَٰتِ وَٱلْأَرْضَ ۖ وَلَا يَـُٔودُهُۥ حِفْظُهُمَا ۚ وَهُوَ ٱلْعَلِىُّ ٱلْعَظِيمُ",
ikhlas:"بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ\nقُلْ هُوَ ٱللَّهُ أَحَدٌ\nٱللَّهُ ٱلصَّمَدُ\nلَمْ يَلِدْ وَلَمْ يُولَدْ\nوَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ",
falaq:"بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ\nقُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ\nمِن شَرِّ مَا خَلَقَ\nوَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ\nوَمِن شَرِّ ٱلنَّفَّـٰثَـٰتِ فِى ٱلْعُقَدِ\nوَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ",
nas:"بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ\nقُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ\nمَلِكِ ٱلنَّاسِ\nإِلَـٰهِ ٱلنَّاسِ\nمِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ\nٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ\nمِنَ ٱلْجِنَّةِ وَٱلنَّاسِ"
};
const locale=()=>locales[lang]||locales.en;
const tr=(key)=>key.split(".").reduce((o,k)=>o?.[k],locale())||key;
const set=(selector,value)=>{const el=document.querySelector(selector);if(el)el.textContent=value;};
const meta=(selector,value)=>{const el=document.querySelector(selector);if(el&&value)el.setAttribute("content",value);};
function apply(){
const l=locale();root.lang=lang;root.dir=lang==="ar"?"rtl":"ltr";
document.querySelectorAll("[data-verse-i18n]").forEach(el=>{const key=el.dataset.verseI18n;el.textContent=tr(key);});
const select=document.querySelector("[data-tool-language]");if(select){select.value=lang;select.setAttribute("aria-label",l.languageLabel);}
const setControl=(selector,value)=>{const el=document.querySelector(selector);if(el)el.textContent=value;};
setControl("[data-verse-download]",l.downloadCard);
setControl("[data-share-native]",l.shareNative);
setControl("[data-share-whatsapp]",l.shareWhatsapp);
setControl("[data-share-telegram]",l.shareTelegram);
setControl("[data-share-copy]",l.shareCopyLink);
setControl("[data-verse-privacy]",l.privacy);
const title=page==="directory"?l.directoryTitle:l.verse[page]+" — "+(lang==="ar"?"سكينة":"SAKINA");
const description=page==="directory"?l.directoryDescription:(l.verse[page]+" · "+l.refs[page]+" · "+l.shareDescription);
document.title=title;meta('meta[name="description"]',description);meta('meta[property="og:title"]',title);meta('meta[property="og:description"]',description);meta('meta[name="twitter:title"]',title);meta('meta[name="twitter:description"]',description);
const canonical=document.querySelector('link[rel="canonical"]');if(canonical){const url=canonical.href;const clean=new URL(url);clean.search="";if(lang!=="ar")clean.searchParams.set("lang",lang);canonical.href=clean.toString();meta('meta[property="og:url"]',clean.toString());}
document.querySelectorAll("[data-verse-reference]").forEach(ref=>{if(page!=="directory")ref.textContent=l.refs[page];});
const name=document.querySelector("[data-verse-name]");if(name&&page!=="directory")name.textContent=l.verse[page];
const structured=document.querySelector('script[type="application/ld+json"]');if(structured){try{const data=JSON.parse(structured.textContent);data.name=title;data.description=description;data.inLanguage=lang;structured.textContent=JSON.stringify(data);}catch(_){}}
window.dispatchEvent(new Event("sakina:langchange"));
}
document.querySelector("[data-tool-language]")?.addEventListener("change",event=>{lang=event.target.value;if(!supported.includes(lang))lang="en";try{localStorage.setItem("sakina-site-lang",lang);}catch(_){}const url=new URL(location.href);url.searchParams.set("lang",lang);location.href=url.toString();});

document.querySelector("[data-verse-download]")?.addEventListener("click",async()=>{
const status=document.querySelector("[data-verse-status]");
const button=document.querySelector("[data-verse-download]");
if(!text[page]||!status)return;
button.disabled=true;
try{
if(document.fonts?.ready)await document.fonts.ready;
const canvas=document.createElement("canvas");
canvas.width=1200;canvas.height=630;
const ctx=canvas.getContext("2d");
if(!ctx)throw new Error("canvas_unavailable");
const background=ctx.createLinearGradient(0,0,1200,630);
background.addColorStop(0,"#07150f");background.addColorStop(.52,"#123426");background.addColorStop(1,"#06110c");
ctx.fillStyle=background;ctx.fillRect(0,0,1200,630);
const glow=ctx.createRadialGradient(600,220,30,600,260,650);
glow.addColorStop(0,"rgba(218,185,112,.16)");glow.addColorStop(1,"rgba(218,185,112,0)");
ctx.fillStyle=glow;ctx.fillRect(0,0,1200,630);
ctx.strokeStyle="rgba(217,185,120,.75)";ctx.lineWidth=2;ctx.strokeRect(28,28,1144,574);
ctx.strokeStyle="rgba(217,185,120,.25)";ctx.lineWidth=1;ctx.strokeRect(42,42,1116,546);
for(const x of [74,1126])for(const y of [74,556]){ctx.beginPath();ctx.arc(x,y,8,0,Math.PI*2);ctx.fillStyle="#d9b978";ctx.fill();}
ctx.direction="rtl";ctx.textAlign="center";ctx.fillStyle="#d9b978";ctx.font="700 27px Cairo,Arial,sans-serif";
ctx.fillText("سكينة",600,91);
ctx.fillStyle="#f4f0e6";ctx.font="700 38px Cairo,Arial,sans-serif";
ctx.fillText(locale().verse[page],600,145);
ctx.fillStyle="#d9b978";ctx.font="600 23px Cairo,Arial,sans-serif";
ctx.fillText(locale().refs[page],600,184);
const wrap=(line,maxWidth)=>{
const words=line.trim().split(/\s+/);const lines=[];let current="";
for(const word of words){const candidate=current?current+" "+word:word;if(current&&ctx.measureText(candidate).width>maxWidth){lines.push(current);current=word;}else current=candidate;}
if(current)lines.push(current);return lines;
};
let fontSize=44,lines=[],lineHeight=58;
for(;fontSize>=28;fontSize-=2){ctx.font="700 "+fontSize+"px Amiri,serif";lines=text[page].split("\n").flatMap(line=>wrap(line,1040));lineHeight=Math.round(fontSize*1.48);if(lines.length*lineHeight<=330)break;}
if(lines.length*lineHeight>340)throw new Error("text_does_not_fit");
ctx.fillStyle="#fffaf0";ctx.font="700 "+fontSize+"px Amiri,serif";ctx.textBaseline="middle";
const startY=365-(lines.length*lineHeight)/2+lineHeight/2;
lines.forEach((line,index)=>ctx.fillText(line,600,startY+index*lineHeight,1060));
ctx.direction="ltr";ctx.fillStyle="rgba(244,240,230,.72)";ctx.font="18px Cairo,Arial,sans-serif";
ctx.fillText("Quran text: Tanzil Project · CC BY 3.0 · sakina-alabad.pages.dev",600,565);
const blob=await new Promise(resolve=>canvas.toBlob(resolve,"image/png"));
if(!blob)throw new Error("png_export_failed");
const url=URL.createObjectURL(blob);const anchor=document.createElement("a");anchor.href=url;anchor.download="sakina-"+page+"-quran-card.png";document.body.append(anchor);anchor.click();anchor.remove();URL.revokeObjectURL(url);
status.textContent=locale().downloadReady;
}catch(_){status.textContent=locale().downloadError;}
finally{button.disabled=false;}
});

document.querySelector("[data-verse-copy]")?.addEventListener("click",async()=>{const value=text[page]+"\n"+locale().refs[page]+"\nhttps://tanzil.net";const status=document.querySelector("[data-verse-status]");if(!status)return;try{await navigator.clipboard.writeText(value);status.textContent=locale().copied;}catch(_){status.textContent=locale().copyError;}});
if(page!=="directory"){const output=document.querySelector("[data-verse-text]");if(output)output.textContent=text[page];}
apply();
})();