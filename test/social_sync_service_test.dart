import 'package:flutter_test/flutter_test.dart';
import 'package:influncermarketing/models/influencer.dart';
import 'package:influncermarketing/models/platform_media.dart';
import 'package:influncermarketing/services/social_sync_service.dart';
import 'package:influncermarketing/services/supabase_service.dart';

void main() {
  const sampleCreator = Influencer(
    id: 'inf_test_01',
    name: 'Test Creator',
    age: 25,
    address: 'Baner',
    city: 'Pune',
    state: 'Maharashtra',
    contactPrimary: '+91 98000 00000',
    contactSecondary: '',
    emailPersonal: 'test@gmail.com',
    emailWork: 'work@gmail.com',
    socialLinks: {
      'ig': 'https://instagram.com/testcreator',
      'yt': 'https://youtube.com/@testcreator',
    },
    collabs: [],
    category: 'Food Blogger',
    pricePerReel: 2000,
    portfolioImages: ['https://example.com/avatar.jpg'],
  );

  group('SocialSyncService URL parsing & featured override', () {
    test('parses Instagram reel and post URLs cleanly', () {
      final reel = SocialSyncService.parseMediaFromUrl(
        'https://www.instagram.com/reel/C8qY9X0pQZ1/',
        SocialPlatform.instagram,
        sampleCreator,
      );
      expect(reel, isNotNull);
      expect(reel!.externalId, 'C8qY9X0pQZ1');
      expect(reel.embedUrl, 'https://www.instagram.com/reel/C8qY9X0pQZ1/embed/');

      final post = SocialSyncService.parseMediaFromUrl(
        'https://www.instagram.com/p/D1abcXYZ987/',
        SocialPlatform.instagram,
        sampleCreator,
      );
      expect(post, isNotNull);
      expect(post!.externalId, 'D1abcXYZ987');
      expect(post.embedUrl, 'https://www.instagram.com/p/D1abcXYZ987/embed/');
    });

    test('parses YouTube Shorts, watch, and youtu.be URLs with hqdefault thumbnail', () {
      final ytShort = SocialSyncService.parseMediaFromUrl(
        'https://youtube.com/shorts/dQw4w9WgXcQ?feature=share',
        SocialPlatform.youtube,
        sampleCreator,
      );
      expect(ytShort, isNotNull);
      expect(ytShort!.externalId, 'dQw4w9WgXcQ');
      expect(ytShort.thumbnailUrl, 'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg');

      final youtuBe = SocialSyncService.parseMediaFromUrl(
        'https://youtu.be/kJQP7kiw5Fk',
        SocialPlatform.youtube,
        sampleCreator,
      );
      expect(youtuBe, isNotNull);
      expect(youtuBe!.externalId, 'kJQP7kiw5Fk');
    });

    test('parses LinkedIn, Facebook, and X URLs cleanly', () {
      final li = SocialSyncService.parseMediaFromUrl(
        'https://www.linkedin.com/posts/test_ugcPost-71649283749102847-abcd',
        SocialPlatform.linkedin,
        sampleCreator,
      );
      expect(li, isNotNull);
      expect(li!.externalId, 'urn:li:activity:71649283749102847');

      final fb = SocialSyncService.parseMediaFromUrl(
        'https://www.facebook.com/reel/10158000000000009',
        SocialPlatform.facebook,
        sampleCreator,
      );
      expect(fb, isNotNull);
      expect(fb!.externalId, '10158000000000009');
      expect(fb.embedUrl, contains('plugins/video.php'));

      final tw = SocialSyncService.parseMediaFromUrl(
        'https://x.com/testcreator/status/1759283749123',
        SocialPlatform.twitter,
        sampleCreator,
      );
      expect(tw, isNotNull);
      expect(tw!.externalId, '1759283749123');
    });

    test('prioritizes optional featured URL and excludes dead/broken default placeholders', () {
      final withFeatured = sampleCreator.copyWith(
        socialLinks: {
          ...sampleCreator.socialLinks,
          'featured_ig': 'https://www.instagram.com/reel/CUSTOMREEL99/',
        },
      );
      final feed = SocialSyncService.buildMediaFeedForCreator(withFeatured);
      final updatedCreator = withFeatured.copyWith(mediaFeed: feed);

      expect(updatedCreator.topInstagramReel, isNotNull);
      expect(updatedCreator.topInstagramReel!.externalId, 'CUSTOMREEL99');
      expect(updatedCreator.topYouTubeVideo, isNotNull);
      expect(updatedCreator.topFacebookPost, isNull);
      expect(updatedCreator.topLinkedInPost, isNull);
      expect(updatedCreator.topTwitterPost, isNull);

      final defaultOnlyFeed = SocialSyncService.buildMediaFeedForCreator(sampleCreator);
      expect(defaultOnlyFeed.every(SocialSyncService.isEmbeddableMedia), isTrue);
      expect(
        SocialSyncService.availablePlatformsFor(defaultOnlyFeed),
        equals([SocialPlatform.youtube]),
      );
    });

    test('validates verification code, verified status, and unique handle normalization', () {
      expect(sampleCreator.isChannelVerified, isFalse);
      expect(sampleCreator.verificationCode, startsWith('PULSE-'));

      final verified = sampleCreator.copyWith(
        socialLinks: {
          ...sampleCreator.socialLinks,
          'verified_yt': 'oauth',
        },
      );
      expect(verified.isChannelVerified, isTrue);
      expect(verified.verificationMethodFor(SocialPlatform.youtube), 'oauth');

      expect(
        SupabaseService.normalizeSocialHandle('https://instagram.com/AanyaBites/?igsh=123'),
        'aanyabites',
      );
      expect(
        SupabaseService.normalizeSocialHandle('https://youtube.com/@RohanTechPune/'),
        'rohantechpune',
      );
      expect(
        SupabaseService.normalizeSocialHandle('https://instagram.com/creator'),
        '',
      );
    });
  });
}
