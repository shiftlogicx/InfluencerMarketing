import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, prefer",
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

interface MetaTemplateComponent {
  type: "body" | "button";
  sub_type?: "url";
  index?: string;
  parameters: Array<{ type: "text"; text: string }>;
}

interface ResolvedTemplate {
  name: string;
  languageCode: string;
  components: MetaTemplateComponent[];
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

function getPortalUrl(): string {
  const configured = (Deno.env.get("APP_PORTAL_URL") ?? "").trim();
  return configured || "https://creatorpulse-app.web.app";
}

function sanitizeParam(value: string, fallback: string, maxLen = 220): string {
  const clean = (value || "").replace(/[\r\n\t]+/g, " ").replace(/\s{2,}/g, " ").trim();
  return (clean || fallback).slice(0, maxLen);
}

function buildMessageBody(payload: WhatsAppPayload): string {
  const portalUrl = getPortalUrl();
  const creatorName = sanitizeParam(payload.recipient_name || "", "Creator", 60);
  if (payload.event === "otp") {
    const code = (payload.otp_code || "").trim() || "000000";
    return `Hello ${creatorName}, your influencer.io signup verification code is ${code}. Valid for 10 minutes. Never share this code with anyone.`;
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
      const brandPhone = (payload.brand_phone || "").trim() || "Direct chat incoming";
      const budgetNote = (payload.brand_budget || "").trim() ? ` • Rate: ₹${payload.brand_budget}` : "";
      const extraNote = (payload.inquiry_note || "").trim() ? ` Note: "${payload.inquiry_note!.trim()}".` : "";
      return `Hello ${creatorName}, you have a new inquiry on influencer.io${refTag} from ${brandName}${contactPerson} (${location}) for a ${offerType} campaign${reelNote}${budgetNote}.${extraNote} Contact: ${brandPhone}. Open the influencer.io app or log in at ${portalUrl} to see who contacted you in your feed.`;
    }

    return `Hello ${creatorName}, a verified ${payload.brand_category || "local"} brand in ${location} just sent you a ${offerType} inquiry on influencer.io${refTag}${reelNote}! Open the influencer.io app or log in at ${portalUrl} (Gold/Burgundy reveals full brand name & phone).`;
  }

  if (payload.event === "welcome") {
    const name = (payload.recipient_name || "").trim() || "there";
    if (payload.role === "brand") {
      const biz = (payload.business_name || "").trim();
      const bizNote = biz ? ` for ${biz}` : "";
      return `Hello ${name}, welcome to influencer.io! Your brand account${bizNote} is now active on the influencer.io app & web portal (${portalUrl}). Discover verified regional creators and send direct inquiries cleanly.`;
    }
    const tier = (payload.influencer_tier || "gold").toUpperCase();
    return `Hello ${name}, welcome to influencer.io! You have successfully signed up as a Creator (${tier} tier). Open the influencer.io app or log in at ${portalUrl} to manage your media kit and view brand inquiries.`;
  }

  // Profile View alert with Gold / Burgundy vs Lower Tier visibility
  const tier = (payload.influencer_tier || "free").toLowerCase();
  const isHigherTier = tier === "gold" || tier === "burgundy";
  const location = payload.brand_location || "your region";

  if (isHigherTier) {
    const brandName = payload.brand_name || "A verified brand";
    const contactPerson = payload.brand_person ? ` (${payload.brand_person})` : "";
    const brandPhone = (payload.brand_phone || "").trim() || "Check dashboard";
    const category = payload.brand_category || "upcoming collaborations";
    return `Hello ${creatorName}, ${brandName}${contactPerson} from ${location} viewed your influencer.io profile (${tier.toUpperCase()} Alert) for ${category}! Direct Contact: ${brandPhone}. Open the influencer.io app or log in at ${portalUrl} to see your feed.`;
  }

  return `Hello ${creatorName}, someone from ${location} just viewed your creator profile on influencer.io! Open the influencer.io app or log in at ${portalUrl} to view your leads (Gold/Burgundy reveals brand contact details).`;
}

