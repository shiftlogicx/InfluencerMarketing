import 'package:flutter/material.dart';
import '../models/influencer.dart';
import '../models/platform_media.dart';
import '../services/app_state.dart';
import '../services/social_sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/inquiry_composer_dialog.dart';
import '../widgets/universal_media_player.dart';
import '../widgets/universal_media_thumbnail.dart';

class OmniChannelInspectorView extends StatefulWidget {
  final Influencer influencer;
  final AppState appState;
  final VoidCallback? onClose;

  const OmniChannelInspectorView({
    super.key,
    required this.influencer,
    required this.appState,
    this.onClose,
  });

  @override
  State<OmniChannelInspectorView> createState() => _OmniChannelInspectorViewState();
}

class _OmniChannelInspectorViewState extends State<OmniChannelInspectorView> {
  SocialPlatform? _selectedPlatformFilter; // null = All platforms

  @override
  Widget build(BuildContext context) {
    final creator = widget.influencer;
    final state = widget.appState;
    final activeMedia = state.activePlayingMedia ??
        creator.topInstagramReel ??
        (creator.mediaFeed.isNotEmpty ? creator.mediaFeed.first : null);

    final filteredMedia = _selectedPlatformFilter == null
        ? creator.mediaFeed
        : creator.mediaFeed.where((m) => m.platform == _selectedPlatformFilter).toList();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111116),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderSubtle, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            // Header Bar
            _buildHeader(creator),

            // Scrollable Inspector Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cross-Platform Reach Bar
                    _buildAudienceMetricsBar(creator),

                    const SizedBox(height: 12),

                    // Dynamic Sync Status Bar
                    _buildSyncStatusBar(creator, state),

                    const SizedBox(height: 14),

