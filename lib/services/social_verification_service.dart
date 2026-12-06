import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/influencer.dart';
import '../models/platform_media.dart';
import 'supabase_service.dart';
import 'web_auth_bridge.dart';

class ChannelVerificationResult {
  final bool verified;
  final SocialPlatform platform;
  final String method; // 'bio_code' | 'oauth' | ''
  final String message;
  final String? reason;
  final String? resolvedProfileUrl;
  final String? resolvedFollowerMetric;

  const ChannelVerificationResult({
    required this.verified,
    required this.platform,
    required this.method,
    required this.message,
    this.reason,
    this.resolvedProfileUrl,
    this.resolvedFollowerMetric,
  });
}

class SocialVerificationService {
  // Optional OAuth client IDs and official IG DM handle passed via --dart-define
  static const String metaAppId = String.fromEnvironment('META_APP_ID', defaultValue: '');
  static const String linkedinClientId = String.fromEnvironment('LINKEDIN_CLIENT_ID', defaultValue: '');
  static const String officialInstagramHandle = String.fromEnvironment(
    'OFFICIAL_IG_HANDLE',
    defaultValue: 'influencerpulse',
  );

  static String get officialInstagramDmUrl => 'https://ig.me/m/$officialInstagramHandle';

  /// Ensures `verification_code` is persisted in Supabase before the creator DMs `@influencerpulse`,
  /// then checks whether `instagram-dm-webhook` has marked `verified_ig = "ig_dm"`.
  static Future<ChannelVerificationResult> checkInstagramDmStatus({
    required Influencer creator,
  }) async {
    try {
      // Ensure DB row holds the creator's verification_code so webhook can match it
      await SupabaseService.saveInfluencer(creator, isOnboarded: true);

      final res = await http.get(
        Uri.parse(
          "${SupabaseService.url}/rest/v1/users_influencer?id=eq.${Uri.encodeComponent(creator.id)}&select=social_links&limit=1",
        ),
        headers: {
          "apikey": SupabaseService.apiKey,
          "Authorization": "Bearer ${SupabaseService.apiKey}",
        },
      );

      if (res.statusCode == 200) {
        final List<dynamic> rows = jsonDecode(res.body);
        if (rows.isNotEmpty) {
          final social = rows[0]['social_links'];
          if (social is Map) {
            final method = social['verified_ig']?.toString() ?? '';
            if (method.isNotEmpty) {
              return ChannelVerificationResult(
                verified: true,
                platform: SocialPlatform.instagram,
                method: method,
                resolvedProfileUrl: social['ig']?.toString(),
                message: 'Confirmed! Your Instagram ownership is verified via DM.',
              );
            }
          }
        }
      }

      return ChannelVerificationResult(
        verified: false,
        platform: SocialPlatform.instagram,
        method: 'ig_dm',
        reason: 'awaiting_dm',
        message:
            'No matching DM received yet. Send "${creator.verificationCode}" to @$officialInstagramHandle on Instagram, then tap Check DM Status.',
      );
    } catch (e) {
      return ChannelVerificationResult(
        verified: false,
        platform: SocialPlatform.instagram,
        method: 'ig_dm',
        reason: 'network_error',
        message: 'Could not check DM verification status: $e',
      );
    }
  }

  /// Verifies channel ownership by checking for the creator's unique PULSE-XXXX code
  /// inside their public social bio via the `verify-social-ownership` Edge Function.
  static Future<ChannelVerificationResult> verifyViaBioCode({
    required Influencer creator,
    required SocialPlatform platform,
    required String profileUrl,
  }) async {
    final trimmedUrl = profileUrl.trim();
    if (trimmedUrl.isEmpty) {
      return ChannelVerificationResult(
        verified: false,
        platform: platform,
        method: 'bio_code',
        reason: 'missing_url',
        message: 'Enter your ${platform.displayName} profile URL first.',
      );
    }

    try {
      final data = await _postVerifyEdgeFunction({
        "action": "verify_bio_code",
        "influencer_id": creator.id,
        "platform": platform.name,
        "profile_url": trimmedUrl,
        "code": creator.verificationCode,
      });

      if (data['verified'] == true) {
        return ChannelVerificationResult(
          verified: true,
          platform: platform,
          method: 'bio_code',
          resolvedProfileUrl: data['profile_url']?.toString() ?? trimmedUrl,
          message: data['message']?.toString() ??
              'Verified! Found ${creator.verificationCode} in your ${platform.displayName} bio.',
        );
      }

      return ChannelVerificationResult(
        verified: false,
        platform: platform,
        method: 'bio_code',
        reason: data['reason']?.toString() ?? 'verification_failed',
        message: data['message']?.toString() ??
            'Could not find "${creator.verificationCode}" in your public ${platform.displayName} bio.',
      );
    } catch (e) {
      return ChannelVerificationResult(
        verified: false,
        platform: platform,
        method: 'bio_code',
        reason: 'network_error',
        message: 'Bio check request failed: $e',
      );
    }
  }

