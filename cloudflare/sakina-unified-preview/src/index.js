const SITE_SOURCE =
  "https://raw.githubusercontent.com/anasgdxj/Eternal-Light-/a640b1a7c82dce77d2b34984ca5619b0414b112f/website";
const ADMIN_ORIGIN = "https://noor-alabad-admin.pages.dev";
const ADMIN_SOURCE = "https://raw.githubusercontent.com/anasgdxj/Eternal-Light-/a640b1a7c82dce77d2b34984ca5619b0414b112f/dashboard";
const PAGES_PREVIEW_ORIGIN = "https://127d37cd.noor-alabad-preview.pages.dev";
const APK_ORIGIN = "https://noor-alabad.pages.dev";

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
  ".apk":"application/vnd.android.package-archive",
};

function normalizePath(pathname) {
  let path;
  try { path=decodeURIComponent(pathname); } catch { return null; }
  if (path.includes(String.fromCharCode(92)) || path.split("/").some(part=>part==="."||part==="..")) return null;
  return path || "/";
}

function routeFile(path) {
  if (path === "/") return "/index.html";
  if (path.endsWith("/")) return path + "index.html";
  const last = path.split("/").pop() || "";
  return last.includes(".") ? path : path + "/index.html";
}

function mimeFor(path) {
  const index = path.lastIndexOf(".");
  return index < 0 ? "application/octet-stream" : MIME[path.slice(index).toLowerCase()] || "application/octet-stream";
}

function previewHeaders(sourceHeaders,path,isApi=false) {
  const headers=new Headers(sourceHeaders);
  headers.set("X-Robots-Tag","noindex, nofollow");
  headers.set("X-Content-Type-Options","nosniff");
  headers.set("Referrer-Policy","strict-origin-when-cross-origin");
  headers.set("X-Frame-Options","DENY");
  headers.set("Cache-Control","no-store");
  headers.delete("Content-Length");
  headers.delete("Content-Encoding");
  if(!isApi) headers.set("Content-Type",mimeFor(path));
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
  return `<aside class="sakina-preview-nav" aria-label="معاينة تحويل الموقع إلى سكينة">
    <div class="sakina-preview-inner">
      <span class="sakina-preview-label">معاينة غير منشورة</span>
      <strong>موقع سكينة الموحد</strong>
      <nav>
        <a href="/admin-preview/">معاينة لوحة سكينة</a>
        <a href="https://noor-alabad-admin.pages.dev/" rel="noopener">لوحة الإدارة الحالية</a>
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

function enforceNoindex(html) {
  const withoutRobots=html.replace(/<meta\s+name=["']robots["'][^>]*>/gi,"");
  const marker='<meta name="robots" content="noindex,nofollow">';
  return withoutRobots.replace(/<head\b[^>]*>/i,match=>match+"\n  "+marker);
}

export default {
  async fetch(request) {
    if(!["GET","HEAD","POST","PATCH"].includes(request.method)) return textResponse("Method Not Allowed",405);

    const incoming=new URL(request.url);
    const path=normalizePath(incoming.pathname);
    if(!path) return textResponse("Not Found",404);
    if(path==="/robots.txt") return textResponse("User-agent: *\nDisallow: /\n");

    try {
      let upstreamUrl;
      let upstreamPath;
      let admin=false;
      let adminPreview=false;
      let publicApi=false;

      if(path==="/admin-preview"||path.startsWith("/admin-preview/")) {
        adminPreview=true;
        const adminPath=path==="/admin-preview" ? "/" : path.slice("/admin-preview".length);
        upstreamPath=routeFile(adminPath);
        upstreamUrl=ADMIN_SOURCE+upstreamPath+incoming.search;
      } else if(path==="/admin"||path.startsWith("/admin/")) {
        admin=true;
        const adminPath=path==="/admin" ? "/" : path.slice("/admin".length);
        upstreamPath=routeFile(adminPath);
        upstreamUrl=ADMIN_ORIGIN+upstreamPath+incoming.search;
      } else if(path==="/downloads/app-release.apk") {
        upstreamPath=path;
        upstreamUrl=APK_ORIGIN+path+incoming.search;
      } else if(path.startsWith("/api/")) {
        publicApi=true;
        const adminApi=path==="/api/admin"||path.startsWith("/api/admin/");
        const publicApiAllowed=["/api/reviews","/api/site-stats","/api/plans","/api/contact"].includes(path)||path.startsWith("/api/reviews/");
        if(!adminApi&&!publicApiAllowed) return textResponse("Not Found",404);
        if(adminApi&&!["GET","POST","PATCH"].includes(request.method)) return textResponse("Method Not Allowed",405);
        if(!adminApi&&!["GET","HEAD","POST"].includes(request.method)) return textResponse("Method Not Allowed",405);
        upstreamPath=path;
        upstreamUrl=PAGES_PREVIEW_ORIGIN+path+incoming.search;
      } else {
        upstreamPath=routeFile(path);
        upstreamUrl=SITE_SOURCE+upstreamPath+incoming.search;
      }

      const upstreamHeaders=new Headers();
      for(const name of ["Authorization","Content-Type","Accept"]) {
        const value=request.headers.get(name);
        if(value) upstreamHeaders.set(name,value);
      }
      const init={method:request.method,headers:upstreamHeaders,redirect:"follow"};
      if(request.method!=="GET"&&request.method!=="HEAD") init.body=request.body;
      const upstream=await fetch(upstreamUrl,init);
      if(!upstream.ok && !publicApi) return textResponse(upstream.status===404?"Not Found":"Preview upstream unavailable",upstream.status);

      const headers=previewHeaders(upstream.headers,upstreamPath,publicApi);
      if(adminPreview && upstreamPath==="/admin.js" && request.method==="GET") {
        const js=await upstream.text();
        const safeJs=js.replaceAll("https://noor-alabad.pages.dev","https://sakina-unified-preview.anasgdxj.workers.dev");
        headers.set("Content-Type","application/javascript; charset=utf-8");
        return new Response(safeJs,{status:upstream.status,headers});
      }
      if(!publicApi && headers.get("Content-Type")?.startsWith("text/html") && request.method==="GET") {
        let html=await upstream.text();
        html=enforceNoindex(html);
        if(adminPreview) html=html.replaceAll("https://noor-alabad.pages.dev","https://sakina-unified-preview.anasgdxj.workers.dev");
        if(!admin&&path==="/") {
          const injection=previewNavigation();
          html=html.includes("<main")?html.replace(/<main\b/i,injection+"<main"):html.replace(/<\/body>/i,injection+"</body>");
        }
        return new Response(html,{status:upstream.status,headers});
      }

      return new Response(request.method==="HEAD"?null:upstream.body,{status:upstream.status,headers});
    } catch(error) {
      console.error("Sakina unified preview upstream error:",error);
      return textResponse("Preview upstream unavailable",502);
    }
  }
};