                    // Featured Active Player
                    if (activeMedia != null) ...[
                      const Row(
                        children: [
                          Icon(Icons.play_circle_outline, size: 15, color: AppTheme.appleBlue),
                          SizedBox(width: 6),
                          Text(
                            "NOW PLAYING",
                            style: TextStyle(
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
                        media: activeMedia,
                        height: 320,
                        autoPlay: true,
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Platform Filter Tabs
                    _buildPlatformFilterTabs(creator),

                    const SizedBox(height: 12),

                    // 5-10 Content Showcase Grid
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Content Showcase (${filteredMedia.length} videos & posts)",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          "Click to stream",
                          style: TextStyle(fontSize: 10, color: Color(0xFF8E8E93)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (filteredMedia.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        alignment: Alignment.center,
                        child: const Text(
                          "No content available for this platform filter.",
                          style: TextStyle(fontSize: 12, color: Colors.white54),
                        ),
                      )
                    else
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
                          final isSelected = activeMedia?.id == item.id;
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: UniversalMediaThumbnail(
                              media: item,
                              isSelected: isSelected,
                              onTap: () {
                                state.setActivePlayingMedia(item);
                              },
                            ),
                          );
                        },
                      ),

                    const SizedBox(height: 18),

                    // Deliverables Rate Card
                    _buildRateCard(creator),

                    const SizedBox(height: 16),

                    // Creator Contact Details Card
                    _buildContactCard(creator),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Influencer creator) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFF161620),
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
          const SizedBox(width: 10),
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
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (creator.isChannelVerified) ...[
                      const SizedBox(width: 5),
                      const Tooltip(
                        message: "Verified creator account",
                        child: Icon(Icons.verified, size: 14, color: AppTheme.appleGreen),
                      ),
                    ],
                    const SizedBox(width: 6),
                    if (creator.isBurgundy)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppTheme.royalBurgundy,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text("VIP", style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white)),
                      )
                    else if (creator.isGold)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppTheme.appleGold,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text("GOLD", style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.black)),
                      ),
                  ],
                ),
                Text(
                  "${creator.category} • ${creator.city}",
                  style: const TextStyle(fontSize: 11, color: AppTheme.appleBlue, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white70, size: 18),
            onPressed: widget.onClose ?? () => widget.appState.closeInspector(),
          ),
        ],
      ),
    );
  }

  Widget _buildAudienceMetricsBar(Influencer creator) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF161622),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMetricPill("📷 IG", creator.followersCount, AppTheme.appleGold),
          Container(width: 1, height: 18, color: AppTheme.borderSubtle),
          _buildMetricPill("▶️ YT", creator.youtubeSubs, const Color(0xFFFF4444)),
          Container(width: 1, height: 18, color: AppTheme.borderSubtle),
          _buildMetricPill("💼 LI", creator.linkedinConnections, const Color(0xFF0077B5)),
          Container(width: 1, height: 18, color: AppTheme.borderSubtle),
          _buildMetricPill("📘 FB", creator.facebookFollowers, const Color(0xFF1877F2)),
          Container(width: 1, height: 18, color: AppTheme.borderSubtle),
          _buildMetricPill("𝕏 X", creator.twitterFollowers, Colors.white),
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
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 9.5, color: Color(0xFF8E8E93), fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildSyncStatusBar(Influencer creator, AppState state) {
    final syncTimeStr = creator.lastSyncedAt != null
        ? "Synced ${_formatTimeAgo(creator.lastSyncedAt!)}"
        : "Live Synced";

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D28),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppTheme.appleGreen,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            syncTimeStr,
            style: const TextStyle(fontSize: 10.5, color: Colors.white70, fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          InkWell(
            onTap: state.isSyncingFeeds
                ? null
                : () {
                    state.syncInfluencerFeeds(creator.id);
                  },
            child: Row(
              children: [
                if (state.isSyncingFeeds)
                  const SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(strokeWidth: 1.5, color: AppTheme.appleBlue),
                  )
                else
                  const Icon(Icons.sync, size: 12, color: AppTheme.appleBlue),
                const SizedBox(width: 4),
                Text(
                  state.isSyncingFeeds ? "Syncing..." : "Sync Feeds",
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppTheme.appleBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformFilterTabs(Influencer creator) {
    final available = SocialSyncService.availablePlatformsFor(creator.mediaFeed);
    final activeFilter = (_selectedPlatformFilter != null && available.contains(_selectedPlatformFilter))
        ? _selectedPlatformFilter
        : null;
    if (activeFilter != _selectedPlatformFilter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _selectedPlatformFilter = null);
      });
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(null, "All Content (${creator.mediaFeed.length})"),
          for (final p in available) ...[
            const SizedBox(width: 6),
            _buildFilterChip(
              p,
              p == SocialPlatform.instagram
                  ? "📷 Reels"
                  : (p == SocialPlatform.youtube
                      ? "▶️ Shorts"
                      : (p == SocialPlatform.twitter ? "𝕏 X" : "${p.iconEmoji} ${p.displayName}")),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterChip(SocialPlatform? platform, String label) {
    final isSelected = _selectedPlatformFilter == platform;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedPlatformFilter = platform);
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
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : Colors.white70,
          ),
        ),
      ),
    );
  }

  Widget _buildRateCard(Influencer creator) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF181824),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Commercial Deliverable Rates",
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 8),
          _buildRateRow("Instagram Reel (30-60s)", "₹${creator.pricePerReel.toInt()}"),
          _buildRateRow("YouTube Short / Integration", "₹${(creator.pricePerReel * 1.4).toInt()}"),
          _buildRateRow("LinkedIn Sponsored Post", "₹${(creator.pricePerReel * 1.2).toInt()}"),
          const Divider(color: AppTheme.borderSubtle, height: 12),
          _buildRateRow(
            "All-in-One Bundle (IG + YT + LinkedIn)",
            "₹${(creator.pricePerReel * 2.8).toInt()}",
            isHighlight: true,
          ),
        ],
      ),
    );
  }

  Widget _buildRateRow(String deliverable, String price, {bool isHighlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            deliverable,
            style: TextStyle(
              fontSize: 11,
              color: isHighlight ? AppTheme.appleGold : const Color(0xFFA1A1A6),
              fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          Text(
            price,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isHighlight ? AppTheme.appleGold : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard(Influencer creator) {
    final isUnlocked = widget.appState.isCreatorUnlocked(creator.id);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF161622),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (isUnlocked ? AppTheme.appleGreen : AppTheme.appleBlue).withValues(alpha: 0.4),
        ),
      ),
      child: isUnlocked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.check_circle, size: 14, color: AppTheme.appleGreen),
                    SizedBox(width: 6),
                    Text(
                      "Creator Contact Details",
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildContactInfoRow(
                  Icons.phone_android,
                  "WhatsApp / Phone",
                  creator.canShareDirectPhone ? creator.contactPrimary : "Private (Automated Alert Sent)",
                ),
                _buildContactInfoRow(Icons.email_outlined, "Work Email", creator.emailWork),
                _buildContactInfoRow(Icons.pin_drop_outlined, "City", "${creator.city}, ${creator.state}"),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lock_outline, size: 14, color: AppTheme.appleBlue),
                    SizedBox(width: 6),
                    Text(
                      "Direct Contact Details",
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  "Send an inquiry to reveal this creator's WhatsApp number, email, and address.",
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary, height: 1.35),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      InquiryComposerDialog.show(
                        context,
                        appState: widget.appState,
                        creator: creator,
                        reelTitle: widget.appState.activePlayingMedia?.title ?? creator.topInstagramReel?.title,
                        onCompleted: () {
                          if (mounted) setState(() {});
                        },
                      );
                    },
                    icon: const Icon(Icons.send_rounded, size: 14),
                    label: const Text("Send Inquiry • ₹0 FREE", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.appleBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildContactInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 12, color: AppTheme.appleBlue),
          const SizedBox(width: 6),
          Text("$label: ", style: const TextStyle(fontSize: 10.5, color: Color(0xFF8E8E93))),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return "${diff.inMinutes}m ago";
    } else if (diff.inHours < 24) {
      return "${diff.inHours}h ago";
    } else {
      return "${diff.inDays}d ago";
    }
  }
}
