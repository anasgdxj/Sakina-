const LEGACY_ORIGIN = "https://noor-alabad.pages.dev";
const ADMIN_ORIGIN = "https://noor-alabad-admin.pages.dev";
const REPOSITORY = "anasgdxj/Sakina-";
const REF = "feat/dodo-payments-foundation";
const STAGED_EXACT = new Set([
  "/tools.css",
  "/tools.js",
  "/tools-i18n.js",
  "/tools-locales.js",
  "/share.js",
  "/eased-adaptation.css",
  "/brand-skin.css",
  "/verses.js",
  "/verses.css",
  "/verses-locales.js",
  "/i18n/runtime.js",
  "/i18n/locales-rtl-en.js",
  "/assets/mark.svg",
]);
const MIME = {
  ".html":"text/html; charset=utf-8",
  ".css":"text/css; charset=utf-8",
  ".js":"application/javascript; charset=utf-8",
  ".mjs":"application/javascript; charset=utf-8",
  ".json":"application/json; charset=utf-8",
  ".webmanifest":"application/manifest+json; charset=utf-8",
  ".xml":"application/xml; charset=utf-8",
  ".svg":"image/svg+xml",
  ".txt":"text/plain; charset=utf-8",
  ".png":"image/png",
  ".jpg":"image/jpeg",
  ".jpeg":"image/jpeg",
  ".webp":"image/webp",
  ".ico":"image/x-icon",
  ".woff":"font/woff",
  ".woff2":"font/woff2",
  ".ttf":"font/ttf",
  ".mp3":"audio/mpeg",
  ".m4a":"audio/mp4",
};
function normalizePath(pathname) {
  let path;
  try { path=decodeURIComponent(pathname); } catch { return null; }
  if (path.includes(String.fromCharCode(92)) || path.split("/").some(part=>part==="."||part==="..")) return null;
  return path || "/";
}
function isAdminPath(path) {
  return path === "/admin" || path.startsWith("/admin/");
}
function isStagedPath(path) {
  return path==="/tools"||path.startsWith("/tools/")||path==="/tv"||path.startsWith("/tv/")||path==="/verses"||path.startsWith("/verses/")||STAGED_EXACT.has(path);
}
function previewHeaders(sourceHeaders,path,staged) {
  const headers=new Headers(sourceHeaders);
  headers.set("X-Robots-Tag","noindex, nofollow");
  headers.set("X-Content-Type-Options","nosniff");
  headers.set("Referrer-Policy","strict-origin-when-cross-origin");
  headers.set("X-Frame-Options","DENY");
  headers.set("Cache-Control","no-store");
  headers.delete("Content-Length");
  headers.delete("Content-Encoding");
  if(staged) {
    const extension=path.slice(path.lastIndexOf(".")).toLowerCase();
    headers.set("Content-Type",MIME[extension]||"application/octet-stream");
  }
  return headers;
}
function textResponse(body,status=200) {
  return new Response(body,{status,headers:{
    "Content-Type":"text/plain; charset=utf-8",
    "X-Robots-Tag":"noindex, nofollow",
    "X-Content-Type-Options":"nosniff",
    "Cache-Control":"no-store"
  }});
}
function previewNavigation() {
  return `<aside class="sakina-preview-nav" aria-label="ميزات سكينة قيد المعاينة">
    <div class="sakina-preview-inner">
      <span class="sakina-preview-label">معاينة الدمج</span>
      <strong>منظومة سكينة الموحدة</strong>
      <nav>
        <a href="/admin/">لوحة الإدارة الحالية</a>
        <a href="/tools/">الأدوات اليومية</a>
        <a href="/tv/">المصحف على التلفاز</a>
        <a href="/verses/">آيات للمشاركة</a>
      </nav>
    </div>
  </aside>
  <style>
    .sakina-preview-nav{position:relative;z-index:5;padding:10px 24px;border-bottom:1px solid rgba(112,142,146,.24);background:linear-gradient(90deg,rgba(230,239,235,.96),rgba(243,239,224,.96));color:#263b3d;font-family:inherit}
    .sakina-preview-inner{width:min(1180px,100%);margin:auto;display:flex;align-items:center;gap:14px;flex-wrap:wrap}
    .sakina-preview-label{padding:4px 8px;border-radius:20px;background:#dce7e1;color:#4e706c;font-size:10px;font-weight:700}
    .sakina-preview-inner strong{font-size:11px;font-weight:700}
    .sakina-preview-inner nav{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-inline-start:auto}
    .sakina-preview-inner nav a{padding:6px 10px;border:1px solid rgba(66,98,93,.2);border-radius:8px;color:#355451;text-decoration:none;font-size:10px;font-weight:600}
    .sakina-preview-inner nav a:hover{background:#e2ebe5;border-color:#7899a0}
    @media(max-width:600px){.sakina-preview-inner{gap:8px}.sakina-preview-inner nav{width:100%;margin-inline-start:0}.sakina-preview-inner nav a{flex:1;text-align:center}}
  </style>`;
}
export default {
  async fetch(request) {
    if(request.method!=="GET"&&request.method!=="HEAD") return textResponse("Method Not Allowed",405);
    const incoming=new URL(request.url);
    const path=normalizePath(incoming.pathname);
    if(!path) return textResponse("Not Found",404);
    if(path==="/robots.txt") return textResponse("User-agent: *\nDisallow: /\n");
    const admin=isAdminPath(path);
    const staged=isStagedPath(path);
    let upstreamUrl;
    if(admin) {
      const adminPath = path === "/admin" ? "/index.html" : path.slice("/admin".length) || "/";
      upstreamUrl = ADMIN_ORIGIN + adminPath + incoming.search;
    } else if(staged) {
      let filePath=path;
      if(path==="/tools"||path==="/tv"||path==="/verses") filePath=path+"/index.html";
      else if(path.endsWith("/")) filePath=path+"index.html";
      else if(!path.split("/").pop().includes(".")) filePath=path+"/index.html";
      upstreamUrl="https://raw.githubusercontent.com/"+REPOSITORY+"/"+REF+"/site"+filePath+incoming.search;
    } else {
      let currentPath=path==="/" ? "/index.html" : path;
      if(!currentPath.split("/").pop().includes(".")&&!currentPath.endsWith("/")) currentPath+="/";
      upstreamUrl=LEGACY_ORIGIN+currentPath+incoming.search;
    }
    try {
      const upstream=await fetch(upstreamUrl,{
        method:request.method,
        headers:{Accept:request.headers.get("Accept")||"*/*"},
        redirect:"follow"
      });
      if(!upstream.ok) return textResponse(upstream.status===404?"Not Found":"Preview upstream unavailable",upstream.status);
      const headers=previewHeaders(upstream.headers,path,staged);
      if(!staged&&!admin&&path==="/"&&request.method==="GET") {
        const original=await upstream.text();
        const injection=previewNavigation();
        const modified=original.includes("<main")?original.replace(/<main\b/i,injection+"<main"):original.replace(/<\/body>/i,injection+"</body>");
        headers.set("Content-Type","text/html; charset=utf-8");
        return new Response(modified,{status:upstream.status,headers});
      }
      return new Response(request.method==="HEAD"?null:upstream.body,{status:upstream.status,headers});
    } catch(error) {
      console.error("Sakina unified preview upstream error:",error);
      return textResponse("Preview upstream unavailable",502);
    }
  }
};
