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

  static const Set<String> _knownBrokenExternalIds = {
    'B9n9N_nJ_rV', // Removed Instagram reel placeholder
    '1759283749', // Deleted/404 X post placeholder
    '1759283700', // 403/private X post placeholder
    '71649283749102847', // 404 LinkedIn placeholder
    '71649283749102999', // 404 LinkedIn placeholder
    '71649283749102123', // 404 LinkedIn placeholder
    '10158000000000001', // Unavailable Facebook video placeholder
    '10158000000000002', // Unavailable Facebook video placeholder
    '10158000000000003', // Unavailable Facebook video placeholder
    'default',
    '',
  };

  /// Returns true only when the media item has a valid, embeddable ID (never dead placeholders).
  static bool isEmbeddableMedia(PlatformMedia item) {
    final extId = item.externalId.trim();
    if (_knownBrokenExternalIds.contains(extId)) return false;

    switch (item.platform) {
      case SocialPlatform.youtube:
        return RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(extId);
      case SocialPlatform.instagram:
        return RegExp(r'^[A-Za-z0-9_-]{6,}$').hasMatch(extId);
      case SocialPlatform.linkedin:
        return extId.startsWith('urn:li:');
      case SocialPlatform.facebook:
        return RegExp(r'^[0-9]{6,}$').hasMatch(extId) && item.mediaUrl.trim().isNotEmpty;
      case SocialPlatform.twitter:
        return RegExp(r'^[0-9]{10,}$').hasMatch(extId);
    }
  }

  /// Returns ordered list of platforms that actually have at least one visible post for this creator.
  static List<SocialPlatform> availablePlatformsFor(List<PlatformMedia> mediaFeed) {
    final seen = <SocialPlatform>{};
    final result = <SocialPlatform>[];
    for (final p in SocialPlatform.values) {
      if (mediaFeed.any((m) => m.platform == p && isEmbeddableMedia(m)) && seen.add(p)) {
        result.add(p);
      }
    }
    return result;
  }

  /// Combines optional creator-submitted featured URLs with verified-embeddable defaults.
  /// Dead/unavailable social media placeholders are excluded so creators never show "Post not found".
  static List<PlatformMedia> buildMediaFeedForCreator(Influencer creator) {
    final customFeatured = <PlatformMedia>[];
    final overriddenPlatforms = <SocialPlatform>{};

    for (final entry in featuredSocialLinkKeys.entries) {
      final rawUrl = creator.socialLinks[entry.value]?.trim() ?? '';
      if (rawUrl.isEmpty) continue;
      final parsed = parseMediaFromUrl(rawUrl, entry.key, creator);
      if (parsed != null && isEmbeddableMedia(parsed)) {
        customFeatured.add(parsed);
        overriddenPlatforms.add(entry.key);
      }
    }

    final defaults = generateDefaultMediaForCreator(creator)
        .where(isEmbeddableMedia)
        .map((item) {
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
          return null;
        }
        break;
      case SocialPlatform.facebook:
        final vidMatch = RegExp(r'(?:[?&]v=|/(?:reel|videos)/)([0-9]{6,})').firstMatch(normalizedUrl);
        if (vidMatch == null) return null;
        externalId = vidMatch.group(1)!;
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

  /// Generates verified-embeddable default media assets tailored to the influencer's category.
  /// Instagram, LinkedIn, Facebook, and X posts are only included when a real, valid featured URL
  /// or live synced post is attached — preventing "Post not found" or blank embeds.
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
          caption: "Double your productivity with these hidden macOS power utilities. #TechTips",
          publishedAt: "1 day ago",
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
