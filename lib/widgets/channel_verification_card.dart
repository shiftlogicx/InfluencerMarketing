import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/influencer.dart';
import '../models/platform_media.dart';
import '../services/social_verification_service.dart';
import '../services/web_auth_bridge.dart';
import '../theme/app_theme.dart';

class ChannelVerificationCard extends StatefulWidget {
  final Influencer creator;
  final Map<SocialPlatform, TextEditingController> profileControllers;
  final void Function(
    SocialPlatform platform,
    String method,
    String? resolvedProfileUrl,
    String? resolvedFollowerMetric,
  ) onVerified;

  const ChannelVerificationCard({
    super.key,
    required this.creator,
    required this.profileControllers,
    required this.onVerified,
  });

  @override
  State<ChannelVerificationCard> createState() => _ChannelVerificationCardState();
}

class _ChannelVerificationCardState extends State<ChannelVerificationCard> {
  SocialPlatform? _busyPlatform;
  String? _statusMessage;
  bool _statusIsError = false;
  final TextEditingController _tweetUrlController = TextEditingController();
  bool _showTweetVerifyBox = false;

  @override
  void dispose() {
    _tweetUrlController.dispose();
    super.dispose();
  }

  Future<void> _verifyBio(SocialPlatform platform) async {
    final urlText = widget.profileControllers[platform]?.text.trim() ?? '';
    setState(() {
      _busyPlatform = platform;
      _statusMessage = null;
    });

    final result = await SocialVerificationService.verifyViaBioCode(
      creator: widget.creator,
      platform: platform,
      profileUrl: urlText,
    );

    if (!mounted) return;
    setState(() {
      _busyPlatform = null;
      _statusMessage = result.message;
      _statusIsError = !result.verified;
    });

    if (result.verified) {
      widget.onVerified(
        platform,
        'bio_code',
        result.resolvedProfileUrl,
        result.resolvedFollowerMetric,
      );
    }
  }

  Future<void> _connectOAuth(SocialPlatform platform) async {
    setState(() {
      _busyPlatform = platform;
      _statusMessage = null;
    });

    final result = await SocialVerificationService.connectViaOAuth(
      creator: widget.creator,
      platform: platform,
    );

    if (!mounted) return;
    setState(() {
      _busyPlatform = null;
      _statusMessage = result.message;
      _statusIsError = !result.verified;
    });

    if (result.verified) {
      widget.onVerified(
        platform,
        'oauth',
        result.resolvedProfileUrl,
        result.resolvedFollowerMetric,
      );
    }
  }

  void _openInstagramDm() {
    final code = widget.creator.verificationCode;
    Clipboard.setData(ClipboardData(text: code));
    WebAuthBridge.openExternalUrl(SocialVerificationService.officialInstagramDmUrl);
    setState(() {
      _statusMessage =
          'Copied "$code" & opened Instagram DM to @${SocialVerificationService.officialInstagramHandle}. Paste & send the DM, then tap Check DM.';
      _statusIsError = false;
    });
  }

  Future<void> _checkInstagramDm() async {
    setState(() {
      _busyPlatform = SocialPlatform.instagram;
      _statusMessage = null;
    });

    final result = await SocialVerificationService.checkInstagramDmStatus(
      creator: widget.creator,
    );

    if (!mounted) return;
    setState(() {
      _busyPlatform = null;
      _statusMessage = result.message;
      _statusIsError = !result.verified;
    });

    if (result.verified) {
      widget.onVerified(
        SocialPlatform.instagram,
        result.method,
        result.resolvedProfileUrl,
        result.resolvedFollowerMetric,
      );
    }
  }

  void _openTweetComposer() {
    final code = widget.creator.verificationCode;
    final intentText = Uri.encodeComponent('Verifying my creator profile on influencer.io $code');
    Clipboard.setData(ClipboardData(text: code));
    WebAuthBridge.openExternalUrl('https://x.com/intent/tweet?text=$intentText');
    setState(() {
      _showTweetVerifyBox = true;
      _statusMessage = 'Opened X composer with "$code". Post the Tweet, then paste its link below and click Verify Tweet.';
      _statusIsError = false;
    });
  }

