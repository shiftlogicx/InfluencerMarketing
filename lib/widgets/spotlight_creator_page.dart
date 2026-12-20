import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../models/influencer.dart';
import '../models/platform_media.dart';
import '../services/app_state.dart';
import '../services/inquiry_bridge_service.dart';
import '../theme/app_theme.dart';
import 'inquiry_composer_dialog.dart';
import 'universal_media_player.dart';
import 'universal_media_thumbnail.dart';

class SpotlightCreatorPage extends StatefulWidget {
  final Influencer creator;
  final AppState appState;
  final bool isActivePage;
  final int pageIndex;
  final int totalCount;
  final VoidCallback onOpenFullProfile;
  final VoidCallback? onNextCreator;
  final VoidCallback? onPrevCreator;

  const SpotlightCreatorPage({
    super.key,
    required this.creator,
    required this.appState,
    required this.isActivePage,
    required this.pageIndex,
    required this.totalCount,
    required this.onOpenFullProfile,
    this.onNextCreator,
    this.onPrevCreator,
  });

  @override
  State<SpotlightCreatorPage> createState() => SpotlightCreatorPageState();
}

class SpotlightCreatorPageState extends State<SpotlightCreatorPage> {
  final PageController _mediaPageController = PageController();
  SocialPlatform? _platformFilter;
  int _activeMediaIndex = 0;
  DateTime _lastHorizontalScrollAt = DateTime.fromMillisecondsSinceEpoch(0);

  void stepMedia(int delta) {
    final items = _filteredMedia;
    if (items.length <= 1) return;
    _goToMediaSlide(_activeMediaIndex + delta, items.length);
  }

  void _handleHorizontalWheel(PointerSignalEvent event, int count) {
    if (event is! PointerScrollEvent || count <= 1) return;
    if (event.scrollDelta.dx.abs() < 14) return;
    final now = DateTime.now();
    if (now.difference(_lastHorizontalScrollAt).inMilliseconds < 380) return;
    _lastHorizontalScrollAt = now;
    if (event.scrollDelta.dx > 0 && _activeMediaIndex < count - 1) {
      _goToMediaSlide(_activeMediaIndex + 1, count);
    } else if (event.scrollDelta.dx < 0 && _activeMediaIndex > 0) {
      _goToMediaSlide(_activeMediaIndex - 1, count);
    }
  }

  @override
  void initState() {
    super.initState();
    _activeMediaIndex = 0;
  }

