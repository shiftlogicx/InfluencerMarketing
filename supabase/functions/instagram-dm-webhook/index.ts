import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const META_WEBHOOK_VERIFY_TOKEN = Deno.env.get("META_WEBHOOK_VERIFY_TOKEN") ?? "influencer_io_verify_token";
const IG_PAGE_ACCESS_TOKEN = Deno.env.get("IG_PAGE_ACCESS_TOKEN") ?? "";

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

function normalizeIgHandle(raw: string): string {
  const cleaned = (raw || "").trim().toLowerCase().split("?")[0].split("#")[0];
  const segments = cleaned.split("/").filter(Boolean);
  let handle = segments.length > 0 ? segments[segments.length - 1] : "";
  if (handle.startsWith("@")) handle = handle.substring(1);
  return handle;
}

async function resolveInstagramUsername(senderId: string): Promise<string> {
  if (!IG_PAGE_ACCESS_TOKEN || !senderId) return "";
  try {
    const res = await fetch(
      `https://graph.facebook.com/v19.0/${encodeURIComponent(senderId)}?fields=username,name&access_token=${encodeURIComponent(IG_PAGE_ACCESS_TOKEN)}`,
    );
    if (!res.ok) return "";
    const json = await res.json();
    return normalizeIgHandle(json?.username || "");
  } catch {
    return "";
  }
}

async function sendConfirmationDm(recipientId: string, text: string): Promise<void> {
  if (!IG_PAGE_ACCESS_TOKEN || !recipientId) return;
  try {
    await fetch(
      `https://graph.facebook.com/v19.0/me/messages?access_token=${encodeURIComponent(IG_PAGE_ACCESS_TOKEN)}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          recipient: { id: recipientId },
          message: { text },
        }),
      },
    );
  } catch {
    // Non-blocking confirmation reply
  }
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  // 1. Meta Webhook Subscription Verification Handshake (GET)
  if (req.method === "GET") {
    const url = new URL(req.url);
    const mode = url.searchParams.get("hub.mode");
    const token = url.searchParams.get("hub.verify_token");
    const challenge = url.searchParams.get("hub.challenge") ?? "";

    if (mode === "subscribe" && token === META_WEBHOOK_VERIFY_TOKEN) {
      return new Response(challenge, { status: 200, headers: { "Content-Type": "text/plain" } });
    }
    return new Response("Forbidden", { status: 403 });
  }

  // 2. Incoming Instagram DM Event (POST)
  try {
    const body = await req.json();
    const entries = Array.isArray(body?.entry) ? body.entry : [];
    const processed: Array<Record<string, unknown>> = [];

    for (const entry of entries) {
      const messagingEvents = Array.isArray(entry?.messaging) ? entry.messaging : [];
      for (const event of messagingEvents) {
        if (event?.message?.is_echo) continue;

        const senderId = String(event?.sender?.id ?? "");
        const messageText = String(event?.message?.text ?? "");
        const codeMatch = messageText.toUpperCase().match(/PULSE-[A-Z0-9]{4,8}/);
        if (!senderId || !codeMatch) continue;

        const code = codeMatch[0];
        const senderUsername = await resolveInstagramUsername(senderId);

        const { data: creators, error: fetchErr } = await supabase
          .from("users_influencer")
          .select("id, name, social_links");
        if (fetchErr || !creators) continue;

        const matched = creators.find((row) => {
          const social = (row.social_links || {}) as Record<string, string>;
          const rowCode = (social["verification_code"] || "").trim().toUpperCase();
          if (rowCode !== code) return false;
          if (!senderUsername) return true;
          const declaredIg = normalizeIgHandle(social["ig"] || "");
          return !declaredIg || declaredIg === "creator" || declaredIg === senderUsername;
        });

        if (!matched) {
          await sendConfirmationDm(
            senderId,
            `We received ${code}, but could not match it to your @handle on influencer.io. Make sure your Instagram URL in onboarding matches this account.`,
          );
          processed.push({ senderId, code, matched: false });
          continue;
        }

        const updatedSocial = {
          ...((matched.social_links || {}) as Record<string, string>),
          verified_ig: "ig_dm",
          verification_code: code,
          ...(senderUsername ? { ig: `https://instagram.com/${senderUsername}` } : {}),
        };

        await supabase
          .from("users_influencer")
          .update({
            social_links: updatedSocial,
            updated_at: new Date().toISOString(),
          })
          .eq("id", matched.id);

        await sendConfirmationDm(
          senderId,
          `Verified on influencer.io! Your ${senderUsername ? `@${senderUsername} ` : ""}creator profile now qualifies for the Verified Badge.`,
        );

        processed.push({
          influencer_id: matched.id,
          senderUsername,
          code,
          matched: true,
        });
      }
    }

    return new Response(JSON.stringify({ status: "ok", processed }), {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Webhook processing failed";
    return new Response(JSON.stringify({ status: "error", message }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