  Future<void> _verifyTweetOEmbed() async {
    final declaredXUrl = widget.profileControllers[SocialPlatform.twitter]?.text.trim() ?? '';
    setState(() {
      _busyPlatform = SocialPlatform.twitter;
      _statusMessage = null;
    });

    final result = await SocialVerificationService.verifyTwitterViaTweetOEmbed(
      creator: widget.creator,
      tweetUrl: _tweetUrlController.text.trim(),
      declaredProfileUrl: declaredXUrl,
    );

    if (!mounted) return;
    setState(() {
      _busyPlatform = null;
      _statusMessage = result.message;
      _statusIsError = !result.verified;
    });

    if (result.verified) {
      setState(() => _showTweetVerifyBox = false);
      widget.onVerified(
        SocialPlatform.twitter,
        result.method,
        result.resolvedProfileUrl,
        result.resolvedFollowerMetric,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final creator = widget.creator;
    final code = creator.verificationCode;
    final isVerified = creator.isChannelVerified;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF14141D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isVerified
              ? AppTheme.appleGreen.withValues(alpha: 0.45)
              : AppTheme.appleGold.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isVerified ? Icons.verified_user : Icons.shield_outlined,
                color: isVerified ? AppTheme.appleGreen : AppTheme.appleGold,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isVerified
                          ? "Channel Ownership Verified"
                          : "Verify Channel Ownership for Verified Badge",
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isVerified
                          ? "Your profile qualifies for the Verified Badge & priority placement in top Paid/Gold feeds."
                          : "Verify your Instagram via DM to @${SocialVerificationService.officialInstagramHandle}, connect YouTube, or add your 1-time code to unlock the Verified Badge.",
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isVerified
                      ? AppTheme.appleGreen.withValues(alpha: 0.16)
                      : AppTheme.appleGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isVerified ? "VERIFIED" : "UNVERIFIED",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isVerified ? AppTheme.appleGreen : AppTheme.appleGold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 1-Time Bio Verification Code strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C28),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Row(
              children: [
                const Text(
                  "Verification Code:",
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                SelectableText(
                  code,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.appleGold,
                    letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppTheme.appleBlue,
                        content: Text("Copied $code — DM it to @${SocialVerificationService.officialInstagramHandle} on Instagram (or paste in bio for YT/X)."),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 14),
                  label: const Text("Copy Code", style: TextStyle(fontSize: 11.5)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.appleBlue,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Platform rows
          ...[
            SocialPlatform.instagram,
            SocialPlatform.youtube,
            SocialPlatform.facebook,
            SocialPlatform.linkedin,
            SocialPlatform.twitter,
          ].map((platform) {
            final method = creator.verificationMethodFor(platform);
            final verified = method != null;
            final isBusy = _busyPlatform == platform;
            final supportsOAuth = platform != SocialPlatform.twitter;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF101017),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: verified
                      ? AppTheme.appleGreen.withValues(alpha: 0.35)
                      : AppTheme.borderFaint,
                ),
              ),
              child: Row(
                children: [
                  Text(platform.iconEmoji, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          platform.displayName,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                        Text(
                          verified
                              ? "Verified via ${method == 'oauth' ? 'connected account' : (method == 'ig_dm' ? 'Instagram DM' : (method == 'tweet_oembed' ? 'public X post' : 'bio code'))}"
                              : "Pending ownership check",
                          style: TextStyle(
                            fontSize: 10.5,
                            color: verified ? AppTheme.appleGreen : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isBusy)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.appleBlue),
                    )
                  else ...[
                    if (platform == SocialPlatform.instagram) ...[
                      OutlinedButton(
                        onPressed: _openInstagramDm,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.appleGold,
                          side: BorderSide(color: AppTheme.appleGold.withValues(alpha: 0.6)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        child: Text("DM @${SocialVerificationService.officialInstagramHandle}", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: _checkInstagramDm,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppTheme.borderSubtle),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        child: const Text("Check DM", style: TextStyle(fontSize: 11)),
                      ),
                    ] else if (platform == SocialPlatform.twitter) ...[
                      OutlinedButton(
                        onPressed: _openTweetComposer,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.appleGold,
                          side: BorderSide(color: AppTheme.appleGold.withValues(alpha: 0.6)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        child: const Text("Post Code on X", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: () {
                          setState(() => _showTweetVerifyBox = !_showTweetVerifyBox);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppTheme.borderSubtle),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        child: Text(_showTweetVerifyBox ? "Hide" : "Verify Tweet", style: const TextStyle(fontSize: 11)),
                      ),
                    ] else
                      OutlinedButton(
                        onPressed: () => _verifyBio(platform),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppTheme.borderSubtle),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        child: const Text("Verify Bio Code", style: TextStyle(fontSize: 11)),
                      ),
                    if (supportsOAuth) ...[
                      const SizedBox(width: 6),
                      ElevatedButton(
                        onPressed: () => _connectOAuth(platform),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: platform == SocialPlatform.youtube
                              ? AppTheme.appleBlue
                              : const Color(0xFF232333),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        child: Text(
                          verified && method == 'oauth' ? "Connected ✓" : "Connect",
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            );
          }),

          if (_showTweetVerifyBox) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tweetUrlController,
                    decoration: const InputDecoration(
                      labelText: "Paste Public Tweet URL with Verification Code",
                      hintText: "https://x.com/handle/status/...",
                      prefixIcon: Icon(Icons.link, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _busyPlatform == SocialPlatform.twitter ? null : _verifyTweetOEmbed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.appleBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  child: const Text("Verify Tweet", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          if (_statusMessage != null) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (_statusIsError ? AppTheme.appleOrange : AppTheme.appleGreen).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: (_statusIsError ? AppTheme.appleOrange : AppTheme.appleGreen).withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                _statusMessage!,
                style: TextStyle(
                  fontSize: 11.5,
                  color: _statusIsError ? AppTheme.appleOrange : AppTheme.appleGreen,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
