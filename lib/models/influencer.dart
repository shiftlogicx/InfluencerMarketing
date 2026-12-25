import 'platform_media.dart';

class Influencer {
  final String id;
  final String name;
  final int age;
  final String address;
  final String city;
  final String state;
  final String contactPrimary;
  final String contactSecondary;
  final String emailPersonal;
  final String emailWork;
  final Map<String, String> socialLinks; // {ig, yt, li, fb, x, snap, tg}
  final List<String> collabs;
  final String category;
  final double pricePerReel;
  final List<String> portfolioImages;
  final String membershipTier; // "free", "gold", "burgundy"
  final DateTime? membershipExpiry;
  final int impressionsCount;
  final int viewsCount;
  final double rating;
  final String followersCount;
  final String bio;

  // Omni-Platform Extended Metrics & Feeds
  final List<PlatformMedia> mediaFeed;
  final DateTime? lastSyncedAt;
  final String youtubeSubs;
  final String linkedinConnections;
  final String facebookFollowers;
  final String twitterFollowers;

  const Influencer({
    required this.id,
    required this.name,
    required this.age,
    required this.address,
    required this.city,
    required this.state,
    required this.contactPrimary,
    required this.contactSecondary,
    required this.emailPersonal,
    required this.emailWork,
    required this.socialLinks,
    required this.collabs,
    required this.category,
    required this.pricePerReel,
    required this.portfolioImages,
    this.membershipTier = "free",
    this.membershipExpiry,
    this.impressionsCount = 0,
    this.viewsCount = 0,
    this.rating = 4.9,
    this.followersCount = "45K",
    this.bio = "Creating captivating digital stories and driving authentic regional engagement.",
    this.mediaFeed = const [],
    this.lastSyncedAt,
    this.youtubeSubs = "120K",
    this.linkedinConnections = "18K",
    this.facebookFollowers = "30K",
    this.twitterFollowers = "25K",
  });

  bool get isGold => membershipTier == "gold";
  bool get isBurgundy => membershipTier == "burgundy";
  bool get isPremium => isGold || isBurgundy;
  bool get isPhonePrivate => socialLinks['phone_private']?.toLowerCase() == 'true';
  bool get canShareDirectPhone => !isPhonePrivate && contactPrimary.trim().isNotEmpty;

  static String socialKeyFor(SocialPlatform platform) {
    switch (platform) {
      case SocialPlatform.instagram:
        return 'ig';
      case SocialPlatform.youtube:
        return 'yt';
      case SocialPlatform.linkedin:
        return 'li';
      case SocialPlatform.facebook:
        return 'fb';
      case SocialPlatform.twitter:
        return 'x';
    }
  }

  /// Unique 1-time bio verification code for proving social handle ownership.
  String get verificationCode {
    final saved = socialLinks['verification_code']?.trim() ?? '';
    if (saved.isNotEmpty) return saved;
    final codeHex = (id.hashCode.abs() % 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0');
    return 'PULSE-$codeHex';
  }

  String? verificationMethodFor(SocialPlatform platform) {
    final val = socialLinks['verified_${socialKeyFor(platform)}']?.trim() ?? '';
    return val.isEmpty ? null : val;
  }

  bool isPlatformVerified(SocialPlatform platform) => verificationMethodFor(platform) != null;

  bool get isChannelVerified => SocialPlatform.values.any(isPlatformVerified);

  List<SocialPlatform> get verifiedPlatforms =>
      SocialPlatform.values.where(isPlatformVerified).toList();

  PlatformMedia? _topMediaFor(SocialPlatform platform) {
    try {
      return mediaFeed.firstWhere(
        (m) => m.platform == platform && m.isFeatured,
        orElse: () => mediaFeed.firstWhere((m) => m.platform == platform),
      );
    } catch (_) {
      return null;
    }
  }

  // Convenience getters for top content per platform
  PlatformMedia? get topInstagramReel => _topMediaFor(SocialPlatform.instagram);
  PlatformMedia? get topYouTubeVideo => _topMediaFor(SocialPlatform.youtube);
  PlatformMedia? get topLinkedInPost => _topMediaFor(SocialPlatform.linkedin);
  PlatformMedia? get topFacebookPost => _topMediaFor(SocialPlatform.facebook);
  PlatformMedia? get topTwitterPost => _topMediaFor(SocialPlatform.twitter);

  List<PlatformMedia> getMediaForPlatform(SocialPlatform platform) {
    return mediaFeed.where((m) => m.platform == platform).toList();
  }

  Influencer copyWith({
    String? id,
    String? name,
    int? age,
    String? address,
    String? city,
    String? state,
    String? contactPrimary,
    String? contactSecondary,
    String? emailPersonal,
    String? emailWork,
    Map<String, String>? socialLinks,
    List<String>? collabs,
    String? category,
    double? pricePerReel,
    List<String>? portfolioImages,
    String? membershipTier,
    DateTime? membershipExpiry,
    int? impressionsCount,
    int? viewsCount,
    double? rating,
    String? followersCount,
    String? bio,
    List<PlatformMedia>? mediaFeed,
    DateTime? lastSyncedAt,
    String? youtubeSubs,
    String? linkedinConnections,
    String? facebookFollowers,
    String? twitterFollowers,
  }) {
    return Influencer(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      contactPrimary: contactPrimary ?? this.contactPrimary,
      contactSecondary: contactSecondary ?? this.contactSecondary,
      emailPersonal: emailPersonal ?? this.emailPersonal,
      emailWork: emailWork ?? this.emailWork,
      socialLinks: socialLinks ?? this.socialLinks,
      collabs: collabs ?? this.collabs,
      category: category ?? this.category,
      pricePerReel: pricePerReel ?? this.pricePerReel,
      portfolioImages: portfolioImages ?? this.portfolioImages,
      membershipTier: membershipTier ?? this.membershipTier,
      membershipExpiry: membershipExpiry ?? this.membershipExpiry,
      impressionsCount: impressionsCount ?? this.impressionsCount,
      viewsCount: viewsCount ?? this.viewsCount,
      rating: rating ?? this.rating,
      followersCount: followersCount ?? this.followersCount,
      bio: bio ?? this.bio,
      mediaFeed: mediaFeed ?? this.mediaFeed,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      youtubeSubs: youtubeSubs ?? this.youtubeSubs,
      linkedinConnections: linkedinConnections ?? this.linkedinConnections,
      facebookFollowers: facebookFollowers ?? this.facebookFollowers,
      twitterFollowers: twitterFollowers ?? this.twitterFollowers,
    );
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      'id': id,
      'name': name,
      'age': age.toString(),
      'address': '$address, $city, $state',
      'contact_primary': contactPrimary,
      'contact_secondary': contactSecondary,
      'email_personal': emailPersonal,
      'email_work': emailWork,
      'social_links': socialLinks,
      'collabs': collabs,
      'category': category,
      'price_per_reel': pricePerReel,
      'portfolio_images': portfolioImages,
      'membership_tier': membershipTier,
      'membership_expiry': membershipExpiry?.toIso8601String(),
    };
  }
}
