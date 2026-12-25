enum SocialPlatform {
  instagram,
  youtube,
  linkedin,
  facebook,
  twitter,
}

extension SocialPlatformExtension on SocialPlatform {
  String get displayName {
    switch (this) {
      case SocialPlatform.instagram:
        return "Instagram";
      case SocialPlatform.youtube:
        return "YouTube";
      case SocialPlatform.linkedin:
        return "LinkedIn";
      case SocialPlatform.facebook:
        return "Facebook";
      case SocialPlatform.twitter:
        return "X (Twitter)";
    }
  }

  String get shortName {
    switch (this) {
      case SocialPlatform.instagram:
        return "Reel";
      case SocialPlatform.youtube:
        return "Short";
      case SocialPlatform.linkedin:
        return "Post";
      case SocialPlatform.facebook:
        return "Video";
      case SocialPlatform.twitter:
        return "Tweet";
    }
  }

  String get iconEmoji {
    switch (this) {
      case SocialPlatform.instagram:
        return "📷";
      case SocialPlatform.youtube:
        return "▶️";
      case SocialPlatform.linkedin:
        return "💼";
      case SocialPlatform.facebook:
        return "📘";
      case SocialPlatform.twitter:
        return "𝕏";
    }
  }
}

class PlatformMedia {
  final String id;
  final SocialPlatform platform;
  final String title;
  final String mediaUrl;
  final String thumbnailUrl;
  final String externalId; // Shortcode, videoId, tweetId, urn
  final String viewsMetric; // e.g. "1.2M views"
  final String duration; // e.g. "0:45"
  final String caption;
  final String publishedAt; // e.g. "2 days ago"
  final bool isFeatured;

  const PlatformMedia({
    required this.id,
    required this.platform,
    required this.title,
    required this.mediaUrl,
    required this.thumbnailUrl,
    required this.externalId,
    required this.viewsMetric,
    this.duration = "0:30",
    this.caption = "",
    this.publishedAt = "Recently",
    this.isFeatured = false,
  });

  /// Factory helper to build an embeddable URL based on the platform (sound enabled by default).
  String get embedUrl => embedUrlWith(muted: false);

  String embedUrlWith({bool muted = false}) {
    switch (platform) {
      case SocialPlatform.youtube:
        return "https://www.youtube-nocookie.com/embed/$externalId?autoplay=1&mute=${muted ? 1 : 0}&playsinline=1&rel=0&enablejsapi=1";
      case SocialPlatform.instagram:
        if (mediaUrl.contains("/p/")) {
          return "https://www.instagram.com/p/$externalId/embed/";
        }
        return "https://www.instagram.com/reel/$externalId/embed/";
      case SocialPlatform.linkedin:
        return "https://www.linkedin.com/embed/feed/update/$externalId";
      case SocialPlatform.facebook:
        final encodedUrl = Uri.encodeComponent(mediaUrl);
        if (mediaUrl.contains("/reel/") || mediaUrl.contains("/videos/") || mediaUrl.contains("/watch")) {
          return "https://www.facebook.com/plugins/video.php?href=$encodedUrl&show_text=false&autoplay=true&muted=${muted ? 'true' : 'false'}";
        }
        return "https://www.facebook.com/plugins/post.php?href=$encodedUrl&show_text=true";
      case SocialPlatform.twitter:
        return "https://platform.twitter.com/embed/Tweet.html?id=$externalId&theme=dark";
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'platform': platform.name,
      'title': title,
      'mediaUrl': mediaUrl,
      'thumbnailUrl': thumbnailUrl,
      'externalId': externalId,
      'viewsMetric': viewsMetric,
      'duration': duration,
      'caption': caption,
      'publishedAt': publishedAt,
      'isFeatured': isFeatured,
    };
  }

  factory PlatformMedia.fromMap(Map<String, dynamic> map) {
    return PlatformMedia(
      id: map['id'] ?? '',
      platform: SocialPlatform.values.firstWhere(
        (p) => p.name == map['platform'],
        orElse: () => SocialPlatform.instagram,
      ),
      title: map['title'] ?? '',
      mediaUrl: map['mediaUrl'] ?? '',
      thumbnailUrl: map['thumbnailUrl'] ?? '',
      externalId: map['externalId'] ?? '',
      viewsMetric: map['viewsMetric'] ?? '',
      duration: map['duration'] ?? '0:30',
      caption: map['caption'] ?? '',
      publishedAt: map['publishedAt'] ?? 'Recently',
      isFeatured: map['isFeatured'] ?? false,
    );
  }
}
