import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const RESEND_API_KEY = Deno.env.get("RESEND_API_KEY") ?? "";
const SENDER_EMAIL = "notifications@influencer.io";

interface NotificationPayload {
  influencer_id: string;
  influencer_email: string;
  influencer_tier: "free" | "gold" | "burgundy";
  brand_id: string;
  brand_name: string;
  brand_phone?: string;
  brand_email: string;
  brand_category: string;
  brand_location: string;
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  try {
    const payload: NotificationPayload = await req.json();

    let subject = "";
    let htmlContent = "";

    // If Influencer is on Free / Lower Tier:
    // Subject: "Someone viewed your profile!"
    // Body instructs user to purchase higher-tier Gold or Burgundy membership.
    if (payload.influencer_tier === "free") {
      subject = "Someone viewed your profile on influencer.io!";
      htmlContent = `
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #070709; color: #F5F5F7; padding: 40px; border-radius: 16px; max-width: 580px; margin: 0 auto; border: 1px solid rgba(255,255,255,0.1);">
          <div style="font-size: 11px; letter-spacing: 1px; color: #86868B; text-transform: uppercase; font-weight: 700; margin-bottom: 12px;">influencer.io Lead Engine</div>
          <h2 style="font-size: 24px; font-weight: 700; color: #FFFFFF; margin-top: 0;">Someone viewed your profile!</h2>
          <p style="font-size: 15px; line-height: 1.6; color: #86868B;">
            A brand looking for <strong>${payload.brand_category}</strong> in <strong>${payload.brand_location}</strong> viewed your profile.
          </p>
          <div style="margin: 28px 0; padding: 20px; background-color: #101014; border-radius: 12px; border: 1px solid rgba(229,192,123,0.3);">
            <div style="font-size: 13px; color: #E5C07B; font-weight: 600;">Purchase Gold or Burgundy Membership</div>
            <div style="font-size: 12px; color: #86868B; margin-top: 4px;">Upgrade to our higher-tier membership to see who viewed your profile and access their business name & contact number.</div>
          </div>
          <a href="https://creatorpulse-app.web.app" style="display: inline-block; background-color: #E5C07B; color: #000000; font-weight: 700; padding: 12px 24px; border-radius: 8px; text-decoration: none; font-size: 14px;">Upgrade Membership</a>
        </div>
      `;
    } else {
      // Gold or Burgundy Tier: reveals business name, contact number, and email directly.
      const brandPhone = payload.brand_phone || "Available on dashboard";
      subject = `${payload.brand_name} viewed your profile on influencer.io!`;
      htmlContent = `
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #070709; color: #F5F5F7; padding: 40px; border-radius: 16px; max-width: 580px; margin: 0 auto; border: 1px solid rgba(255,255,255,0.1);">
          <div style="font-size: 11px; letter-spacing: 1px; color: #30D158; text-transform: uppercase; font-weight: 700; margin-bottom: 12px;">Verified Brand Interest (${payload.influencer_tier.toUpperCase()})</div>
          <h2 style="font-size: 24px; font-weight: 700; color: #FFFFFF; margin-top: 0;">${payload.brand_name} viewed your profile!</h2>
          <p style="font-size: 15px; line-height: 1.6; color: #86868B;">
            <strong>${payload.brand_name}</strong> (${payload.brand_location}) inspected your portfolio for upcoming <strong>${payload.brand_category}</strong> campaigns.
          </p>
          <div style="margin: 24px 0; padding: 20px; background-color: #101014; border-radius: 12px; border: 1px solid rgba(41,151,255,0.3);">
            <div style="font-size: 13px; color: #FFFFFF; font-weight: 600;">Brand Contact Coordinates:</div>
            <div style="font-size: 13px; color: #30D158; margin-top: 6px;">Phone / WhatsApp: ${brandPhone}</div>
            <div style="font-size: 13px; color: #2997FF; margin-top: 4px;">Email: <a href="mailto:${payload.brand_email}" style="color: #2997FF;">${payload.brand_email}</a></div>
            <div style="font-size: 12px; color: #86868B; margin-top: 4px;">Location: ${payload.brand_location}</div>
          </div>
          <a href="https://creatorpulse-app.web.app" style="display: inline-block; background-color: #2997FF; color: #FFFFFF; font-weight: 700; padding: 12px 24px; border-radius: 8px; text-decoration: none; font-size: 14px;">Open influencer.io</a>
        </div>
      `;
    }

    if (!RESEND_API_KEY) {
      return new Response(
        JSON.stringify({
          status: "not_configured",
          message: "RESEND_API_KEY is not configured in Supabase Edge Function Secrets.",
          subject,
          recipient: payload.influencer_email,
        }),
        { headers: { "Content-Type": "application/json" }, status: 503 }
      );
    }

    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${RESEND_API_KEY}`,
      },
      body: JSON.stringify({
        from: SENDER_EMAIL,
        to: [payload.influencer_email],
        subject: subject,
        html: htmlContent,
      }),
    });
    const resendResponse = await res.json();

    return new Response(
      JSON.stringify({
        status: "success",
        subject,
        recipient: payload.influencer_email,
        resend: resendResponse,
      }),
      {
        headers: { "Content-Type": "application/json" },
        status: 200,
      }
    );
  } catch (err: any) {
    return new Response(
      JSON.stringify({ status: "error", message: err.message }),
      {
        headers: { "Content-Type": "application/json" },
        status: 500,
      }
    );
  }
});
