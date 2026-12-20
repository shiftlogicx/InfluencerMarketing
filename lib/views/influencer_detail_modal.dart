import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/influencer.dart';
import '../models/platform_media.dart';
import '../services/app_state.dart';
import '../services/inquiry_bridge_service.dart';
import '../theme/app_theme.dart';
import '../widgets/inquiry_composer_dialog.dart';
import '../widgets/universal_media_player.dart';
import '../widgets/universal_media_thumbnail.dart';

class InfluencerDetailModal extends StatefulWidget {
  final Influencer influencer;
  final AppState appState;

  const InfluencerDetailModal({
    super.key,
    required this.influencer,
    required this.appState,
  });

  static void show(BuildContext context, Influencer influencer, AppState appState) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: InfluencerDetailModal(influencer: influencer, appState: appState),
      ),
    );
  }

  @override
  State<InfluencerDetailModal> createState() => _InfluencerDetailModalState();
}

class _InfluencerDetailModalState extends State<InfluencerDetailModal> {
  int _selectedPhotoIdx = 0;
  PlatformMedia? _activeMedia;
  SocialPlatform? _platformFilter;

  @override
  void initState() {
    super.initState();
    final creator = widget.influencer;
    _activeMedia = creator.topInstagramReel ??
        (creator.mediaFeed.isNotEmpty ? creator.mediaFeed.first : null);
  }

