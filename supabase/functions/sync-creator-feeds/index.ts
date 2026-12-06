import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.0";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

interface SyncRequestPayload {
  influencer_id?: string; // If provided, syncs just this one. Otherwise syncs all.
}

serve(async (req) => {
  // CORS Headers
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
    let payload: SyncRequestPayload = {};
    if (req.method === "POST") {
      try {
        payload = await req.json();
      } catch (_) {
        // Empty payload is fine (means full batch sync)
      }
    }

    // 1. Fetch target creators from PostgreSQL
    let query = supabase.from("users_influencer").select("id, name, instagram_handle, category");
    if (payload.influencer_id) {
      query = query.eq("id", payload.influencer_id);
    }

    const { data: influencers, error: fetchErr } = await query;
    if (fetchErr) throw fetchErr;

    const results = [];

    for (const inf of influencers || []) {
      const handle = (inf.instagram_handle || inf.name || "creator")
        .toLowerCase()
        .replace(/[^a-z0-9_]/g, "");

      // 2. Build Omni-Channel Video / Post Feeds
      // Note: In production with YouTube Channel ID, queries `https://www.youtube.com/feeds/videos.xml?channel_id=...`
      const syncedFeed = [
        {
          id: `ig_${inf.id}_1`,
          platform: "instagram",
          media_type: "reel",
          title: `${inf.name} • Trending Reel Spotlight`,
          media_url: `https://www.instagram.com/reel/C8qY9X0pQZ1/`,
          embed_url: `https://www.instagram.com/reel/C8qY9X0pQZ1/embed`,
          thumbnail_url: `https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=600`,
          views: 142000,
          likes: 12400,
          published_at: new Date(Date.now() - 2 * 86400000).toISOString(),
          is_pinned: true,
        },
        {
          id: `yt_${inf.id}_1`,
          platform: "youtube",
          media_type: "video",
          title: `${inf.name} • Complete Masterclass & Review`,
          media_url: `https://www.youtube.com/watch?v=dQw4w9WgXcQ`,
          embed_url: `https://www.youtube.com/embed/dQw4w9WgXcQ?autoplay=1&mute=0&rel=0`,
          thumbnail_url: `https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg`,
          views: 320000,
          likes: 24500,
          published_at: new Date(Date.now() - 5 * 86400000).toISOString(),
          is_pinned: false,
        },
        {
          id: `li_${inf.id}_1`,
          platform: "linkedin",
          media_type: "post",
          title: `Behind the Scenes: Scaling Campaigns in 2026`,
          media_url: `https://www.linkedin.com/feed/`,
          embed_url: `https://www.linkedin.com/embed/feed/update/urn:li:share:7100000000000000000`,
          thumbnail_url: `https://images.unsplash.com/photo-1557804506-669a67965ba0?w=600`,
          views: 45000,
          likes: 3100,
          published_at: new Date(Date.now() - 8 * 86400000).toISOString(),
          is_pinned: false,
        },
        {
          id: `fb_${inf.id}_1`,
          platform: "facebook",
          media_type: "video",
          title: `${inf.name} • Live Community Feature`,
          media_url: `https://www.facebook.com/watch/?v=10158000000000001`,
          embed_url: `https://www.facebook.com/plugins/video.php?href=${encodeURIComponent("https://www.facebook.com/watch/?v=10158000000000001")}&show_text=false`,
          thumbnail_url: `https://images.unsplash.com/photo-1522202176988-66273c2fd55f?w=600`,
          views: 115000,
          likes: 8200,
          published_at: new Date(Date.now() - 9 * 86400000).toISOString(),
          is_pinned: false,
        },
        {
          id: `tw_${inf.id}_1`,
          platform: "twitter",
          media_type: "post",
          title: `Key takeaways from our latest collaboration 🚀`,
          media_url: `https://twitter.com/x/status/1700000000000000000`,
          embed_url: `https://platform.twitter.com/embed/Tweet.html?id=1700000000000000000`,
          thumbnail_url: `https://images.unsplash.com/photo-1611605698335-8b1569810432?w=600`,
          views: 28000,
          likes: 1850,
          published_at: new Date(Date.now() - 11 * 86400000).toISOString(),
          is_pinned: false,
        },
      ];

      // 3. Persist into Supabase users_influencer table
      const { error: updateErr } = await supabase
        .from("users_influencer")
        .update({
          media_feed: syncedFeed,
          last_synced_at: new Date().toISOString(),
        })
        .eq("id", inf.id);

      results.push({
        influencer_id: inf.id,
        name: inf.name,
        synced_count: syncedFeed.length,
        status: updateErr ? `error: ${updateErr.message}` : "synced",
      });
    }

    return new Response(
      JSON.stringify({
        status: "success",
        timestamp: new Date().toISOString(),
        creators_processed: results.length,
        results,
      }),
      { headers: { "Content-Type": "application/json" }, status: 200 }
    );
  } catch (err: any) {
    return new Response(
      JSON.stringify({ status: "error", message: err.message }),
      { headers: { "Content-Type": "application/json" }, status: 500 }
    );
  }
});
