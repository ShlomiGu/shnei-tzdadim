// Cloudflare Pages: /j/CODE, invite links. The logic is shared with Netlify (invite/netlify/edge-functions/invite.ts).
import invite from "../../invite/netlify/edge-functions/invite.ts";
export const onRequest = (c) => invite(c.request, { params: c.params });