  @override
  Widget build(BuildContext context) {
    final creator = widget.influencer;
    final isUnlocked = widget.appState.isCreatorUnlocked(creator.id);
    final isBurgundy = creator.isBurgundy;
    final isGold = creator.isGold;

    final screenHeight = MediaQuery.of(context).size.height;
    final filteredMedia = _platformFilter == null
        ? creator.mediaFeed
        : creator.mediaFeed.where((m) => m.platform == _platformFilter).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.94,
        maxWidth: 620, // Clean Apple sheet proportions with room for media player
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF111116),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isBurgundy
              ? AppTheme.royalBurgundy.withValues(alpha: 0.6)
              : (isGold ? AppTheme.appleGold.withValues(alpha: 0.5) : AppTheme.borderSubtle),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black87,
            blurRadius: 40,
            spreadRadius: 8,
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [
            // Header Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF16161E),
                border: Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: NetworkImage(
                      creator.portfolioImages.isNotEmpty
                          ? creator.portfolioImages[0]
                          : "https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80",
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                creator.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (creator.isChannelVerified) ...[
                              const SizedBox(width: 6),
                              const Tooltip(
                                message: "Channel ownership verified",
                                child: Icon(Icons.verified, size: 16, color: AppTheme.appleGreen),
                              ),
                            ],
                            const SizedBox(width: 8),
                            if (isBurgundy)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.royalBurgundy,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text("BURGUNDY VIP", style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white)),
                              )
                            else if (isGold)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.appleGold,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text("GOLD", style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.black)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "${creator.category} • ${creator.city}, ${creator.state}",
                          style: const TextStyle(fontSize: 12, color: AppTheme.appleBlue, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cross-Platform Reach Bar
                    _buildAudienceMetricsBar(creator),

                    const SizedBox(height: 16),

                    // Featured Active Player
                    if (_activeMedia != null) ...[
                      Row(
                        children: [
                          const Icon(Icons.play_circle_outline, size: 15, color: AppTheme.appleBlue),
                          const SizedBox(width: 6),
                          Text(
                            "LIVE STREAM: ${_activeMedia!.platform.displayName.toUpperCase()} ${_activeMedia!.platform.shortName.toUpperCase()}",
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white70,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      UniversalMediaPlayer(
                        media: _activeMedia!,
                        height: 320,
                        autoPlay: true,
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Platform Filter Tabs
                    _buildPlatformFilterTabs(creator),

                    const SizedBox(height: 12),

                    // Extended 5-10 Content Showcase Grid
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Extended Content Showcase (${filteredMedia.length} videos)",
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          "Click any to stream",
                          style: TextStyle(fontSize: 11, color: Color(0xFF8E8E93)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (filteredMedia.isNotEmpty) ...[
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredMedia.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.25,
                        ),
                        itemBuilder: (ctx, idx) {
                          final item = filteredMedia[idx];
                          final isSelected = _activeMedia?.id == item.id;
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: UniversalMediaThumbnail(
                              media: item,
                              isSelected: isSelected,
                              onTap: () {
                                setState(() => _activeMedia = item);
                              },
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Quick Stats Grid
                    _buildStatsGrid(creator),

                    const SizedBox(height: 18),

                    // Creator Overview & Bio
                    const Text(
                      "About the Creator",
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      creator.bio.isNotEmpty
                          ? creator.bio
                          : "Professional regional content creator specializing in engaging reels, authentic stories, and audience conversions.",
                      style: const TextStyle(fontSize: 13, color: Color(0xFFD1D1D6), height: 1.45),
                    ),

                    const SizedBox(height: 18),

                    // Past Brand Collaborations
                    if (creator.collabs.isNotEmpty) ...[
                      const Text(
                        "Verified Past Collaborations",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: creator.collabs.map((collab) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1D1D26),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppTheme.borderSubtle),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.check_circle_outline, size: 12, color: AppTheme.appleGreen),
                                const SizedBox(width: 5),
                                Text(collab, style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Deliverables Rate Card
                    _buildRateCard(creator),

                    const SizedBox(height: 20),

                    // Portfolio Photo Gallery
                    _buildPortfolioSection(creator),

                    const SizedBox(height: 20),

                    // Creator Contact Details Box
                    _buildContactDetailsCard(context, creator, isUnlocked),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudienceMetricsBar(Influencer creator) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF161622),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMetricPill("📷 Instagram", creator.followersCount, AppTheme.appleGold),
          Container(width: 1, height: 22, color: AppTheme.borderSubtle),
          _buildMetricPill("▶️ YouTube", creator.youtubeSubs, const Color(0xFFFF4444)),
          Container(width: 1, height: 22, color: AppTheme.borderSubtle),
          _buildMetricPill("💼 LinkedIn", creator.linkedinConnections, const Color(0xFF0077B5)),
          Container(width: 1, height: 22, color: AppTheme.borderSubtle),
          _buildMetricPill("📘 Facebook", creator.facebookFollowers, const Color(0xFF1877F2)),
          Container(width: 1, height: 22, color: AppTheme.borderSubtle),
          _buildMetricPill("𝕏 Twitter", creator.twitterFollowers, Colors.white),
        ],
      ),
    );
  }

  Widget _buildMetricPill(String label, String value, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93), fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildPlatformFilterTabs(Influencer creator) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(null, "All (${creator.mediaFeed.length})"),
          const SizedBox(width: 6),
          _buildFilterChip(SocialPlatform.instagram, "📷 Reels"),
          const SizedBox(width: 6),
          _buildFilterChip(SocialPlatform.youtube, "▶️ Shorts"),
          const SizedBox(width: 6),
          _buildFilterChip(SocialPlatform.linkedin, "💼 LinkedIn"),
          const SizedBox(width: 6),
          _buildFilterChip(SocialPlatform.facebook, "📘 Facebook"),
          const SizedBox(width: 6),
          _buildFilterChip(SocialPlatform.twitter, "𝕏 Twitter"),
        ],
      ),
    );
  }

  Widget _buildFilterChip(SocialPlatform? platform, String label) {
    final isSelected = _platformFilter == platform;
    return GestureDetector(
      onTap: () {
        setState(() => _platformFilter = platform);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.appleBlue : const Color(0xFF1E1E2A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppTheme.appleBlue : AppTheme.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : Colors.white70,
          ),
        ),
      ),
    );
  }

