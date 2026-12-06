import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const META_APP_ID = Deno.env.get("META_APP_ID") ?? "";
const META_APP_SECRET = Deno.env.get("META_APP_SECRET") ?? "";
const LINKEDIN_CLIENT_ID = Deno.env.get("LINKEDIN_CLIENT_ID") ?? "";
const LINKEDIN_CLIENT_SECRET = Deno.env.get("LINKEDIN_CLIENT_SECRET") ?? "";

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

type SupportedPlatform = "instagram" | "youtube" | "facebook" | "linkedin" | "twitter";

interface VerifyPayload {
  action: "verify_bio_code" | "verify_x_tweet_oembed" | "verify_youtube_token" | "exchange_oauth_code";
  influencer_id?: string;
  platform: SupportedPlatform;
  profile_url?: string;
  tweet_url?: string;
  code?: string;
  access_token?: string;
  redirect_uri?: string;
}

const PLATFORM_KEY: Record<SupportedPlatform, string> = {
  instagram: "ig",
  youtube: "yt",
  facebook: "fb",
  linkedin: "li",
  twitter: "x",
};

function normalizeProfileUrl(rawUrl: string): string {
  const trimmed = (rawUrl || "").trim();
  if (!trimmed) return "";
  return trimmed.startsWith("http://") || trimmed.startsWith("https://")
    ? trimmed
    : `https://${trimmed}`;
}

