// Cloudflare Pages Middleware:
// Upgrade Cloudflare Pages' built-in 308 trailing-slash redirects on real pages
// to standard HTTP 301 Moved Permanently, without affecting /api/* or 404 pages.
export async function onRequest(context) {
  const url = new URL(context.request.url);
  if (url.pathname.startsWith('/api/')) {
    return context.next();
  }

  const res = await context.next();
  if (res.status === 308) {
    const loc = res.headers.get('location');
    if (loc) {
      const headers = new Headers(res.headers);
      return new Response(null, { status: 301, headers });
    }
  }
  return res;
}
