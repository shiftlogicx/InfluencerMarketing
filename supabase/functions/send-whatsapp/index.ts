import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface WhatsAppPayload {
  event: "welcome" | "profile_view" | "direct_inquiry" | "otp";
  recipient_phone: string;
  recipient_name?: string;
  otp_code?: string;
  deal_ref?: string;
  offer_type?: string;
  reel_title?: string;
  brand_budget?: string;
  inquiry_note?: string;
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
  if (payload.event === "otp") {
    const code = (payload.otp_code || "").trim() || "000000";
    return `Your influencer.io signup verification code is ${code}. Valid for 10 minutes. Never share this code with anyone.`;
  }

  if (payload.event === "direct_inquiry") {
    const tier = (payload.influencer_tier || "free").toLowerCase();
    const isHigherTier = tier === "gold" || tier === "burgundy";
    const refTag = payload.deal_ref ? ` (Ref #${payload.deal_ref})` : "";
    const offerType = (payload.offer_type || "Paid Reel").trim();
    const location = payload.brand_location || "your region";
    const reelNote = (payload.reel_title || "").trim() ? ` after watching "${payload.reel_title!.trim()}"` : "";

    if (isHigherTier) {
      const brandName = payload.brand_name || "A verified brand";
      const contactPerson = payload.brand_person ? ` (${payload.brand_person})` : "";
      const brandPhone = payload.brand_phone || "Direct chat incoming";
      const budgetNote = (payload.brand_budget || "").trim() ? ` • Rate: ₹${payload.brand_budget}` : "";
      const extraNote = (payload.inquiry_note || "").trim() ? ` Note: "${payload.inquiry_note!.trim()}".` : "";
      return `New Collaboration Lead via influencer.io${refTag}! ${brandName}${contactPerson} from ${location} sent a ${offerType} inquiry${reelNote}${budgetNote}.${extraNote} Expect their WhatsApp/DM from ${brandPhone} shortly!`;
    }

    return `influencer.io Alert${refTag}: A verified ${payload.brand_category || "local"} brand in ${location} just sent you a ${offerType} inquiry${reelNote}! Upgrade to Gold or Burgundy on influencer.io to reveal their brand name & direct WhatsApp number.`;
  }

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

async function sendViaMeta(
  accessToken: string,
  phoneNumberId: string,
  toE164: string,
  bodyText: string,
  payload: WhatsAppPayload
) {
  const endpoint = `https://graph.facebook.com/v21.0/${phoneNumberId}/messages`;
  const metaTo = toE164.replace(/\D/g, "");

  const postMeta = async (requestBody: Record<string, unknown>) => {
    const res = await fetch(endpoint, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(requestBody),
    });
    const text = await res.text();
    let parsed: Record<string, unknown> = {};
    try {
      parsed = JSON.parse(text);
    } catch {
      parsed = { raw: text };
    }
    return { ok: res.ok, status: res.status, data: parsed, text };
  };

  // Primary attempt: real WhatsApp text message (works inside 24h customer-care window or active test sessions)
  const textAttempt = await postMeta({
    messaging_product: "whatsapp",
    recipient_type: "individual",
    to: metaTo,
    type: "text",
    text: {
      preview_url: false,
      body: bodyText,
    },
  });

  if (textAttempt.ok) {
    const messages = Array.isArray(textAttempt.data.messages)
      ? (textAttempt.data.messages as Array<Record<string, unknown>>)
      : [];
    return {
      provider: "meta_whatsapp_cloud",
      message_id: messages[0]?.id ?? null,
      delivery_mode: "text",
      raw_status: textAttempt.status,
    };
  }

  // Extract Meta error code (131047 = outside 24h customer service window; requires template message)
  const metaError = (textAttempt.data.error ?? {}) as Record<string, unknown>;
  const errorCode = Number(metaError.code ?? 0);

  if (errorCode === 131047) {
    const isWelcome = payload.event === "welcome";
    const configuredTemplate = isWelcome
      ? Deno.env.get("WHATSAPP_WELCOME_TEMPLATE")
      : Deno.env.get("WHATSAPP_VIEW_TEMPLATE");
    const templateName = (configuredTemplate ?? "").trim() || "hello_world";
    const templateLang = (Deno.env.get("WHATSAPP_TEMPLATE_LANG") ?? "").trim() || "en_US";

    const templateAttempt = await postMeta({
      messaging_product: "whatsapp",
      to: metaTo,
      type: "template",
      template: {
        name: templateName,
        language: { code: templateLang },
      },
    });

    if (templateAttempt.ok) {
      const messages = Array.isArray(templateAttempt.data.messages)
        ? (templateAttempt.data.messages as Array<Record<string, unknown>>)
        : [];
      return {
        provider: "meta_whatsapp_cloud",
        message_id: messages[0]?.id ?? null,
        delivery_mode: `template:${templateName}`,
        raw_status: templateAttempt.status,
      };
    }

    throw new Error(
      `Meta WhatsApp Cloud API error (${templateAttempt.status}): ${templateAttempt.text}`
    );
  }

  throw new Error(`Meta WhatsApp Cloud API error (${textAttempt.status}): ${textAttempt.text}`);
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

    // Primary: Meta WhatsApp Business Cloud API
    const metaAccessToken = (Deno.env.get("WHATSAPP_ACCESS_TOKEN") ?? "").trim();
    const metaPhoneNumberId = (Deno.env.get("WHATSAPP_PHONE_NUMBER_ID") ?? "").trim();

    if (metaAccessToken && metaPhoneNumberId) {
      const result = await sendViaMeta(
        metaAccessToken,
        metaPhoneNumberId,
        toE164,
        messageText,
        payload
      );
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

    // Optional fallback: Twilio WhatsApp API if Twilio secrets were previously configured
    const twilioSid = (Deno.env.get("TWILIO_ACCOUNT_SID") ?? "").trim();
    const twilioToken = (Deno.env.get("TWILIO_AUTH_TOKEN") ?? "").trim();
    const twilioFrom = (Deno.env.get("TWILIO_WHATSAPP_FROM") ?? "").trim();

    if (twilioSid && twilioToken && twilioFrom) {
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
    }

    const missingMeta = [
      !metaAccessToken ? "WHATSAPP_ACCESS_TOKEN" : null,
      !metaPhoneNumberId ? "WHATSAPP_PHONE_NUMBER_ID" : null,
    ].filter(Boolean);

    return new Response(
      JSON.stringify({
        status: "not_configured",
        provider: "meta_whatsapp_cloud",
        message: `Missing Meta WhatsApp Cloud API secrets: ${missingMeta.join(", ")}`,
        missing_secrets: missingMeta,
        prepared_recipient: toE164,
        prepared_message: messageText,
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 503 }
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