function resolveTemplateConfig(payload: WhatsAppPayload, forceLegacyV1 = false): ResolvedTemplate {
  const languageCode = (Deno.env.get("WHATSAPP_TEMPLATE_LANG") ?? "").trim() || "en_US";
  const noParams = (Deno.env.get("WHATSAPP_TEMPLATE_NO_PARAMS") ?? "").trim().toLowerCase() === "true";
  const portalUrl = getPortalUrl();

  const tier = (payload.influencer_tier || "free").toLowerCase();
  const isHigherTier = tier === "gold" || tier === "burgundy";

  if (payload.event === "otp") {
    const otpTemplate = (Deno.env.get("WHATSAPP_OTP_TEMPLATE") ?? "").trim();
    if (!otpTemplate) {
      throw new Error(
        "WHATSAPP_OTP_TEMPLATE secret is required to send OTPs outside the 24h Meta session window."
      );
    }
    const code = sanitizeParam(payload.otp_code || "", "000000");
    const components: MetaTemplateComponent[] = noParams
      ? []
      : [{ type: "body", parameters: [{ type: "text", text: code }] }];

    const useAuthButton =
      (Deno.env.get("WHATSAPP_OTP_AUTH_BUTTON") ?? "").trim().toLowerCase() === "true";
    if (!noParams && useAuthButton) {
      components.push({
        type: "button",
        sub_type: "url",
        index: "0",
        parameters: [{ type: "text", text: code }],
      });
    }

    return { name: otpTemplate, languageCode, components };
  }

  if (payload.event === "direct_inquiry") {
    const configuredInquiry = (Deno.env.get("WHATSAPP_INQUIRY_TEMPLATE") ?? "").trim();
    const configuredView = (Deno.env.get("WHATSAPP_VIEW_TEMPLATE") ?? "").trim();
    const rawName = configuredInquiry || configuredView || "hello_world";
    const name = forceLegacyV1 && rawName.endsWith("_v2") ? rawName.replace(/_v2$/, "") : rawName;
    if (name === "hello_world" || noParams) {
      return { name, languageCode, components: [] };
    }

    const creatorName = sanitizeParam(payload.recipient_name || "", "Creator", 60);
    const usingInquiryTemplate = Boolean(configuredInquiry);
    if (usingInquiryTemplate) {
      const brandLabel = isHigherTier
        ? sanitizeParam(payload.brand_name || "", "A verified brand")
        : sanitizeParam(`A verified ${payload.brand_category || "local"} brand`, "A verified brand");
      const rawOffer = (payload.offer_type || "").trim() || "Paid Reel";
      const rawReel = (payload.reel_title || "").trim();
      const rawBudget = (payload.brand_budget || "").trim();
      const offerSummary = [
        rawOffer,
        ...(rawReel ? [`(${rawReel})`] : []),
        ...(rawBudget ? [`• ₹${rawBudget}`] : []),
      ].join(" ");
      const offerLabel = sanitizeParam(offerSummary, "Paid Reel");
      const refLabel = sanitizeParam(payload.deal_ref || "", "Direct");
      const rawPhone = (payload.brand_phone || "").trim();
      const rawNote = (payload.inquiry_note || "").trim();
      const noteSnippet = rawNote ? ` | Brief: "${rawNote}"` : "";

      if (name === "influencer_direct_inquiry_v2") {
        const contactLabel = isHigherTier
          ? sanitizeParam(
              rawPhone
                ? `${rawPhone}${noteSnippet} — Open influencer.io app or log in at ${portalUrl}`
                : `Open the influencer.io app or log in at ${portalUrl}${noteSnippet}`,
              portalUrl,
              320
            )
          : sanitizeParam(
              `${rawNote ? `Brief: "${rawNote}" — ` : ""}Open the influencer.io app or log in at ${portalUrl} (Gold/Burgundy reveals phone)`,
              portalUrl,
              320
            );
        return {
          name,
          languageCode,
          components: [
            {
              type: "body",
              parameters: [
                { type: "text", text: creatorName },
                { type: "text", text: brandLabel },
                { type: "text", text: offerLabel },
                { type: "text", text: refLabel },
                { type: "text", text: contactLabel },
              ],
            },
          ],
        };
      }

      const contactLabel = isHigherTier
        ? sanitizeParam(
            rawPhone
              ? `Hello ${creatorName}, ${rawPhone}${noteSnippet} — Open influencer.io app or log in at ${portalUrl} to view in your feed`
              : `Hello ${creatorName}, open the influencer.io app or log in at ${portalUrl}${noteSnippet} to view who contacted you`,
            portalUrl,
            320
          )
        : sanitizeParam(
            `Hello ${creatorName}, ${rawNote ? `Brief: "${rawNote}" — ` : ""}open the influencer.io app or log in at ${portalUrl} to see who contacted you (Gold/Burgundy reveals phone)`,
            portalUrl,
            320
          );
      return {
        name,
        languageCode,
        components: [
          {
            type: "body",
            parameters: [
              { type: "text", text: brandLabel },
              { type: "text", text: offerLabel },
              { type: "text", text: refLabel },
              { type: "text", text: contactLabel },
            ],
          },
        ],
      };
    }

    // Fallback when only WHATSAPP_VIEW_TEMPLATE is configured
    const brandLabel = isHigherTier
      ? sanitizeParam(payload.brand_name || "", "A verified brand")
      : "A verified local brand";
    const locLabel = sanitizeParam(payload.brand_location || "", "your region");
    const rawPhone = (payload.brand_phone || "").trim();
    const contactLabel = isHigherTier
      ? sanitizeParam(
          rawPhone
            ? `Hello ${creatorName}, ${rawPhone} (Open influencer.io app or ${portalUrl})`
            : `Hello ${creatorName}, open influencer.io app or ${portalUrl}`,
          portalUrl
        )
      : sanitizeParam(`Hello ${creatorName}, open influencer.io app or ${portalUrl} (Upgrade to reveal)`, portalUrl);
    return {
      name,
      languageCode,
      components: [
        {
          type: "body",
          parameters: [
            { type: "text", text: brandLabel },
            { type: "text", text: locLabel },
            { type: "text", text: contactLabel },
          ],
        },
      ],
    };
  }

  if (payload.event === "welcome") {
    const name = (Deno.env.get("WHATSAPP_WELCOME_TEMPLATE") ?? "").trim() || "hello_world";
    if (name === "hello_world" || noParams) {
      return { name, languageCode, components: [] };
    }
    const recipient = sanitizeParam(payload.recipient_name || "", "there");
    const roleSummary =
      payload.role === "brand"
        ? sanitizeParam(
            (payload.business_name || "").trim()
              ? `Brand account (${payload.business_name!.trim()})`
              : "Brand account",
            "Brand account"
          )
        : sanitizeParam(`Creator (${(payload.influencer_tier || "gold").toUpperCase()} tier)`, "Creator");

    return {
      name,
      languageCode,
      components: [
        {
          type: "body",
          parameters: [
            { type: "text", text: recipient },
            { type: "text", text: roleSummary },
          ],
        },
      ],
    };
  }

  // profile_view
  const rawViewName = (Deno.env.get("WHATSAPP_VIEW_TEMPLATE") ?? "").trim() || "hello_world";
  const name = forceLegacyV1 && rawViewName.endsWith("_v2") ? rawViewName.replace(/_v2$/, "") : rawViewName;
  if (name === "hello_world" || noParams) {
    return { name, languageCode, components: [] };
  }
  const creatorName = sanitizeParam(payload.recipient_name || "", "Creator", 60);
  const brandLabel = isHigherTier
    ? sanitizeParam(payload.brand_name || "", "A verified brand")
    : "A verified local brand";
  const locLabel = sanitizeParam(payload.brand_location || "", "your region");
  const rawPhone = (payload.brand_phone || "").trim();

  if (name === "influencer_profile_view_v2") {
    const contactLabel = isHigherTier
      ? sanitizeParam(
          rawPhone
            ? `${rawPhone} (Open influencer.io app or ${portalUrl})`
            : `Open influencer.io app or ${portalUrl}`,
          portalUrl
        )
      : sanitizeParam(
          `Open the influencer.io app or log in at ${portalUrl} (Upgrade to reveal)`,
          portalUrl
        );
    return {
      name,
      languageCode,
      components: [
        {
          type: "body",
          parameters: [
            { type: "text", text: creatorName },
            { type: "text", text: brandLabel },
            { type: "text", text: locLabel },
            { type: "text", text: contactLabel },
          ],
        },
      ],
    };
  }

  const contactLabel = isHigherTier
    ? sanitizeParam(
        rawPhone
          ? `Hello ${creatorName}, ${rawPhone} (Open influencer.io app or ${portalUrl})`
          : `Hello ${creatorName}, open influencer.io app or ${portalUrl}`,
        portalUrl
      )
    : sanitizeParam(
        `Hello ${creatorName}, open the influencer.io app or log in at ${portalUrl} (Upgrade to reveal)`,
        portalUrl
      );

  return {
    name,
    languageCode,
    components: [
      {
        type: "body",
        parameters: [
          { type: "text", text: brandLabel },
          { type: "text", text: locLabel },
          { type: "text", text: contactLabel },
        ],
      },
    ],
  };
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
  const forceTemplate =
    (Deno.env.get("WHATSAPP_FORCE_TEMPLATE") ?? "").trim().toLowerCase() === "true";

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

  const sendTemplate = async (
    forceLegacyV1 = false
  ): Promise<{
    provider: string;
    message_id: unknown;
    delivery_mode: string;
    raw_status: number;
  }> => {
    const tpl = resolveTemplateConfig(payload, forceLegacyV1);
    const templateBody: Record<string, unknown> = {
      name: tpl.name,
      language: { code: tpl.languageCode },
    };
    if (tpl.components.length > 0) {
      templateBody.components = tpl.components;
    }

    const templateAttempt = await postMeta({
      messaging_product: "whatsapp",
      to: metaTo,
      type: "template",
      template: templateBody,
    });

    if (templateAttempt.ok) {
      const messages = Array.isArray(templateAttempt.data.messages)
        ? (templateAttempt.data.messages as Array<Record<string, unknown>>)
        : [];
      return {
        provider: "meta_whatsapp_cloud",
        message_id: messages[0]?.id ?? null,
        delivery_mode: `template:${tpl.name}`,
        raw_status: templateAttempt.status,
      };
    }

    // If a v2 personalized template is still PENDING approval in Meta, fall back cleanly to v1
    if (!forceLegacyV1 && tpl.name.endsWith("_v2")) {
      const metaTplErr = (templateAttempt.data.error ?? {}) as Record<string, unknown>;
      const code = Number(metaTplErr.code ?? 0);
      if (code === 132001 || code === 132015 || templateAttempt.status === 404) {
        return await sendTemplate(true);
      }
    }

    throw new Error(
      `Meta WhatsApp Cloud API error (${templateAttempt.status}): ${templateAttempt.text}`
    );
  };

  if (forceTemplate) {
    return await sendTemplate();
  }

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
    return await sendTemplate();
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