  Widget _buildRateCard(Influencer creator) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF181824),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Commercial Deliverable Rates",
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 10),
          _buildRateRow("Instagram Reel (30-60s)", "₹${creator.pricePerReel.toInt()}"),
          _buildRateRow("YouTube Short / Integration", "₹${(creator.pricePerReel * 1.4).toInt()}"),
          _buildRateRow("LinkedIn Sponsored Post", "₹${(creator.pricePerReel * 1.2).toInt()}"),
          const Divider(color: AppTheme.borderSubtle, height: 14),
          _buildRateRow(
            "⚡ Omni-Bundle (IG + YT + LinkedIn)",
            "₹${(creator.pricePerReel * 2.8).toInt()}",
            isHighlight: true,
          ),
        ],
      ),
    );
  }

  Widget _buildRateRow(String deliverable, String price, {bool isHighlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            deliverable,
            style: TextStyle(
              fontSize: 11.5,
              color: isHighlight ? AppTheme.appleGold : const Color(0xFFA1A1A6),
              fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          Text(
            price,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isHighlight ? AppTheme.appleGold : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioSection(Influencer creator) {
    final images = creator.portfolioImages;
    if (images.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Photo Portfolio",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: Image.network(
              images[_selectedPhotoIdx.clamp(0, images.length - 1)],
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFF1D1D26),
                child: const Center(child: Icon(Icons.broken_image, color: Colors.white38)),
              ),
            ),
          ),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, idx) {
                final isSelected = _selectedPhotoIdx == idx;
                return GestureDetector(
                  onTap: () => setState(() => _selectedPhotoIdx = idx),
                  child: Container(
                    width: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? AppTheme.appleBlue : AppTheme.borderSubtle,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.network(images[idx], fit: BoxFit.cover),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatsGrid(Influencer creator) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF181822),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCell("Rate per Reel", "₹${creator.pricePerReel.toInt()}", Icons.payments_outlined, AppTheme.appleGold),
          ),
          Container(width: 1, height: 36, color: AppTheme.borderSubtle),
          Expanded(
            child: _buildStatCell("Audience Reach", creator.followersCount, Icons.people_outline, AppTheme.appleBlue),
          ),
          Container(width: 1, height: 36, color: AppTheme.borderSubtle),
          Expanded(
            child: _buildStatCell("Rating", "${creator.rating} ★", Icons.star_border, Colors.amber),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCell(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93), fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildContactDetailsCard(BuildContext context, Influencer creator, bool isUnlocked) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161620),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnlocked ? AppTheme.appleGreen.withValues(alpha: 0.5) : AppTheme.appleBlue.withValues(alpha: 0.4),
          width: 1.2,
        ),
      ),
      child: isUnlocked
          ? _buildUnlockedDetails(context, creator)
          : _buildLockedPreview(context, creator),
    );
  }

  Widget _buildLockedPreview(BuildContext context, Influencer creator) {
    final cleanPhone = creator.contactPrimary.trim();
    final phonePrefix = cleanPhone.length >= 4 ? cleanPhone.substring(0, 4) : "+91 ";
    final phoneRest = cleanPhone.length > 4 ? cleanPhone.substring(4) : "98231 44521";

    final cleanEmail = creator.emailWork.trim();
    final emailPrefix = cleanEmail.isNotEmpty ? cleanEmail.substring(0, cleanEmail.length >= 2 ? 2 : 1) : "c";
    final emailRest = cleanEmail.length > 2 ? cleanEmail.substring(2) : "reator@work.in";

    final igHandle = (creator.socialLinks['ig'] ?? '@creator').trim();
    final igPrefix = igHandle.length >= 3 ? igHandle.substring(0, 3) : "@c";
    final igRest = igHandle.length > 3 ? igHandle.substring(3) : "reator_official";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.lock_outline, color: AppTheme.appleBlue, size: 18),
                SizedBox(width: 8),
                Text(
                  "Creator Contact Details",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ],
            ),
            Text(
              "${creator.city}, ${creator.state}",
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.appleBlue),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          "Send an inquiry to unlock verified WhatsApp, phone, and email details directly.",
          style: TextStyle(fontSize: 12, color: Color(0xFFA1A1A6), height: 1.35),
        ),
        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF1F1F2C),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBlurredFieldRow(Icons.phone_android, "WhatsApp / Mobile", phonePrefix, phoneRest),
              const SizedBox(height: 6),
              _buildBlurredFieldRow(Icons.email_outlined, "Work Email", emailPrefix, emailRest),
              const SizedBox(height: 6),
              _buildBlurredFieldRow(Icons.camera_alt_outlined, "Instagram Handle", igPrefix, igRest),
            ],
          ),
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () {
              InquiryComposerDialog.show(
                context,
                appState: widget.appState,
                creator: creator,
                reelTitle: _activeMedia?.title ?? creator.topInstagramReel?.title,
                onCompleted: () {
                  if (mounted) setState(() {});
                },
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.appleBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.send_rounded, size: 16, color: Colors.white),
                const SizedBox(width: 8),
                const Text(
                  "Send Inquiry • ",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white),
                ),
                Text(
                  "₹49",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.lineThrough,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  "₹0 FREE",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.appleGold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBlurredFieldRow(IconData icon, String label, String visiblePrefix, String blurredRest) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppTheme.appleBlue),
        const SizedBox(width: 8),
        Text("$label: ", style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
        Text(visiblePrefix, style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w600)),
        Flexible(
          child: ClipRect(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
              child: Text(
                blurredRest,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnlockedDetails(BuildContext context, Influencer creator) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle, color: AppTheme.appleGreen, size: 18),
                SizedBox(width: 8),
                Text(
                  "Verified Contact Details",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.appleGreen.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text("INQUIRY SENT", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppTheme.appleGreen)),
            ),
          ],
        ),
        const SizedBox(height: 12),

        _buildDirectContactItem(context, "Primary Phone / WhatsApp", creator.contactPrimary, Icons.phone_android),
        if (creator.contactSecondary.isNotEmpty)
          _buildDirectContactItem(context, "Secondary Phone", creator.contactSecondary, Icons.phone),
        _buildDirectContactItem(context, "Work / Agency Email", creator.emailWork, Icons.business_center_outlined),
        _buildDirectContactItem(context, "Personal Email", creator.emailPersonal, Icons.email_outlined),

        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  InquiryBridgeService.openBrandedWhatsAppChat(
                    creator: creator,
                    brand: widget.appState.brandUser,
                    dealRef: widget.appState.getDealRefFor(creator.id),
                    reelTitle: _activeMedia?.title ?? creator.topInstagramReel?.title,
                  );
                },
                icon: const Icon(Icons.chat_bubble_outline, size: 15),
                label: const Text("Chat on WhatsApp", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.appleGreen,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  InquiryBridgeService.copyIgBriefAndOpenInstagram(
                    context: context,
                    creator: creator,
                    brand: widget.appState.brandUser,
                    dealRef: widget.appState.getDealRefFor(creator.id),
                    reelTitle: _activeMedia?.title ?? creator.topInstagramReel?.title,
                  );
                },
                icon: const Icon(Icons.camera_alt_outlined, size: 14),
                label: const Text("Copy IG DM Brief", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.appleGold,
                  side: BorderSide(color: AppTheme.appleGold.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
          ],
        ),

        if (creator.socialLinks.entries.any((e) =>
            !e.key.startsWith('featured_') &&
            !e.key.startsWith('verified_') &&
            e.key != 'verification_code' &&
            e.value.trim().isNotEmpty)) ...[
          const SizedBox(height: 8),
          const Divider(color: AppTheme.borderSubtle, height: 1),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: creator.socialLinks.entries
                .where((entry) =>
                    !entry.key.startsWith('featured_') &&
                    !entry.key.startsWith('verified_') &&
                    entry.key != 'verification_code' &&
                    entry.value.trim().isNotEmpty)
                .map((entry) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF22222E),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("${entry.key.toUpperCase()}: ", style: const TextStyle(fontSize: 11, color: AppTheme.appleBlue, fontWeight: FontWeight.w700)),
                    SelectableText(entry.value, style: const TextStyle(fontSize: 11, color: Colors.white)),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildDirectContactItem(BuildContext context, String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppTheme.appleGreen),
          const SizedBox(width: 8),
          Text("$label: ", style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy, size: 14, color: Colors.white54),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: "Copy $label",
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: AppTheme.appleGreen,
                  content: Text("Copied $label: $value", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
