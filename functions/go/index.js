// Cloudflare Pages: /go, the short link. The logic is shared with Netlify (invite/netlify/edge-functions/go.ts).
import go from "../../invite/netlify/edge-functions/go.ts";
export const onRequest = (c) => go(c.request);