function formatCompactCount(rawCount: string | number | undefined): string {
  const n = Number(rawCount || 0);
  if (!Number.isFinite(n) || n <= 0) return "1K";
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(1).replace(/\.0$/, "")}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1).replace(/\.0$/, "")}K`;
  return `${Math.round(n)}`;
}

async function persistPlatformVerification(
  influencerId: string | undefined,
  platform: SupportedPlatform,
  method: "bio_code" | "oauth" | "tweet_oembed",
  verificationCode?: string,
  updatedUrl?: string,
  youtubeSubs?: string,
) {
  if (!influencerId || !SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) return;

  const { data: existing } = await supabase
    .from("users_influencer")
    .select("social_links")
    .eq("id", influencerId)
    .maybeSingle();

  const socialLinks = { ...(existing?.social_links || {}) };
  const pKey = PLATFORM_KEY[platform];
  socialLinks[`verified_${pKey}`] = method;
  if (verificationCode) socialLinks["verification_code"] = verificationCode;
  if (updatedUrl) socialLinks[pKey] = updatedUrl;

  const patch: Record<string, unknown> = {
    social_links: socialLinks,
    updated_at: new Date().toISOString(),
  };
  if (youtubeSubs) {
    patch["youtube_subs"] = youtubeSubs;
  }

  await supabase.from("users_influencer").update(patch).eq("id", influencerId);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const payload: VerifyPayload = await req.json();

    // 1. Bio-Code Verification: Fetches public profile page and searches for PULSE-XXXX
    if (payload.action === "verify_bio_code") {
      const targetUrl = normalizeProfileUrl(payload.profile_url || "");
      const expectedCode = (payload.code || "").trim();
      if (!targetUrl || !expectedCode) {
        return new Response(
          JSON.stringify({ verified: false, reason: "invalid_input", message: "Profile URL and verification code are required." }),
          { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      const pageRes = await fetch(targetUrl, {
        headers: {
          "User-Agent": "Mozilla/5.0 (compatible; InfluencerIOBot/1.0; +https://influencer.io)",
          "Accept": "text/html,application/xhtml+xml",
        },
        redirect: "follow",
      });

      const finalUrl = pageRes.url || targetUrl;
      const html = await pageRes.text();

      const hitLoginWall =
        finalUrl.includes("/accounts/login") ||
        finalUrl.includes("linkedin.com/uas/login") ||
        finalUrl.includes("linkedin.com/authwall") ||
        pageRes.status === 401 ||
        pageRes.status === 403 ||
        pageRes.status === 999;

      if (html.toUpperCase().includes(expectedCode.toUpperCase())) {
        await persistPlatformVerification(
          payload.influencer_id,
          payload.platform,
          "bio_code",
          expectedCode,
          targetUrl,
        );
        return new Response(
          JSON.stringify({
            verified: true,
            method: "bio_code",
            platform: payload.platform,
            profile_url: targetUrl,
            message: `Verified! Found ${expectedCode} in your public ${payload.platform} profile.`,
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      if (hitLoginWall || !pageRes.ok) {
        return new Response(
          JSON.stringify({
            verified: false,
            reason: "blocked_by_platform",
            platform: payload.platform,
            message: `${payload.platform} blocked unauthenticated profile checks (HTTP ${pageRes.status}). Use Connect OAuth once App credentials are configured.`,
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      return new Response(
        JSON.stringify({
          verified: false,
          reason: "code_not_found",
          platform: payload.platform,
          message: `Code "${expectedCode}" was not found in your public ${payload.platform} bio yet. Save it in your bio and try again.`,
        }),
        { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    // 1B. X (Twitter) Tweet-Code Verification via free publish.twitter.com/oembed API
    if (payload.action === "verify_x_tweet_oembed") {
      const tweetUrl = normalizeProfileUrl(payload.tweet_url || "");
      const expectedCode = (payload.code || "").trim();
      if (!tweetUrl || !expectedCode) {
        return new Response(
          JSON.stringify({
            verified: false,
            reason: "invalid_input",
            message: "Public Tweet URL and verification code are required.",
          }),
          { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      const oembedUrl = `https://publish.twitter.com/oembed?url=${encodeURIComponent(tweetUrl)}&omit_script=true`;
      const oembedRes = await fetch(oembedUrl);
      if (!oembedRes.ok) {
        return new Response(
          JSON.stringify({
            verified: false,
            reason: "tweet_not_found",
            platform: "twitter",
            message: `Could not fetch Tweet via X oEmbed (HTTP ${oembedRes.status}). Confirm the Tweet is public.`,
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      const oembedJson = await oembedRes.json();
      const tweetHtml = String(oembedJson?.html ?? "");
      const authorUrl = String(oembedJson?.author_url ?? "");

      if (!tweetHtml.toUpperCase().includes(expectedCode.toUpperCase())) {
        return new Response(
          JSON.stringify({
            verified: false,
            reason: "code_not_found",
            platform: "twitter",
            message: `Tweet does not contain verification code "${expectedCode}".`,
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      const extractHandle = (raw: string) => {
        const segs = (raw || "").trim().toLowerCase().split("?")[0].split("/").filter(Boolean);
        const last = segs.length ? segs[segs.length - 1] : "";
        return last.startsWith("@") ? last.substring(1) : last;
      };
      const authorHandle = extractHandle(authorUrl);
      const declaredHandle = extractHandle(payload.profile_url || "");

      if (
        declaredHandle &&
        declaredHandle !== "creator" &&
        authorHandle &&
        declaredHandle !== authorHandle
      ) {
        return new Response(
          JSON.stringify({
            verified: false,
            reason: "handle_mismatch",
            platform: "twitter",
            message: `Tweet author @${authorHandle} does not match your entered X handle @${declaredHandle}.`,
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      await persistPlatformVerification(
        payload.influencer_id,
        "twitter",
        "tweet_oembed",
        expectedCode,
        authorUrl || payload.profile_url,
      );

      return new Response(
        JSON.stringify({
          verified: true,
          method: "tweet_oembed",
          platform: "twitter",
          profile_url: authorUrl || payload.profile_url,
          message: `Verified X handle @${authorHandle || declaredHandle} via public Tweet oEmbed!`,
        }),
        { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    // 2A. YouTube Google OAuth Verification (verifies access_token against YouTube Data API)
    if (payload.action === "verify_youtube_token") {
      if (!payload.access_token) {
        return new Response(
          JSON.stringify({ verified: false, reason: "missing_token", message: "Google OAuth access token is required." }),
          { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      const ytRes = await fetch(
        "https://www.googleapis.com/youtube/v3/channels?part=snippet,statistics&mine=true",
        { headers: { Authorization: `Bearer ${payload.access_token}` } },
      );
      const ytJson = await ytRes.json();
      const channel = ytJson?.items?.[0];

      if (!ytRes.ok || !channel) {
        return new Response(
          JSON.stringify({
            verified: false,
            reason: "no_youtube_channel",
            message: ytJson?.error?.message || "No YouTube channel found on the authorized Google account.",
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      const customUrl = channel.snippet?.customUrl;
      const channelUrl = customUrl
        ? `https://www.youtube.com/${customUrl}`
        : `https://www.youtube.com/channel/${channel.id}`;
      const subsFormatted = formatCompactCount(channel.statistics?.subscriberCount);

      await persistPlatformVerification(
        payload.influencer_id,
        "youtube",
        "oauth",
        undefined,
        channelUrl,
        subsFormatted,
      );

      return new Response(
        JSON.stringify({
          verified: true,
          method: "oauth",
          platform: "youtube",
          channel_id: channel.id,
          channel_title: channel.snippet?.title ?? "",
          profile_url: channelUrl,
          followers_metric: subsFormatted,
          message: `Verified YouTube channel "${channel.snippet?.title ?? channelUrl}" via OAuth.`,
        }),
        { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    // 2B. Meta (Instagram/Facebook) or LinkedIn OAuth Code Exchange
    if (payload.action === "exchange_oauth_code") {
      if (payload.platform === "instagram" || payload.platform === "facebook") {
        if (!META_APP_ID || !META_APP_SECRET) {
          return new Response(
            JSON.stringify({
              verified: false,
              reason: "server_not_configured",
              message: "META_APP_ID and META_APP_SECRET are not configured in Supabase Edge Function secrets yet.",
            }),
            { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
          );
        }

        const tokenParams = new URLSearchParams({
          client_id: META_APP_ID,
          client_secret: META_APP_SECRET,
          redirect_uri: payload.redirect_uri || "",
          code: payload.code || "",
        });
        const tokenRes = await fetch(
          `https://graph.facebook.com/v19.0/oauth/access_token?${tokenParams.toString()}`,
        );
        const tokenData = await tokenRes.json();
        if (!tokenRes.ok || !tokenData.access_token) {
          return new Response(
            JSON.stringify({
              verified: false,
              reason: "oauth_exchange_failed",
              message: tokenData?.error?.message || "Meta OAuth token exchange failed.",
            }),
            { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
          );
        }

        await persistPlatformVerification(payload.influencer_id, payload.platform, "oauth");
        return new Response(
          JSON.stringify({
            verified: true,
            method: "oauth",
            platform: payload.platform,
            message: `Verified ${payload.platform} account via Meta OAuth.`,
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      if (payload.platform === "linkedin") {
        if (!LINKEDIN_CLIENT_ID || !LINKEDIN_CLIENT_SECRET) {
          return new Response(
            JSON.stringify({
              verified: false,
              reason: "server_not_configured",
              message: "LINKEDIN_CLIENT_ID and LINKEDIN_CLIENT_SECRET are not configured in Supabase secrets yet.",
            }),
            { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
          );
        }

        const liRes = await fetch("https://www.linkedin.com/oauth/v2/accessToken", {
          method: "POST",
          headers: { "Content-Type": "application/x-www-form-urlencoded" },
          body: new URLSearchParams({
            grant_type: "authorization_code",
            code: payload.code || "",
            redirect_uri: payload.redirect_uri || "",
            client_id: LINKEDIN_CLIENT_ID,
            client_secret: LINKEDIN_CLIENT_SECRET,
          }).toString(),
        });
        const liData = await liRes.json();
        if (!liRes.ok || !liData.access_token) {
          return new Response(
            JSON.stringify({
              verified: false,
              reason: "oauth_exchange_failed",
              message: liData?.error_description || "LinkedIn OAuth token exchange failed.",
            }),
            { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
          );
        }

        await persistPlatformVerification(payload.influencer_id, "linkedin", "oauth");
        return new Response(
          JSON.stringify({
            verified: true,
            method: "oauth",
            platform: "linkedin",
            message: "Verified LinkedIn account via OAuth.",
          }),
          { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }
    }

    return new Response(
      JSON.stringify({ verified: false, reason: "unsupported_action", message: "Unsupported verification action." }),
      { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (err: any) {
    return new Response(
      JSON.stringify({ verified: false, reason: "internal_error", message: err?.message || "Verification error" }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }
});