  @override
  void didUpdateWidget(covariant SpotlightCreatorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.creator.id != widget.creator.id) {
      _platformFilter = null;
      _activeMediaIndex = 0;
      if (_mediaPageController.hasClients) {
        _mediaPageController.jumpToPage(0);
      }
    }
  }

  @override
  void dispose() {
    _mediaPageController.dispose();
    super.dispose();
  }

  List<PlatformMedia> get _orderedAllMedia {
    final c = widget.creator;
    final ordered = <PlatformMedia>[];
    final seenIds = <String>{};

    void addIfPresent(PlatformMedia? item) {
      if (item != null && seenIds.add(item.id)) {
        ordered.add(item);
      }
    }

    addIfPresent(c.topInstagramReel);
    addIfPresent(c.topYouTubeVideo);
    addIfPresent(c.topLinkedInPost);
    addIfPresent(c.topFacebookPost);
    addIfPresent(c.topTwitterPost);
    for (final item in c.mediaFeed) {
      addIfPresent(item);
    }
    return ordered;
  }

  List<PlatformMedia> get _filteredMedia {
    final all = _orderedAllMedia;
    if (_platformFilter == null) return all;
    return all.where((m) => m.platform == _platformFilter).toList();
  }

  void _goToMediaSlide(int index, int count) {
    if (count == 0) return;
    final target = index.clamp(0, count - 1);
    setState(() => _activeMediaIndex = target);
    if (_mediaPageController.hasClients) {
      _mediaPageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String? get _activeReelTitle {
    final items = _filteredMedia;
    if (items.isEmpty) return widget.creator.topInstagramReel?.title;
    final idx = _activeMediaIndex.clamp(0, items.length - 1);
    return items[idx].title;
  }

  void _openWhatsAppInquiry(Influencer creator) {
    final dealRef = widget.appState.getDealRefFor(creator.id);
    InquiryBridgeService.openBrandedWhatsAppChat(
      creator: creator,
      brand: widget.appState.brandUser,
      dealRef: dealRef,
      reelTitle: _activeReelTitle,
    );
  }

  void _openIgDmBrief(Influencer creator) {
    final dealRef = widget.appState.getDealRefFor(creator.id);
    InquiryBridgeService.copyIgBriefAndOpenInstagram(
      context: context,
      creator: creator,
      brand: widget.appState.brandUser,
      dealRef: dealRef,
      reelTitle: _activeReelTitle,
    );
  }

  void _openInquiryComposer(Influencer creator) {
    InquiryComposerDialog.show(
      context,
      appState: widget.appState,
      creator: creator,
      reelTitle: _activeReelTitle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final creator = widget.creator;
    final isWide = MediaQuery.of(context).size.width > 900;
    final isUnlocked = widget.appState.isCreatorUnlocked(creator.id);

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 1400),
        margin: EdgeInsets.fromLTRB(
          isWide ? 24 : 8,
          isWide ? 8 : 4,
          isWide ? 24 : 8,
          isWide ? 16 : 6,
        ),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(isWide ? 24 : 18),
          border: Border.all(
            color: creator.isBurgundy
                ? AppTheme.royalBurgundy.withValues(alpha: 0.45)
                : (creator.isGold
                    ? AppTheme.appleGold.withValues(alpha: 0.4)
                    : AppTheme.borderSubtle),
            width: (creator.isBurgundy || creator.isGold) ? 1.5 : 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black54,
              blurRadius: 28,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(isWide ? 24 : 18),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Desktop 65% Video / Feed Section
                    Expanded(
                      flex: 65,
                      child: _buildFeedMediaSection(creator, isWide: true),
                    ),
                    Container(width: 1, color: AppTheme.borderSubtle),
                    // Desktop 35% Profile Details Section
                    Expanded(
                      flex: 35,
                      child: _buildDetailsSection(creator, isUnlocked, isWide: true),
                    ),
                  ],
                )
              : Column(
                  children: [
                    // Mobile 68% Video / Feed Section
                    Expanded(
                      flex: 68,
                      child: _buildFeedMediaSection(creator, isWide: false),
                    ),
                    Container(height: 1, color: AppTheme.borderSubtle),
                    // Mobile 32% Profile Details Section (no nested vertical scroll so 1 swipe jumps creators)
                    Expanded(
                      flex: 32,
                      child: _buildMobileCompactDetails(creator, isUnlocked),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildFeedMediaSection(Influencer creator, {required bool isWide}) {
    final items = _filteredMedia;
    final safeIdx = items.isEmpty ? 0 : _activeMediaIndex.clamp(0, items.length - 1);
    final activeMedia = items.isNotEmpty ? items[safeIdx] : null;

    return Container(
      color: const Color(0xFF0A0A0F),
      padding: EdgeInsets.all(isWide ? 16 : 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Platform Tabs + Live Sync trigger
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildPlatformTab(null, 'All (${creator.mediaFeed.length})', activeMedia),
                      const SizedBox(width: 6),
                      _buildPlatformTab(SocialPlatform.instagram, '📷 Reels', activeMedia),
                      const SizedBox(width: 6),
                      _buildPlatformTab(SocialPlatform.youtube, '▶️ Shorts', activeMedia),
                      const SizedBox(width: 6),
                      _buildPlatformTab(SocialPlatform.linkedin, '💼 LinkedIn', activeMedia),
                      const SizedBox(width: 6),
                      _buildPlatformTab(SocialPlatform.facebook, '📘 Facebook', activeMedia),
                      const SizedBox(width: 6),
                      _buildPlatformTab(SocialPlatform.twitter, '𝕏 X', activeMedia),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: widget.appState.isSyncingFeeds
                    ? null
                    : () => widget.appState.syncInfluencerFeeds(creator.id),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.sync,
                        size: 12,
                        color: widget.appState.isSyncingFeeds ? AppTheme.appleGold : AppTheme.appleBlue,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.appState.isSyncingFeeds ? 'Syncing' : 'Sync',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppTheme.appleBlue),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Horizontal Swipeable Media Carousel across platforms (flanking arrows & swipe strip stay outside iframe bounds)
          Expanded(
            child: items.isEmpty
                ? Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF14141C),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'No media synced for this filter yet.',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  )
                : Listener(
                    onPointerSignal: (ev) => _handleHorizontalWheel(ev, items.length),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (items.length > 1)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Center(
                              child: _buildCarouselArrow(
                                icon: Icons.chevron_left,
                                tooltip: 'Previous platform / clip (←)',
                                enabled: safeIdx > 0,
                                onTap: safeIdx > 0
                                    ? () => _goToMediaSlide(safeIdx - 1, items.length)
                                    : null,
                              ),
                            ),
                          ),
                        Expanded(
                          child: ScrollConfiguration(
                            behavior: ScrollConfiguration.of(context).copyWith(
                              dragDevices: {
                                PointerDeviceKind.touch,
                                PointerDeviceKind.mouse,
                                PointerDeviceKind.trackpad,
                                PointerDeviceKind.stylus,
                              },
                            ),
                            child: PageView.builder(
                              controller: _mediaPageController,
                              scrollDirection: Axis.horizontal,
                              itemCount: items.length,
                              onPageChanged: (idx) {
                                setState(() => _activeMediaIndex = idx);
                              },
                              itemBuilder: (ctx, idx) {
                                final item = items[idx];
                                final isCurrentSlide = widget.isActivePage && idx == safeIdx;
                                return isCurrentSlide
                                    ? UniversalMediaPlayer(
                                        key: ValueKey('spotlight_player_${creator.id}_${item.id}'),
                                        media: item,
                                        height: double.infinity,
                                        autoPlay: true,
                                      )
                                    : ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: UniversalMediaThumbnail(media: item),
                                      );
                              },
                            ),
                          ),
                        ),
                        if (items.length > 1)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Center(
                              child: _buildCarouselArrow(
                                icon: Icons.chevron_right,
                                tooltip: 'Next platform / clip (→)',
                                enabled: safeIdx < items.length - 1,
                                onTap: safeIdx < items.length - 1
                                    ? () => _goToMediaSlide(safeIdx + 1, items.length)
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),

          if (items.length > 1) ...[
            const SizedBox(height: 8),
            // Non-iframe Swipe Strip so horizontal swipe/drag works even while video plays
            GestureDetector(
              onHorizontalDragEnd: (details) {
                final vx = details.primaryVelocity ?? 0;
                if (vx < -180 && safeIdx < items.length - 1) {
                  _goToMediaSlide(safeIdx + 1, items.length);
                } else if (vx > 180 && safeIdx > 0) {
                  _goToMediaSlide(safeIdx - 1, items.length);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF14141D),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.swipe_rounded, size: 13, color: AppTheme.appleBlue),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isWide
                            ? 'Swipe or use ◄ / ► to switch (${safeIdx + 1}/${items.length})'
                            : 'Swipe ◄ / ► (${safeIdx + 1}/${items.length})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(items.length.clamp(0, 7), (dotIdx) {
                        final activeDot = dotIdx == safeIdx;
                        return GestureDetector(
                          onTap: () => _goToMediaSlide(dotIdx, items.length),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            width: activeDot ? 14 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: activeDot ? AppTheme.appleBlue : Colors.white24,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (isWide && items.length > 1) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final item = items[idx];
                  final isSelected = safeIdx == idx;
                  return SizedBox(
                    width: 124,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: UniversalMediaThumbnail(
                        media: item,
                        isSelected: isSelected,
                        onTap: () => _goToMediaSlide(idx, items.length),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCarouselArrow({
    required IconData icon,
    required String tooltip,
    required bool enabled,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(20),
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: enabled ? AppTheme.surfaceElevated : Colors.black26,
              shape: BoxShape.circle,
              border: Border.all(color: enabled ? Colors.white24 : Colors.white10),
            ),
            child: Icon(icon, color: enabled ? Colors.white : Colors.white24, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _buildPlatformTab(SocialPlatform? platform, String label, PlatformMedia? activeMedia) {
    final isSelected = _platformFilter == platform ||
        (_platformFilter == null && platform != null && activeMedia?.platform == platform);
    return GestureDetector(
      onTap: () {
        if (platform != null && _platformFilter == null) {
          // If viewing All platforms, swipe smoothly right to that platform's slide
          final all = _orderedAllMedia;
          final targetIdx = all.indexWhere((m) => m.platform == platform);
          if (targetIdx != -1) {
            _goToMediaSlide(targetIdx, all.length);
            return;
          }
        }
        setState(() {
          _platformFilter = platform;
          _activeMediaIndex = 0;
        });
        if (_mediaPageController.hasClients) {
          _mediaPageController.jumpToPage(0);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.appleBlue : AppTheme.surfaceElevated,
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

  /// Compact non-scrolling mobile bottom 32% profile card so 1 vertical swipe anywhere jumps creators.
  Widget _buildMobileCompactDetails(Influencer creator, bool isUnlocked) {
    final isShortlisted = widget.appState.isCreatorShortlisted(creator.id);

    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Identity, Verified Badge, Price & Bookmark
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundImage: NetworkImage(
                  creator.portfolioImages.isNotEmpty
                      ? creator.portfolioImages[0]
                      : 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            creator.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                        if (creator.isChannelVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified, size: 14, color: AppTheme.appleGreen),
                        ],
                        const SizedBox(width: 6),
                        _buildTierPill(creator),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${creator.category} • ${creator.city} • ₹${creator.pricePerReel.toInt()}/reel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppTheme.appleBlue, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
                onPressed: () => widget.appState.toggleCreatorShortlist(creator.id),
                icon: Icon(
                  isShortlisted ? Icons.bookmark : Icons.bookmark_border,
                  size: 20,
                  color: isShortlisted ? AppTheme.appleGold : Colors.white54,
                ),
              ),
            ],
          ),

          // Row 2: Slim 5-Platform Audience Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF161622),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildAudienceStat('📷 IG', creator.followersCount, AppTheme.appleGold),
                _verticalDivider(),
                _buildAudienceStat('▶️ YT', creator.youtubeSubs, const Color(0xFFFF4444)),
                _verticalDivider(),
                _buildAudienceStat('💼 LI', creator.linkedinConnections, const Color(0xFF0077B5)),
                _verticalDivider(),
                _buildAudienceStat('📘 FB', creator.facebookFollowers, const Color(0xFF1877F2)),
                _verticalDivider(),
                _buildAudienceStat('𝕏 X', creator.twitterFollowers, Colors.white),
              ],
            ),
          ),

          // Row 3: Compact Actions + Swipe Cue
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 34,
                      child: OutlinedButton(
                        onPressed: widget.onOpenFullProfile,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppTheme.borderSubtle),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                        ),
                        child: const Text('Full Profile', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 34,
                      child: isUnlocked
                          ? Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 34,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _openWhatsAppInquiry(creator),
                                      icon: const Icon(Icons.chat_bubble_outline, size: 13),
                                      label: const Text('WhatsApp', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.appleGreen,
                                        foregroundColor: Colors.black,
                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                SizedBox(
                                  height: 34,
                                  child: OutlinedButton(
                                    onPressed: () => _openIgDmBrief(creator),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.appleGold,
                                      side: BorderSide(color: AppTheme.appleGold.withValues(alpha: 0.5)),
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      minimumSize: Size.zero,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                                    ),
                                    child: const Text('IG DM', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                  ),
                                ),
                              ],
                            )
                          : ElevatedButton.icon(
                              onPressed: () => _openInquiryComposer(creator),
                              icon: const Icon(Icons.send_rounded, size: 14),
                              label: const Text('Send Inquiry', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.appleBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Creator ${widget.pageIndex + 1} of ${widget.totalCount}',
                    style: const TextStyle(fontSize: 10, color: AppTheme.textTertiary, fontWeight: FontWeight.w600),
                  ),
                  if (widget.onNextCreator != null)
                    GestureDetector(
                      onTap: widget.onNextCreator,
                      child: const Text(
                        'Swipe up for next ▼',
                        style: TextStyle(fontSize: 10, color: AppTheme.appleBlue, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsSection(Influencer creator, bool isUnlocked, {required bool isWide}) {
    final isShortlisted = widget.appState.isCreatorShortlisted(creator.id);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              isWide ? 22 : 14,
              isWide ? 20 : 12,
              isWide ? 22 : 14,
              12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Identity Header + Shortlist + Navigation Counter
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: isWide ? 26 : 20,
                      backgroundImage: NetworkImage(
                        creator.portfolioImages.isNotEmpty
                            ? creator.portfolioImages[0]
                            : 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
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
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isWide ? 20 : 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              if (creator.isChannelVerified) ...[
                                const SizedBox(width: 6),
                                const Tooltip(
                                  message: 'Verified Channel Ownership',
                                  child: Icon(Icons.verified, size: 17, color: AppTheme.appleGreen),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${creator.category} • ${creator.address.isNotEmpty ? "${creator.address}, " : ""}${creator.city}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, color: AppTheme.appleBlue, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _buildTierPill(creator),
                              _buildMiniChip(
                                Icons.star,
                                '${creator.rating}',
                                AppTheme.appleGold,
                              ),
                              _buildMiniChip(
                                Icons.currency_rupee,
                                '${creator.pricePerReel.toInt()} / reel',
                                Colors.white,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: isShortlisted ? 'Remove from Shortlist' : 'Shortlist Creator',
                      onPressed: () => widget.appState.toggleCreatorShortlist(creator.id),
                      icon: Icon(
                        isShortlisted ? Icons.bookmark : Icons.bookmark_border,
                        color: isShortlisted ? AppTheme.appleGold : Colors.white54,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: isWide ? 16 : 10),

                // Cross-Platform Audience Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161622),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildAudienceStat('📷 IG', creator.followersCount, AppTheme.appleGold),
                      _verticalDivider(),
                      _buildAudienceStat('▶️ YT', creator.youtubeSubs, const Color(0xFFFF4444)),
                      _verticalDivider(),
                      _buildAudienceStat('💼 LI', creator.linkedinConnections, const Color(0xFF0077B5)),
                      _verticalDivider(),
                      _buildAudienceStat('📘 FB', creator.facebookFollowers, const Color(0xFF1877F2)),
                      _verticalDivider(),
                      _buildAudienceStat('𝕏 X', creator.twitterFollowers, Colors.white),
                    ],
                  ),
                ),

                SizedBox(height: isWide ? 14 : 10),

                if (creator.bio.isNotEmpty) ...[
                  Text(
                    creator.bio,
                    maxLines: isWide ? 3 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary, height: 1.45),
                  ),
                  SizedBox(height: isWide ? 12 : 8),
                ],

                if (creator.collabs.isNotEmpty) ...[
                  const Text(
                    'PAST COLLABORATIONS',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.textTertiary, letterSpacing: 0.7),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: creator.collabs.take(5).map((brand) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: AppTheme.borderFaint),
                        ),
                        child: Text(brand, style: const TextStyle(fontSize: 11, color: Colors.white70)),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: isWide ? 14 : 10),
                ],

                // Direct Contact Card (Blurred vs Unlocked)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isUnlocked
                          ? AppTheme.appleGreen.withValues(alpha: 0.4)
                          : AppTheme.borderSubtle,
                    ),
                  ),
                  child: isUnlocked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.check_circle, size: 13, color: AppTheme.appleGreen),
                                SizedBox(width: 5),
                                Text(
                                  'Direct Contact Unlocked',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.appleGreen),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('WhatsApp / Phone: ${creator.contactPrimary}', style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text('Email: ${creator.emailWork}', style: const TextStyle(fontSize: 11.5, color: Colors.white70)),
                          ],
                        )
                      : _buildBlurredContact(creator),
                ),
              ],
            ),
          ),
        ),

        // Fixed Bottom Action Bar + Swipe Up Prompt
        Container(
          padding: EdgeInsets.fromLTRB(
            isWide ? 22 : 14,
            10,
            isWide ? 22 : 14,
            isWide ? 14 : 10,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFF0E0E14),
            border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: OutlinedButton.icon(
                        onPressed: widget.onOpenFullProfile,
                        icon: const Icon(Icons.person_outline, size: 16),
                        label: const Text('Full Portfolio', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppTheme.borderSubtle),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 40,
                      child: isUnlocked
                          ? Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 40,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _openWhatsAppInquiry(creator),
                                      icon: const Icon(Icons.chat_bubble_outline, size: 15),
                                      label: const Text('Chat on WhatsApp', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.appleGreen,
                                        foregroundColor: Colors.black,
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 40,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _openIgDmBrief(creator),
                                    icon: const Icon(Icons.camera_alt_outlined, size: 14),
                                    label: const Text('IG DM Brief', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.appleGold,
                                      side: BorderSide(color: AppTheme.appleGold.withValues(alpha: 0.5)),
                                      padding: const EdgeInsets.symmetric(horizontal: 10),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ElevatedButton.icon(
                              onPressed: () => _openInquiryComposer(creator),
                              icon: const Icon(Icons.send_rounded, size: 15),
                              label: const Text('Send Inquiry & Reveal Contact', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.appleBlue,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Creator ${widget.pageIndex + 1} of ${widget.totalCount}',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary, fontWeight: FontWeight.w600),
                  ),
                  Row(
                    children: [
                      if (widget.onPrevCreator != null)
                        InkWell(
                          onTap: widget.onPrevCreator,
                          borderRadius: BorderRadius.circular(6),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            child: Row(
                              children: [
                                Icon(Icons.keyboard_arrow_up, size: 16, color: Colors.white70),
                                Text('Prev', style: TextStyle(fontSize: 11, color: Colors.white70)),
                              ],
                            ),
                          ),
                        ),
                      if (widget.onNextCreator != null) ...[
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: widget.onNextCreator,
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.appleBlue.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.appleBlue.withValues(alpha: 0.35)),
                            ),
                            child: const Row(
                              children: [
                                Text('Swipe up / Next', style: TextStyle(fontSize: 11, color: AppTheme.appleBlue, fontWeight: FontWeight.w700)),
                                Icon(Icons.keyboard_arrow_down, size: 16, color: AppTheme.appleBlue),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTierPill(Influencer creator) {
    if (creator.isBurgundy) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(color: AppTheme.royalBurgundy, borderRadius: BorderRadius.circular(5)),
        child: const Text('BURGUNDY VIP', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white)),
      );
    }
    if (creator.isGold) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(color: AppTheme.appleGold, borderRadius: BorderRadius.circular(5)),
        child: const Text('GOLD', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.black)),
      );
    }
    if (creator.isChannelVerified) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: AppTheme.appleGreen.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: AppTheme.appleGreen.withValues(alpha: 0.45)),
        ),
        child: const Text('✓ VERIFIED', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppTheme.appleGreen)),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.white24),
      ),
      child: const Text('PENDING', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white60)),
    );
  }

  Widget _buildMiniChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppTheme.borderFaint),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(text, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _verticalDivider() => Container(width: 1, height: 18, color: AppTheme.borderSubtle);

  Widget _buildAudienceStat(String label, String val, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(val, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color)),
        Text(label, style: const TextStyle(fontSize: 9.5, color: AppTheme.textTertiary)),
      ],
    );
  }

  Widget _buildBlurredContact(Influencer creator) {
    final cleanPhone = creator.contactPrimary.trim();
    final phoneVisible = cleanPhone.length >= 4 ? cleanPhone.substring(0, 4) : '+91 ';
    final phoneRest = cleanPhone.length > 4 ? cleanPhone.substring(4) : '98231 44521';

    final cleanEmail = creator.emailWork.trim();
    final emailVisible = cleanEmail.isNotEmpty ? cleanEmail.substring(0, cleanEmail.length >= 2 ? 2 : 1) : 'c';
    final emailRest = cleanEmail.length > 2 ? cleanEmail.substring(2) : 'reator@work.in';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Creator Direct Coordinates (Blurred until Inquiry)',
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppTheme.textTertiary),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Text('WhatsApp: $phoneVisible', style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
            ClipRect(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
                child: Text(phoneRest, style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Text('Email: $emailVisible', style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
            Flexible(
              child: ClipRect(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
                  child: Text(
                    emailRest,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