  /// Verifies X (Twitter) ownership via free public `publish.twitter.com/oembed` Tweet lookup.
  static Future<ChannelVerificationResult> verifyTwitterViaTweetOEmbed({
    required Influencer creator,
    required String tweetUrl,
    required String declaredProfileUrl,
  }) async {
    final trimmed = tweetUrl.trim();
    if (trimmed.isEmpty) {
      return const ChannelVerificationResult(
        verified: false,
        platform: SocialPlatform.twitter,
        method: 'tweet_oembed',
        reason: 'missing_url',
        message: 'Paste your public Tweet URL containing the verification code first.',
      );
    }

    try {
      final data = await _postVerifyEdgeFunction({
        "action": "verify_x_tweet_oembed",
        "influencer_id": creator.id,
        "platform": SocialPlatform.twitter.name,
        "tweet_url": trimmed,
        "profile_url": declaredProfileUrl.trim(),
        "code": creator.verificationCode,
      });

      if (data['verified'] == true) {
        return ChannelVerificationResult(
          verified: true,
          platform: SocialPlatform.twitter,
          method: 'tweet_oembed',
          resolvedProfileUrl: data['profile_url']?.toString(),
          message: data['message']?.toString() ?? 'Verified X ownership via public Tweet oEmbed!',
        );
      }

      return ChannelVerificationResult(
        verified: false,
        platform: SocialPlatform.twitter,
        method: 'tweet_oembed',
        reason: data['reason']?.toString() ?? 'verification_failed',
        message: data['message']?.toString() ?? 'Could not verify the Tweet URL via X oEmbed.',
      );
    } catch (e) {
      return ChannelVerificationResult(
        verified: false,
        platform: SocialPlatform.twitter,
        method: 'tweet_oembed',
        reason: 'network_error',
        message: 'Tweet verification failed: $e',
      );
    }
  }

  static Future<Map<String, dynamic>> _postVerifyEdgeFunction(Map<String, dynamic> payload) async {
    final res = await http.post(
      Uri.parse("${SupabaseService.url}/functions/v1/verify-social-ownership"),
      headers: {
        "apikey": SupabaseService.apiKey,
        "Authorization": "Bearer ${SupabaseService.apiKey}",
        "Content-Type": "application/json",
      },
      body: jsonEncode(payload),
    );
    if (res.statusCode == 404) {
      return {
        "verified": false,
        "reason": "edge_function_not_deployed",
        "message": "Verification Edge Function (`verify-social-ownership`) is not deployed yet on Supabase.",
      };
    }
    return res.body.isNotEmpty ? (jsonDecode(res.body) as Map<String, dynamic>) : {};
  }

  /// Launches real OAuth ownership verification for supported social channels.
  /// - YouTube uses Firebase GoogleAuthProvider (`youtube.readonly` scope) directly in browser.
  /// - Instagram / Facebook / LinkedIn launch OAuth popups when App IDs are configured.
  static Future<ChannelVerificationResult> connectViaOAuth({
    required Influencer creator,
    required SocialPlatform platform,
  }) async {
    if (platform == SocialPlatform.youtube) {
      return _connectYouTubeOAuth(creator);
    }

    if (platform == SocialPlatform.instagram || platform == SocialPlatform.facebook) {
      if (metaAppId.isEmpty) {
        return ChannelVerificationResult(
          verified: false,
          platform: platform,
          method: 'oauth',
          reason: 'config_required',
          message:
              '${platform.displayName} OAuth requires META_APP_ID (--dart-define=META_APP_ID=...) and Meta App Review. Use Bio Code verification or YouTube OAuth right now.',
        );
      }

      final redirectUri = Uri.base.origin;
      final scope = platform == SocialPlatform.instagram
          ? 'instagram_basic,pages_show_list'
          : 'pages_show_list,pages_read_engagement';
      final authUrl =
          'https://www.facebook.com/v19.0/dialog/oauth?client_id=$metaAppId&redirect_uri=${Uri.encodeComponent(redirectUri)}&scope=$scope&response_type=code';

      final popupRes = await WebAuthBridge.triggerSocialOAuthPopup(authUrl);
      if (!popupRes.isSuccess || popupRes.code.isEmpty) {
        return ChannelVerificationResult(
          verified: false,
          platform: platform,
          method: 'oauth',
          reason: 'cancelled',
          message: popupRes.errorMessage ?? '${platform.displayName} OAuth cancelled.',
        );
      }

      return _exchangeCodeOnBackend(
        creator: creator,
        platform: platform,
        code: popupRes.code,
        redirectUri: redirectUri,
      );
    }

    if (platform == SocialPlatform.linkedin) {
      if (linkedinClientId.isEmpty) {
        return ChannelVerificationResult(
          verified: false,
          platform: platform,
          method: 'oauth',
          reason: 'config_required',
          message:
              'LinkedIn OAuth requires LINKEDIN_CLIENT_ID configured. Use Bio Code verification instead.',
        );
      }

      final redirectUri = Uri.base.origin;
      final authUrl =
          'https://www.linkedin.com/oauth/v2/authorization?response_type=code&client_id=$linkedinClientId&redirect_uri=${Uri.encodeComponent(redirectUri)}&scope=openid%20profile';

      final popupRes = await WebAuthBridge.triggerSocialOAuthPopup(authUrl);
      if (!popupRes.isSuccess || popupRes.code.isEmpty) {
        return ChannelVerificationResult(
          verified: false,
          platform: platform,
          method: 'oauth',
          reason: 'cancelled',
          message: popupRes.errorMessage ?? 'LinkedIn OAuth cancelled.',
        );
      }

      return _exchangeCodeOnBackend(
        creator: creator,
        platform: platform,
        code: popupRes.code,
        redirectUri: redirectUri,
      );
    }

    return ChannelVerificationResult(
      verified: false,
      platform: platform,
      method: 'oauth',
      reason: 'unsupported',
      message: 'Use Bio Code verification for ${platform.displayName}.',
    );
  }

