// Backblaze B2 through its S3-compatible API (cold storage for albums kept forever).
// Secrets: B2_KEY_ID, B2_APP_KEY, B2_BUCKET, B2_ENDPOINT (e.g. https://s3.eu-central-003.backblazeb2.com).
// The bucket is private: files are read through short-lived signed links.
import { AwsClient } from "npm:aws4fetch@1.0.20";

const ID = Deno.env.get("B2_KEY_ID") || "";
const KEY = Deno.env.get("B2_APP_KEY") || "";
const BUCKET = Deno.env.get("B2_BUCKET") || "";
const ENDPOINT = (Deno.env.get("B2_ENDPOINT") || "").replace(/\/+$/, "");
const REGION = (ENDPOINT.match(/s3\.([a-z0-9-]+)\.backblazeb2\.com/) || [])[1] || "us-east-1";

export const b2Ready = () => !!(ID && KEY && BUCKET && ENDPOINT);
const aws = () => new AwsClient({ accessKeyId: ID, secretAccessKey: KEY, service: "s3", region: REGION });
const url = (key: string) => `${ENDPOINT}/${BUCKET}/${key.split("/").map(encodeURIComponent).join("/")}`;

export async function b2Put(key: string, body: ArrayBuffer, type: string) {
  const r = await aws().fetch(url(key), { method: "PUT", body, headers: { "Content-Type": type } });
  if (!r.ok) throw new Error(`b2 put ${r.status} ${(await r.text()).slice(0, 200)}`);
}
export async function b2Size(key: string): Promise<number> {
  const r = await aws().fetch(url(key), { method: "HEAD" });
  return r.ok ? Number(r.headers.get("content-length") || -1) : -1;
}
export async function b2Delete(key: string) {
  const r = await aws().fetch(url(key), { method: "DELETE" });
  if (!r.ok && r.status !== 404) throw new Error(`b2 delete ${r.status}`);
}
export async function b2SignedGet(key: string, seconds = 3600): Promise<string> {
  const u = new URL(url(key));
  u.searchParams.set("X-Amz-Expires", String(seconds));
  const signed = await aws().sign(u.toString(), { method: "GET", aws: { signQuery: true } });
  return signed.url;
}
