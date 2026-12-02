import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface CampaignSummaryPayload {
  event: "campaign_created" | "campaign_completed";
  brand_email?: string;
  brand_name: string;
  campaign_name: string;
  event_type: string;
  venue: string;
  qr_code_token: string;
  influencer_name: string;
  influencer_phone?: string;
  influencer_email?: string;
  associated_phones?: string;
  start_date: string;
  end_date: string;
  campaigns_hosted?: number;
  successful_campaigns?: number;
  actual_checkins?: number;
  expected_guests?: number;
  turnaround_ratio_percent?: number;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const payload: CampaignSummaryPayload = await req.json();
    const isCompleted = payload.event === "campaign_completed";
    const recipient = isCompleted
      ? (payload.brand_email || "").trim()
      : (payload.influencer_email || payload.brand_email || "").trim();

    const actual = Number(payload.actual_checkins ?? 0);
    const expected = Math.max(1, Number(payload.expected_guests ?? 50));
    const turnaround = Number(
      payload.turnaround_ratio_percent ?? ((actual / expected) * 100)
    ).toFixed(1);
    const hosted = Number(payload.campaigns_hosted ?? 1);
    const successful = Number(payload.successful_campaigns ?? (actual > 0 ? 1 : 0));

    const subject = isCompleted
      ? `Campaign Summary: ${payload.campaign_name} (${actual} Guests • ${turnaround}% Turnaround)`
      : `Campaign Invitation & QR Pass: ${payload.campaign_name} with ${payload.brand_name}`;

    const htmlContent = isCompleted
      ? `
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background: #0B0B10; color: #F5F5F7; padding: 32px; border-radius: 16px; max-width: 600px; margin: 0 auto;">
          <div style="font-size: 11px; letter-spacing: 1.2px; color: #2997FF; text-transform: uppercase; font-weight: 700;">influencer.io • End-of-Campaign Report</div>
          <h2 style="margin: 10px 0 6px; color: #FFFFFF;">${payload.campaign_name} Completed</h2>
          <p style="color: #A1A1A6; font-size: 14px; margin-top: 0;">${payload.event_type} at ${payload.venue} • Creator: <strong>${payload.influencer_name}</strong></p>
          <div style="background: #14141D; border: 1px solid rgba(255,255,255,0.1); border-radius: 12px; padding: 20px; margin: 20px 0;">
            <p style="margin: 6px 0;"><strong>Campaigns Hosted (Brand Total):</strong> ${hosted}</p>
            <p style="margin: 6px 0;"><strong>Successful Campaigns:</strong> ${successful}</p>
            <p style="margin: 6px 0;"><strong>Actual Customers Attended (Verified QR):</strong> ${actual} / ${expected}</p>
            <p style="margin: 6px 0; color: #30D158;"><strong>Influencer Turnaround Ratio (${payload.influencer_name}):</strong> ${turnaround}%</p>
            <p style="margin: 6px 0; color: #8E8E93; font-size: 12px;">Common QR Code: ${payload.qr_code_token}</p>
          </div>
          <p style="color: #8E8E93; font-size: 12px;">Campaign Window: ${payload.start_date} to ${payload.end_date}</p>
        </div>
      `
      : `
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background: #0B0B10; color: #F5F5F7; padding: 32px; border-radius: 16px; max-width: 600px; margin: 0 auto;">
          <div style="font-size: 11px; letter-spacing: 1.2px; color: #E5C07B; text-transform: uppercase; font-weight: 700;">influencer.io • Brand Campaign Handoff</div>
          <h2 style="margin: 10px 0 6px; color: #FFFFFF;">${payload.brand_name} invited you to ${payload.campaign_name}</h2>
          <p style="color: #A1A1A6; font-size: 14px;">Event Type: <strong>${payload.event_type}</strong> • Venue: <strong>${payload.venue}</strong></p>
          <div style="background: #14141D; border: 1px solid rgba(229,192,123,0.35); border-radius: 12px; padding: 20px; margin: 20px 0;">
            <p style="margin: 6px 0;"><strong>Common Event QR Token:</strong> <code style="color: #30D158;">${payload.qr_code_token}</code></p>
            <p style="margin: 6px 0;"><strong>Schedule:</strong> ${payload.start_date} → ${payload.end_date}</p>
            <p style="margin: 6px 0;"><strong>Associated Phones:</strong> ${payload.associated_phones || "Provided by Brand"}</p>
            <p style="margin: 10px 0 0; font-size: 13px; color: #A1A1A6;">Please collect/share this common QR code with your attending followers. The brand will verify matching customer QR codes at event check-in.</p>
          </div>
        </div>
      `;

    const resendKey = (Deno.env.get("RESEND_API_KEY") ?? "").trim();
    if (!resendKey || !recipient) {
      return new Response(
        JSON.stringify({
          status: "not_configured",
          message: !resendKey
            ? "RESEND_API_KEY is not configured in Supabase Edge Function secrets."
            : "Recipient email not provided.",
          subject,
          recipient,
          turnaround_ratio_percent: Number(turnaround),
          actual_checkins: actual,
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 503 }
      );
    }

    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${resendKey}`,
      },
      body: JSON.stringify({
        from: "notifications@influencer.io",
        to: [recipient],
        subject,
        html: htmlContent,
      }),
    });

    const data = await res.json();
    if (!res.ok) {
      return new Response(
        JSON.stringify({ status: "error", message: data?.message ?? "Email send failed", raw: data }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: res.status }
      );
    }

    return new Response(
      JSON.stringify({
        status: "sent",
        subject,
        recipient,
        resend: data,
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 200 }
    );
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Failed to dispatch campaign summary";
    return new Response(
      JSON.stringify({ status: "error", message }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 500 }
    );
  }
});