  static Future<ChannelVerificationResult> _connectYouTubeOAuth(Influencer creator) async {
    final oauthRes = await WebAuthBridge.triggerYouTubeChannelOAuth();
    if (!oauthRes.isSuccess || oauthRes.accessToken.isEmpty) {
      return ChannelVerificationResult(
        verified: false,
        platform: SocialPlatform.youtube,
        method: 'oauth',
        reason: 'oauth_cancelled',
        message: oauthRes.errorMessage ?? 'YouTube OAuth sign-in was cancelled.',
      );
    }

    try {
      // Query Google YouTube Data API directly using the verified OAuth token
      final ytRes = await http.get(
        Uri.parse('https://www.googleapis.com/youtube/v3/channels?part=snippet,statistics&mine=true'),
        headers: {'Authorization': 'Bearer ${oauthRes.accessToken}'},
      );

      final Map<String, dynamic> ytJson =
          ytRes.body.isNotEmpty ? (jsonDecode(ytRes.body) as Map<String, dynamic>) : {};
      final items = ytJson['items'];

      if (ytRes.statusCode != 200 || items is! List || items.isEmpty) {
        return ChannelVerificationResult(
          verified: false,
          platform: SocialPlatform.youtube,
          method: 'oauth',
          reason: 'no_channel',
          message: ytJson['error']?['message']?.toString() ??
              'No active YouTube channel was found on that Google account.',
        );
      }

      final channel = items[0] as Map<String, dynamic>;
      final snippet = (channel['snippet'] as Map<String, dynamic>?) ?? {};
      final stats = (channel['statistics'] as Map<String, dynamic>?) ?? {};
      final customUrl = snippet['customUrl']?.toString() ?? '';
      final channelId = channel['id']?.toString() ?? '';
      final channelTitle = snippet['title']?.toString() ?? 'YouTube Channel';
      final channelUrl = customUrl.isNotEmpty
          ? 'https://www.youtube.com/$customUrl'
          : 'https://www.youtube.com/channel/$channelId';
      final subsFormatted = _formatCompactCount(stats['subscriberCount']?.toString());

      return ChannelVerificationResult(
        verified: true,
        platform: SocialPlatform.youtube,
        method: 'oauth',
        resolvedProfileUrl: channelUrl,
        resolvedFollowerMetric: subsFormatted,
        message: 'Verified "$channelTitle" ($subsFormatted subscribers) via YouTube OAuth!',
      );
    } catch (e) {
      return ChannelVerificationResult(
        verified: false,
        platform: SocialPlatform.youtube,
        method: 'oauth',
        reason: 'network_error',
        message: 'Failed to read YouTube channel after OAuth: $e',
      );
    }
  }

  static Future<ChannelVerificationResult> _exchangeCodeOnBackend({
    required Influencer creator,
    required SocialPlatform platform,
    required String code,
    required String redirectUri,
  }) async {
    try {
      final data = await _postVerifyEdgeFunction({
        "action": "exchange_oauth_code",
        "influencer_id": creator.id,
        "platform": platform.name,
        "code": code,
        "redirect_uri": redirectUri,
      });
      if (data['verified'] == true) {
        return ChannelVerificationResult(
          verified: true,
          platform: platform,
          method: 'oauth',
          message: data['message']?.toString() ?? 'Verified ${platform.displayName} via OAuth.',
        );
      }
      return ChannelVerificationResult(
        verified: false,
        platform: platform,
        method: 'oauth',
        reason: data['reason']?.toString() ?? 'exchange_failed',
        message: data['message']?.toString() ?? 'OAuth exchange failed on server.',
      );
    } catch (e) {
      return ChannelVerificationResult(
        verified: false,
        platform: platform,
        method: 'oauth',
        reason: 'network_error',
        message: 'OAuth verification error: $e',
      );
    }
  }

  static String _formatCompactCount(String? raw) {
    final n = int.tryParse(raw ?? '') ?? 0;
    if (n <= 0) return '1K';
    if (n >= 1000000) {
      return '${(n / 1000000).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}M';
    }
    if (n >= 1000) {
      return '${(n / 1000).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}K';
    }
    return n.toString();
  }
}
