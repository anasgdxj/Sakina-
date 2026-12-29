const REF = "feat/dodo-payments-foundation";
const REPOSITORY = "anasgdxj/Sakina-";

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "application/javascript; charset=utf-8",
  ".mjs": "application/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".webmanifest": "application/manifest+json; charset=utf-8",
  ".xml": "application/xml; charset=utf-8",
  ".svg": "image/svg+xml",
  ".txt": "text/plain; charset=utf-8",
  ".ico": "image/x-icon",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".webp": "image/webp",
};

function resolvePath(pathname) {
  let path;
  try {
    path = decodeURIComponent(pathname);
  } catch {
    return null;
  }

  if (
    path.includes(String.fromCharCode(92)) ||
    path.split("/").some((part) => part === "." || part === "..")
  ) {
    return null;
  }

  if (path === "/") return "/index.html";
  if (path.endsWith("/")) return path + "index.html";

  const last = path.split("/").pop() || "";
  return last.includes(".") ? path : path + "/index.html";
}

function securityHeaders(headers) {
  headers.set("Cache-Control", "no-store");
  headers.set("X-Content-Type-Options", "nosniff");
  headers.set("Referrer-Policy", "strict-origin-when-cross-origin");
  headers.set("X-Frame-Options", "DENY");
  headers.set("X-Robots-Tag", "noindex, nofollow");
  headers.set(
    "Permissions-Policy",
    "geolocation=(self), camera=(), microphone=(), clipboard-write=(self)",
  );
  headers.delete("Content-Length");
  return headers;
}

export default {
  async fetch(request) {
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("Method Not Allowed", {
        status: 405,
        headers: { Allow: "GET, HEAD" },
      });
    }

    const incoming = new URL(request.url);
    const path = resolvePath(incoming.pathname);
    if (!path) {
      return new Response("Not Found", {
        status: 404,
        headers: securityHeaders(new Headers()),
      });
    }

    const upstreamUrl =
      "https://raw.githubusercontent.com/" +
      REPOSITORY +
      "/" +
      REF +
      "/site" +
      path;

    try {
      const upstream = await fetch(upstreamUrl, {
        method: request.method,
        headers: { Accept: "*/*" },
        redirect: "follow",
      });

      if (!upstream.ok) {
        return new Response(upstream.status === 404 ? "Not Found" : "Preview source unavailable", {
          status: upstream.status,
          headers: securityHeaders(new Headers()),
        });
      }

      const extension = path.slice(path.lastIndexOf(".")).toLowerCase();
      const headers = securityHeaders(new Headers(upstream.headers));
      headers.set(
        "Content-Type",
        MIME[extension] || "application/octet-stream",
      );

      return new Response(request.method === "HEAD" ? null : upstream.body, {
        status: upstream.status,
        headers,
      });
    } catch (error) {
      console.error("Sakina site preview upstream failure:", error);
      return new Response("Preview source unavailable", {
        status: 502,
        headers: securityHeaders(new Headers()),
      });
    }
  },
};
