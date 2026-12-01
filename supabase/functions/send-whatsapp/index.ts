import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Meta WhatsApp Business Cloud API secrets
const WHATSAPP_ACCESS_TOKEN = Deno.env.get("WHATSAPP_ACCESS_TOKEN") ?? "";
const WHATSAPP_PHONE_NUMBER_ID = Deno.env.get("WHATSAPP_PHONE_NUMBER_ID") ?? "";

// Twilio WhatsApp API secrets (alternative provider)
const TWILIO_ACCOUNT_SID = Deno.env.get("TWILIO_ACCOUNT_SID") ?? "";
const TWILIO_AUTH_TOKEN = Deno.env.get("TWILIO_AUTH_TOKEN") ?? "";
const TWILIO_WHATSAPP_FROM = Deno.env.get("TWILIO_WHATSAPP_FROM") ?? "";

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
  const trimmed = (raw || "").trim();
  const digits = trimmed.replace(/\D/g, "");
  if (!digits) return "";
  if (trimmed.startsWith("+")) return `+${digits}`;
  if (digits.length === 10) return `+91${digits}`;
  return `+${digits}`;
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

async function sendViaMetaCloudApi(toE164: string, bodyText: string) {
  const toDigits = toE164.replace(/^\+/, "");
  const endpoint = `https://graph.facebook.com/v20.0/${WHATSAPP_PHONE_NUMBER_ID}/messages`;
  const res = await fetch(endpoint, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${WHATSAPP_ACCESS_TOKEN}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      messaging_product: "whatsapp",
      recipient_type: "individual",
      to: toDigits,
      type: "text",
      text: {
        preview_url: false,
        body: bodyText,
      },
    }),
  });

  const data = await res.json();
  if (!res.ok) {
    throw new Error(data?.error?.message || `Meta WhatsApp API error (${res.status})`);
  }
  return {
    provider: "meta_whatsapp_cloud_api",
    message_id: data?.messages?.[0]?.id ?? null,
    raw: data,
  };
}

async function sendViaTwilio(toE164: string, bodyText: string) {
  const endpoint = `https://api.twilio.com/2010-04-01/Accounts/${TWILIO_ACCOUNT_SID}/Messages.json`;
  const fromWa = TWILIO_WHATSAPP_FROM.startsWith("whatsapp:")
    ? TWILIO_WHATSAPP_FROM
    : `whatsapp:${TWILIO_WHATSAPP_FROM}`;
  const toWa = `whatsapp:${toE164}`;

  const form = new URLSearchParams({
    From: fromWa,
    To: toWa,
    Body: bodyText,
  });

  const basicAuth = btoa(`${TWILIO_ACCOUNT_SID}:${TWILIO_AUTH_TOKEN}`);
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
    throw new Error(data?.message || `Twilio WhatsApp API error (${res.status})`);
  }
  return {
    provider: "twilio_whatsapp_api",
    message_id: data?.sid ?? null,
    raw: data,
  };
}

serve(async (req) => {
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

    if (WHATSAPP_ACCESS_TOKEN && WHATSAPP_PHONE_NUMBER_ID) {
      const result = await sendViaMetaCloudApi(toE164, messageText);
      return new Response(
        JSON.stringify({
          status: "sent",
          recipient: toE164,
          event: payload.event,
          ...result,
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 200 }
      );
    }

    if (TWILIO_ACCOUNT_SID && TWILIO_AUTH_TOKEN && TWILIO_WHATSAPP_FROM) {
      const result = await sendViaTwilio(toE164, messageText);
      return new Response(
        JSON.stringify({
          status: "sent",
          recipient: toE164,
          event: payload.event,
          ...result,
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 200 }
      );
    }

    return new Response(
      JSON.stringify({
        status: "not_configured",
        message:
          "WhatsApp API provider credentials are not configured in Supabase Edge Function Secrets.",
        required_secrets_either: [
          ["WHATSAPP_ACCESS_TOKEN", "WHATSAPP_PHONE_NUMBER_ID"],
          ["TWILIO_ACCOUNT_SID", "TWILIO_AUTH_TOKEN", "TWILIO_WHATSAPP_FROM"],
        ],
        prepared_recipient: toE164,
        prepared_message: messageText,
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 503 }
    );
  } catch (err: any) {
    return new Response(
      JSON.stringify({
        status: "error",
        message: err?.message || "Failed to send WhatsApp message.",
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 500 }
    );
  }
});
