import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, prefer",
};

interface UnlockPayload {
  mode?: "brand_unlock" | "creator_self" | "campaign_alert";
  influencer_id?: string;
  email?: string;
  deal_ref?: string;
  offer_type?: string;
  reel_title?: string;
  inquiry_note?: string;
  brand_name?: string;
  brand_person?: string;
  brand_email?: string;
  brand_phone?: string;
  brand_location?: string;
  brand_category?: string;
  brand_budget?: string;
}

const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = (Deno.env.get("SUPABASE_URL") ?? "").replace(/\/$/, "");
    const serviceRoleKey = (Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "").trim();

    if (!supabaseUrl || !serviceRoleKey) {
      return jsonResponse(
        { ok: false, status: "misconfigured", message: "Missing Supabase service role environment." },
        500
      );
    }

    const dbHeaders = {
      apikey: serviceRoleKey,
      Authorization: `Bearer ${serviceRoleKey}`,
      "Content-Type": "application/json",
    };

    const payload: UnlockPayload = await req.json();
    const mode = payload.mode ?? "brand_unlock";

    // Mode 1: Hydrate a signed-in creator's own full contact info for editing/onboarding
    if (mode === "creator_self") {
      const cleanEmail = (payload.email ?? "").trim().toLowerCase();
      if (!cleanEmail || !cleanEmail.includes("@")) {
        return jsonResponse({ ok: false, status: "error", message: "Valid creator email is required." }, 400);
      }

      const res = await fetch(
        `${supabaseUrl}/rest/v1/users_influencer?email_work=eq.${encodeURIComponent(cleanEmail)}&select=*&limit=1`,
        { headers: dbHeaders }
      );
      if (!res.ok) {
        return jsonResponse({ ok: false, status: "db_error", message: await res.text() }, 502);
      }
      const rows = (await res.json()) as Array<Record<string, unknown>>;
      if (!rows.length) {
        return jsonResponse({ ok: false, status: "not_found" }, 404);
      }
      return jsonResponse({ ok: true, status: "found", influencer: rows[0] });
    }

    // Mode 2 & 3: Brand inquiry unlock OR campaign QR invite alert with server-side PII protection
    const influencerId = (payload.influencer_id ?? "").trim();
    if (!influencerId) {
      return jsonResponse({ ok: false, status: "error", message: "influencer_id is required." }, 400);
    }
    if (!UUID_REGEX.test(influencerId)) {
      return jsonResponse(
        { ok: false, status: "not_found", message: "Creator record not stored remotely for non-UUID ID." },
        404
      );
    }

    const infRes = await fetch(
      `${supabaseUrl}/rest/v1/users_influencer?id=eq.${encodeURIComponent(
        influencerId
      )}&select=id,name,category,price_per_reel,contact_primary,contact_secondary,email_personal,email_work,membership_tier,social_links&limit=1`,
      { headers: dbHeaders }
    );

    if (!infRes.ok) {
      return jsonResponse({ ok: false, status: "db_error", message: await infRes.text() }, 502);
    }

    const rows = (await infRes.json()) as Array<Record<string, unknown>>;
    if (!rows.length) {
      return jsonResponse({ ok: false, status: "not_found", message: "Creator not found." }, 404);
    }

    const creator = rows[0];
    const socialLinks =
      creator.social_links && typeof creator.social_links === "object"
        ? (creator.social_links as Record<string, unknown>)
        : {};
    const phonePrivate = String(socialLinks.phone_private ?? "false").toLowerCase() === "true";

    const creatorPhone = String(creator.contact_primary ?? "").trim();
    const creatorSecondary = String(creator.contact_secondary ?? "").trim();
    const creatorPersonalEmail = String(creator.email_personal ?? "").trim();
    const creatorWorkEmail = String(creator.email_work ?? "").trim();
    const offerType = (payload.offer_type ?? "Paid Reel").trim();
    const dealRef = (payload.deal_ref ?? "").trim();

    if (mode === "campaign_alert") {
      if (!creatorPhone) {
        return jsonResponse({ ok: true, status: "skipped_no_phone", whatsapp_alert_sent: false });
      }
      const waRes = await fetch(`${supabaseUrl}/functions/v1/send-whatsapp`, {
        method: "POST",
        headers: dbHeaders,
        body: JSON.stringify({
          event: "profile_view",
          recipient_phone: creatorPhone,
          recipient_name: String(creator.name ?? ""),
          influencer_tier: String(creator.membership_tier ?? "free").toLowerCase(),
          brand_name: payload.brand_name ?? "Verified Brand Partner",
          brand_person: payload.brand_person ?? "",
          brand_phone: payload.brand_phone ?? "",
          brand_location: payload.brand_location ?? "India",
          brand_category: payload.brand_category ?? String(creator.category ?? "Campaign"),
        }),
      });
      const waBody = (await waRes.json().catch(() => ({}))) as Record<string, unknown>;
      const waStatus = String(waBody.status ?? (waRes.ok ? "sent" : "error"));
      return jsonResponse({
        ok: true,
        status: waStatus,
        whatsapp_alert_sent: waRes.ok && waStatus === "sent",
      });
    }

    // Persist profile view log server-side
    await fetch(`${supabaseUrl}/rest/v1/profile_views`, {
      method: "POST",
      headers: dbHeaders,
      body: JSON.stringify({
        influencer_id: influencerId,
        brand_name: (payload.brand_name ?? "Verified Brand Partner").trim(),
        brand_email: (payload.brand_email ?? "brand.connect@pulse.in").trim(),
        brand_category: dealRef ? `${offerType} • Ref #${dealRef}` : offerType,
        brand_location: (payload.brand_location ?? "India").trim(),
        created_at: new Date().toISOString(),
        notified_via_email: true,
      }),
    }).catch(() => {});

    // Ping creator privately via send-whatsapp even when their number is kept private from brands
    let whatsappStatus = "skipped_no_phone";
    let whatsappSent = false;
    let whatsappError: string | null = null;

    if (creatorPhone) {
      try {
        const waRes = await fetch(`${supabaseUrl}/functions/v1/send-whatsapp`, {
          method: "POST",
          headers: dbHeaders,
          body: JSON.stringify({
            event: "direct_inquiry",
            recipient_phone: creatorPhone,
            recipient_name: String(creator.name ?? ""),
            influencer_tier: String(creator.membership_tier ?? "free").toLowerCase(),
            deal_ref: dealRef,
            offer_type: offerType,
            brand_name: payload.brand_name ?? "Verified Brand Partner",
            brand_person: payload.brand_person ?? "",
            brand_phone: payload.brand_phone ?? "",
            brand_location: payload.brand_location ?? "India",
            brand_category: payload.brand_category ?? String(creator.category ?? "Creator"),
            brand_budget:
              (payload.brand_budget ?? "").trim() ||
              String(creator.price_per_reel ?? ""),
            reel_title: payload.reel_title ?? "",
            inquiry_note: payload.inquiry_note ?? "",
          }),
        });
        const waBody = (await waRes.json().catch(() => ({}))) as Record<string, unknown>;
        whatsappStatus = String(waBody.status ?? (waRes.ok ? "sent" : "error"));
        whatsappSent = waRes.ok && whatsappStatus === "sent";
        if (!whatsappSent) {
          whatsappError = String(waBody.message ?? `WhatsApp dispatch status: ${whatsappStatus}`);
        }
      } catch (e: unknown) {
        whatsappStatus = "network_error";
        whatsappError = e instanceof Error ? e.message : "Network error reaching send-whatsapp.";
      }
    } else {
      whatsappError = "Creator has no WhatsApp number listed.";
    }

    return jsonResponse({
      ok: true,
      status: "unlocked",
      deal_ref: dealRef,
      phone_private: phonePrivate,
      contact_revealed: !phonePrivate,
      contact_primary: phonePrivate ? "" : creatorPhone,
      contact_secondary: phonePrivate ? "" : creatorSecondary,
      email_personal: phonePrivate ? "" : creatorPersonalEmail,
      email_work: creatorWorkEmail,
      whatsapp_alert_sent: whatsappSent,
      whatsapp_status: whatsappStatus,
      ...(whatsappError ? { whatsapp_error: whatsappError } : {}),
    });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Failed to unlock inquiry.";
    return jsonResponse({ ok: false, status: "error", message }, 500);
  }
});
