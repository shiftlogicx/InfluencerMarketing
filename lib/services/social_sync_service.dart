import '../models/influencer.dart';
import '../models/platform_media.dart';

class SocialSyncService {
  static const Map<SocialPlatform, String> featuredSocialLinkKeys = {
    SocialPlatform.instagram: 'featured_ig',
    SocialPlatform.youtube: 'featured_yt',
    SocialPlatform.linkedin: 'featured_li',
    SocialPlatform.facebook: 'featured_fb',
    SocialPlatform.twitter: 'featured_x',
  };

  /// Simulates / executes a client-side dynamic feed refresh for a creator.
  static Future<Influencer> syncFeedsForCreator(Influencer creator) async {
    await Future.delayed(const Duration(milliseconds: 800));
    final now = DateTime.now();

    final updatedMedia = buildMediaFeedForCreator(creator);

    return creator.copyWith(
      lastSyncedAt: now,
      mediaFeed: updatedMedia,
    );
  }

  /// Combines optional creator-submitted featured URLs with category defaults.
  /// Any platform with a valid user-supplied URL is pinned as the featured slide.
  static List<PlatformMedia> buildMediaFeedForCreator(Influencer creator) {
    final customFeatured = <PlatformMedia>[];
    final overriddenPlatforms = <SocialPlatform>{};

    for (final entry in featuredSocialLinkKeys.entries) {
      final rawUrl = creator.socialLinks[entry.value]?.trim() ?? '';
      if (rawUrl.isEmpty) continue;
      final parsed = parseMediaFromUrl(rawUrl, entry.key, creator);
      if (parsed != null) {
        customFeatured.add(parsed);
        overriddenPlatforms.add(entry.key);
      }
    }

    final defaults = generateDefaultMediaForCreator(creator).map((item) {
      if (overriddenPlatforms.contains(item.platform) && item.isFeatured) {
        return PlatformMedia(
          id: item.id,
          platform: item.platform,
          title: item.title,
          mediaUrl: item.mediaUrl,
          thumbnailUrl: item.thumbnailUrl,
          externalId: item.externalId,
          viewsMetric: item.viewsMetric,
          duration: item.duration,
          caption: item.caption,
          publishedAt: item.publishedAt,
          isFeatured: false,
        );
      }
      return item;
    }).toList();

    return [...customFeatured, ...defaults];
  }

  /// Parses an optional share URL pasted by a creator into a playable PlatformMedia item.
  static PlatformMedia? parseMediaFromUrl(
    String rawUrl,
    SocialPlatform platform,
    Influencer creator, {
    bool isFeatured = true,
  }) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    final normalizedUrl = trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : 'https://$trimmed';

    final fallbackThumb = creator.portfolioImages.isNotEmpty
        ? creator.portfolioImages[0]
        : 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80';

    String externalId = '';
    String thumbnailUrl = fallbackThumb;

    switch (platform) {
      case SocialPlatform.youtube:
        final match = RegExp(
          r'(?:youtu\.be/|youtube\.com/(?:shorts/|embed/|live/)|[?&]v=)([A-Za-z0-9_-]{6,})',
        ).firstMatch(normalizedUrl);
        if (match == null) return null;
        externalId = match.group(1)!;
        thumbnailUrl = 'https://img.youtube.com/vi/$externalId/hqdefault.jpg';
        break;
      case SocialPlatform.instagram:
        final match = RegExp(
          r'instagram\.com/(?:reel|reels|p|tv)/([A-Za-z0-9_-]+)',
        ).firstMatch(normalizedUrl);
        if (match == null) return null;
        externalId = match.group(1)!;
        break;
      case SocialPlatform.linkedin:
        final urnMatch = RegExp(r'(urn:li:[a-zA-Z]+:[0-9]+)').firstMatch(normalizedUrl);
        final actMatch = RegExp(r'(?:activity|ugcPost|share)[-:]([0-9]+)').firstMatch(normalizedUrl);
        if (urnMatch != null) {
          externalId = urnMatch.group(1)!;
        } else if (actMatch != null) {
          externalId = 'urn:li:activity:${actMatch.group(1)!}';
        } else {
          externalId = normalizedUrl;
        }
        break;
      case SocialPlatform.facebook:
        final vidMatch = RegExp(r'(?:[?&]v=|/(?:reel|videos)/)([0-9]+)').firstMatch(normalizedUrl);
        externalId = vidMatch != null ? vidMatch.group(1)! : normalizedUrl.hashCode.abs().toString();
        break;
      case SocialPlatform.twitter:
        final twMatch = RegExp(r'(?:twitter\.com|x\.com)/[^/]+/status/([0-9]+)').firstMatch(normalizedUrl);
        if (twMatch == null) return null;
        externalId = twMatch.group(1)!;
        break;
    }

