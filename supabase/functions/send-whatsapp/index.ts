import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface WhatsAppPayload {
  event: "welcome" | "profile_view";
  recipient_phone: string;
  recipient_name?: string;
  role?: "brand" | "influencer";
  business_name?: string;
  influencer_tier?: "free" | "gold" | "burgundy";
  brand_name?: string;
  brand_person?: string;
  brand_phone?: string;
  brand_location?: string;
  brand_category?: string;
}

function normalizeE164(raw: string): string {
  const trimmed = (raw || "").trim().replace(/^whatsapp:/i, "");
  const digits = trimmed.replace(/\D/g, "");
  if (!digits) return "";
  if (trimmed.startsWith("+")) return `+${digits}`;
  if (digits.length === 10) return `+91${digits}`;
  return `+${digits}`;
}

function formatTwilioWhatsAppAddress(raw: string): string {
  const e164 = normalizeE164(raw);
  return e164 ? `whatsapp:${e164}` : "";
}

function buildMessageBody(payload: WhatsAppPayload): string {
  if (payload.event === "welcome") {
    const name = (payload.recipient_name || "").trim() || "there";
    if (payload.role === "brand") {
      const biz = (payload.business_name || "").trim();
      const bizNote = biz ? ` for ${biz}` : "";
      return `Welcome to influencer.io, ${name}! Your brand account${bizNote} is now active. Discover verified regional creators and send direct inquiries cleanly.`;
    }
    const tier = (payload.influencer_tier || "gold").toUpperCase();
    return `Welcome to influencer.io, ${name}! You have successfully signed up as a Creator (${tier} tier). Brands can now discover your media kit and reach out directly.`;
  }

  // Profile View alert with Gold / Burgundy vs Lower Tier visibility
  const tier = (payload.influencer_tier || "free").toLowerCase();
  const isHigherTier = tier === "gold" || tier === "burgundy";
  const location = payload.brand_location || "your region";

  if (isHigherTier) {
    const brandName = payload.brand_name || "A verified brand";
    const contactPerson = payload.brand_person ? ` (${payload.brand_person})` : "";
    const brandPhone = payload.brand_phone || "No phone listed";
    const category = payload.brand_category || "upcoming collaborations";
    return `influencer.io (${tier.toUpperCase()} Alert): ${brandName}${contactPerson} from ${location} viewed your profile for ${category}! Direct Contact: ${brandPhone}.`;
  }

  return `influencer.io Alert: Someone from ${location} just viewed your creator profile! Purchase our Gold or Burgundy higher-tier membership on influencer.io to reveal who viewed your profile and access their business name & direct contact number.`;
}

async function sendViaTwilio(
  accountSid: string,
  authToken: string,
  fromNumber: string,
  toE164: string,
  bodyText: string
) {
  const endpoint = `https://api.twilio.com/2010-04-01/Accounts/${accountSid}/Messages.json`;
  const fromWa = formatTwilioWhatsAppAddress(fromNumber);
  const toWa = `whatsapp:${toE164}`;

  if (!fromWa) {
    throw new Error("TWILIO_WHATSAPP_FROM is invalid.");
  }

  const form = new URLSearchParams({
    From: fromWa,
    To: toWa,
    Body: bodyText,
  });

  const basicAuth = btoa(`${accountSid}:${authToken}`);
  const res = await fetch(endpoint, {
    method: "POST",
    headers: {
      Authorization: `Basic ${basicAuth}`,
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: form.toString(),
  });

  const data = await res.json();
  if (!res.ok) {
    const errMsg = data?.message || `Twilio API error (${res.status})`;
    const code = data?.code ? ` [Twilio Code ${data.code}]` : "";
    throw new Error(`${errMsg}${code}`);
  }

  return {
    provider: "twilio_whatsapp_api",
    message_id: data?.sid ?? null,
    twilio_status: data?.status ?? null,
    from: fromWa,
    to: toWa,
  };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const payload: WhatsAppPayload = await req.json();
    const toE164 = normalizeE164(payload.recipient_phone);

    if (!toE164 || toE164.length < 11) {
      return new Response(
        JSON.stringify({
          status: "error",
          message: "Valid E.164 recipient_phone is required.",
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 400 }
      );
    }

    const messageText = buildMessageBody(payload);

    const twilioSid = Deno.env.get("TWILIO_ACCOUNT_SID") ?? "";
    const twilioToken = Deno.env.get("TWILIO_AUTH_TOKEN") ?? "";
    const twilioFrom = Deno.env.get("TWILIO_WHATSAPP_FROM") ?? "";

    if (!twilioSid || !twilioToken || !twilioFrom) {
      const missing = [
        !twilioSid ? "TWILIO_ACCOUNT_SID" : null,
        !twilioToken ? "TWILIO_AUTH_TOKEN" : null,
        !twilioFrom ? "TWILIO_WHATSAPP_FROM" : null,
      ].filter(Boolean);

      return new Response(
        JSON.stringify({
          status: "not_configured",
          message: `Missing Twilio Edge Function secrets: ${missing.join(", ")}`,
          missing_secrets: missing,
          prepared_recipient: toE164,
          prepared_message: messageText,
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 503 }
      );
    }

    const result = await sendViaTwilio(twilioSid, twilioToken, twilioFrom, toE164, messageText);
    return new Response(
      JSON.stringify({
        status: "sent",
        recipient: toE164,
        event: payload.event,
        ...result,
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 200 }
    );
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Failed to send WhatsApp message.";
    return new Response(
      JSON.stringify({
        status: "error",
        message,
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 500 }
    );
  }
});