    return PlatformMedia(
      id: '${creator.id}_custom_${platform.name}',
      platform: platform,
      title: '${creator.name} • Featured ${platform.displayName} ${platform.shortName}',
      mediaUrl: normalizedUrl,
      thumbnailUrl: thumbnailUrl,
      externalId: externalId,
      viewsMetric: 'Pinned Spotlight',
      duration: '0:45',
      caption: 'Creator-selected featured ${platform.shortName.toLowerCase()} from ${platform.displayName}.',
      publishedAt: 'Featured',
      isFeatured: isFeatured,
    );
  }

  /// Generates a rich set of 8-12 cross-platform media assets tailored to the influencer's category.
  static List<PlatformMedia> generateDefaultMediaForCreator(Influencer creator) {
    final cat = creator.category.toLowerCase();
    final name = creator.name;

    if (cat.contains("food")) {
      return [
        PlatformMedia(
          id: "${creator.id}_yt_1",
          platform: SocialPlatform.youtube,
          title: "Top Midnight Street Food Spots in Deccan | Pune Food Tour",
          mediaUrl: "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
          thumbnailUrl: "https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=800&q=80",
          externalId: "dQw4w9WgXcQ",
          viewsMetric: "1.4M views",
          duration: "0:48",
          caption: "Hidden gem in FC Road with unmatched crispy crust and spicy chutney! 🔥 #PuneFoodie #StreetEats",
          publishedAt: "2 days ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_ig_1",
          platform: SocialPlatform.instagram,
          title: "Pune's Most Legendary Cheese Burst Vada Pav",
          mediaUrl: "https://www.instagram.com/reel/C-xyz_pune/",
          thumbnailUrl: "https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80",
          externalId: "B9n9N_nJ_rV",
          viewsMetric: "890K views",
          duration: "0:42",
          caption: "The ultimate spicy battle. Which one is truly Pune's pride? Comment below!",
          publishedAt: "5 days ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_yt_2",
          platform: SocialPlatform.youtube,
          title: "Authentic Misal Pav Taste Test: Katakirr vs Bedekar",
          mediaUrl: "https://www.youtube.com/watch?v=kJQP7kiw5Fk",
          thumbnailUrl: "https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80",
          externalId: "kJQP7kiw5Fk",
          viewsMetric: "650K views",
          duration: "0:55",
          caption: "Late night cravings sorted! Exploring Pune's legendary kathi rolls and filter coffee.",
          publishedAt: "1 week ago",
        ),
        PlatformMedia(
          id: "${creator.id}_li_1",
          platform: SocialPlatform.linkedin,
          title: "How Regional Micro-Influencers Drove 340% Footfall for a Local Cafe",
          mediaUrl: "https://www.linkedin.com/posts/aanya-deshmukh-roi-case-study",
          thumbnailUrl: "https://images.unsplash.com/photo-1498837167922-ddd27525d352?auto=format&fit=crop&w=800&q=80",
          externalId: "71649283749102847",
          viewsMetric: "2.1K reactions",
          caption: "Breaking down ROI, CPM, and real conversion metrics from our 3-week influencer sprint.",
          publishedAt: "10 days ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_fb_1",
          platform: SocialPlatform.facebook,
          title: "Pune Weekend Food Walk: Live Tasting & Owner Interview",
          mediaUrl: "https://www.facebook.com/watch/?v=10158000000000001",
          thumbnailUrl: "https://images.unsplash.com/photo-1552566626-52f8b828add9?auto=format&fit=crop&w=800&q=80",
          externalId: "10158000000000001",
          viewsMetric: "180K views",
          duration: "1:15",
          caption: "Full family-friendly dinner spots across FC Road & Baner.",
          publishedAt: "12 days ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_tw_1",
          platform: SocialPlatform.twitter,
          title: "Thread: 7 Unforgivable Mistakes New Restaurants Make with Influencers",
          mediaUrl: "https://x.com/aanya_foodie/status/1759283749",
          thumbnailUrl: "https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=800&q=80",
          externalId: "1759283749",
          viewsMetric: "45K impressions",
          caption: "1/7: Paying for follower counts instead of localized regional engagement. Here is the math...",
          publishedAt: "2 weeks ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_yt_3",
          platform: SocialPlatform.youtube,
          title: "Artisanal Coffee Tasting at Koregaon Park Roastery",
          mediaUrl: "https://www.youtube.com/watch?v=fJ9rUzIMcZQ",
          thumbnailUrl: "https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?auto=format&fit=crop&w=800&q=80",
          externalId: "fJ9rUzIMcZQ",
          viewsMetric: "420K views",
          duration: "0:38",
          caption: "Specialty brew bar review. Aromas, pour-over technique, and aesthetic work vibes.",
          publishedAt: "3 weeks ago",
        ),
      ];
    } else if (cat.contains("tech")) {
      return [
        PlatformMedia(
          id: "${creator.id}_yt_1",
          platform: SocialPlatform.youtube,
          title: "Top 3 Mac Developer Tools that Feel Illegal to Know in 2026",
          mediaUrl: "https://www.youtube.com/watch?v=9bZkp7q19f0",
          thumbnailUrl: "https://images.unsplash.com/photo-1517336714731-489689fd1ca8?auto=format&fit=crop&w=800&q=80",
          externalId: "9bZkp7q19f0",
          viewsMetric: "2.1M views",
          duration: "0:45",
          caption: "Double your developer productivity with these hidden macOS power utilities. #TechTips",
          publishedAt: "1 day ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_ig_1",
          platform: SocialPlatform.instagram,
          title: "My Minimalist OLED Desk Setup Tour",
          mediaUrl: "https://www.instagram.com/reel/C-tech_desk/",
          thumbnailUrl: "https://images.unsplash.com/photo-1527443224154-c4a3942d3acf?auto=format&fit=crop&w=800&q=80",
          externalId: "B9n9N_nJ_rV",
          viewsMetric: "950K views",
          duration: "0:40",
          caption: "Every cable hidden. OLED monitor arm, custom walnut shelf, and ambient lighting.",
          publishedAt: "3 days ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_yt_2",
          platform: SocialPlatform.youtube,
          title: "Nothing Phone 3 Review: The Honest Regional Indian Perspective",
          mediaUrl: "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
          thumbnailUrl: "https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=800&q=80",
          externalId: "dQw4w9WgXcQ",
          viewsMetric: "650K views",
          duration: "0:58",
          caption: "Real battery tests, 5G Pune speed test, and thermal benchmarks.",
          publishedAt: "4 days ago",
        ),
        PlatformMedia(
          id: "${creator.id}_li_1",
          platform: SocialPlatform.linkedin,
          title: "Why Hardware Startups in India are Winning with Micro-Influencer Sprints",
          mediaUrl: "https://www.linkedin.com/posts/rohan-tech-hardware-roi",
          thumbnailUrl: "https://images.unsplash.com/photo-1581091226825-a6a2a5aee158?auto=format&fit=crop&w=800&q=80",
          externalId: "71649283749102999",
          viewsMetric: "3.4K reactions",
          caption: "Detailed breakdown of 14,000 product pre-orders driven by 8 localized tech reviewers.",
          publishedAt: "1 week ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_fb_1",
          platform: SocialPlatform.facebook,
          title: "Budget Creator Desk Setup Under ₹50K (Full Breakdown)",
          mediaUrl: "https://www.facebook.com/watch/?v=10158000000000002",
          thumbnailUrl: "https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80",
          externalId: "10158000000000002",
          viewsMetric: "210K views",
          duration: "1:30",
          caption: "Lighting, mic arm, and monitor deals sourced locally.",
          publishedAt: "9 days ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_tw_1",
          platform: SocialPlatform.twitter,
          title: "Deep Dive: The Best Mechanical Keyboard Switches for Writers",
          mediaUrl: "https://x.com/rohank_dev/status/1759283700",
          thumbnailUrl: "https://images.unsplash.com/photo-1587829741301-dc798b83add3?auto=format&fit=crop&w=800&q=80",
          externalId: "1759283700",
          viewsMetric: "92K impressions",
          caption: "Sound tests, actuation forces, and desk ergonomics compared.",
          publishedAt: "2 weeks ago",
          isFeatured: true,
        ),
      ];
    } else {
      return [
        PlatformMedia(
          id: "${creator.id}_yt_1",
          platform: SocialPlatform.youtube,
          title: "$name's Top Trending Showcase: Pune Hidden Highlights",
          mediaUrl: "https://www.youtube.com/watch?v=kJQP7kiw5Fk",
          thumbnailUrl: creator.portfolioImages.isNotEmpty
              ? creator.portfolioImages[0]
              : "https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80",
          externalId: "kJQP7kiw5Fk",
          viewsMetric: "1.1M views",
          duration: "0:45",
          caption: "Unfiltered weekend guide to the most aesthetic spots in the city! ✨",
          publishedAt: "3 days ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_ig_1",
          platform: SocialPlatform.instagram,
          title: "Weekend Getaway Vlog: Hidden Waterfalls near Pune",
          mediaUrl: "https://www.instagram.com/reel/C-travel_pune/",
          thumbnailUrl: creator.portfolioImages.length > 1
              ? creator.portfolioImages[1]
              : "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80",
          externalId: "B9n9N_nJ_rV",
          viewsMetric: "390K views",
          duration: "0:56",
          caption: "The ultimate road trip guide. Scenic route, pitstops, and packing essentials.",
          publishedAt: "6 days ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_li_1",
          platform: SocialPlatform.linkedin,
          title: "Building an Authentic Regional Audience: Insights from 200+ Campaigns",
          mediaUrl: "https://www.linkedin.com/posts/creator-audience-strategy",
          thumbnailUrl: creator.portfolioImages.length > 2
              ? creator.portfolioImages[2]
              : "https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?auto=format&fit=crop&w=800&q=80",
          externalId: "71649283749102123",
          viewsMetric: "1.5K reactions",
          caption: "Why authentic creator stories outperform paid banner ads by 4.2x in regional markets.",
          publishedAt: "2 weeks ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_fb_1",
          platform: SocialPlatform.facebook,
          title: "$name Live Community Q&A & Regional Brand Showcase",
          mediaUrl: "https://www.facebook.com/watch/?v=10158000000000003",
          thumbnailUrl: creator.portfolioImages.isNotEmpty
              ? creator.portfolioImages[0]
              : "https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=800&q=80",
          externalId: "10158000000000003",
          viewsMetric: "125K views",
          duration: "1:05",
          caption: "Highlighting top local businesses and audience favorites this month.",
          publishedAt: "2 weeks ago",
          isFeatured: true,
        ),
        PlatformMedia(
          id: "${creator.id}_yt_2",
          platform: SocialPlatform.youtube,
          title: "Sahyadri Monsoon Trek & Photography Guide",
          mediaUrl: "https://www.youtube.com/watch?v=fJ9rUzIMcZQ",
          thumbnailUrl: creator.portfolioImages.isNotEmpty
              ? creator.portfolioImages[0]
              : "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80",
          externalId: "fJ9rUzIMcZQ",
          viewsMetric: "540K views",
          duration: "0:52",
          caption: "Packing light, safety essentials, and 4K camera gear for wet hikes.",
          publishedAt: "3 weeks ago",
        ),
      ];
    }
  }
}
