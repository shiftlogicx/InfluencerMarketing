import 'package:flutter/material.dart';
import '../models/platform_media.dart';
import '../services/social_sync_service.dart';
import '../services/web_auth_bridge.dart';
import '../theme/app_theme.dart';
import 'universal_media_player_mobile.dart'
    if (dart.library.js) 'universal_media_player_web.dart';

class UniversalMediaPlayer extends StatefulWidget {
  final PlatformMedia media;
  final double? height;
  final double? width;
  final bool autoPlay;

  const UniversalMediaPlayer({
    super.key,
    required this.media,
    this.height,
    this.width,
    this.autoPlay = false,
  });

  @override
  State<UniversalMediaPlayer> createState() => _UniversalMediaPlayerState();
}

class _UniversalMediaPlayerState extends State<UniversalMediaPlayer> {
  bool _isPlaying = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _isPlaying = widget.autoPlay;
  }

  @override
  void didUpdateWidget(covariant UniversalMediaPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.media.id != widget.media.id || oldWidget.autoPlay != widget.autoPlay) {
      _isPlaying = widget.autoPlay;
    }
  }

  void _openInNewTab() {
    WebAuthBridge.openExternalUrl(widget.media.mediaUrl);
  }

  @override
  Widget build(BuildContext context) {
    final media = widget.media;
    final isInstagram = media.platform == SocialPlatform.instagram;
    final isYouTube = media.platform == SocialPlatform.youtube;
    final canEmbed = SocialSyncService.isEmbeddableMedia(media);

    return Container(
      height: widget.height ?? 380,
      width: widget.width ?? double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: (_isPlaying && canEmbed)
            ? Column(
                children: [
                  // Non-overlapping control strip ABOVE the iframe so clicks are never swallowed on Web
                  Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: const BoxDecoration(
                      color: Color(0xFF13131C),
                      border: Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
                    ),
                    child: Row(
                      children: [
                        Text(media.platform.iconEmoji, style: const TextStyle(fontSize: 12)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${media.platform.displayName} • ${media.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white70),
                          ),
                        ),
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                          icon: Icon(
                            _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                            size: 16,
                            color: _isMuted ? AppTheme.textSecondary : AppTheme.appleGreen,
                          ),
                          tooltip: _isMuted ? "Unmute Audio" : "Mute Audio",
                          onPressed: () {
                            setState(() => _isMuted = !_isMuted);
                          },
                        ),
                        const SizedBox(width: 2),
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                          icon: const Icon(Icons.open_in_new, size: 15, color: Colors.white70),
                          tooltip: "Open on ${media.platform.displayName}",
                          onPressed: _openInNewTab,
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                          icon: const Icon(Icons.pause_circle_outline, size: 16, color: AppTheme.appleBlue),
                          tooltip: "Show Poster / Pause",
                          onPressed: () {
                            setState(() => _isPlaying = false);
                          },
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PlatformEmbeddedMediaView(
                      media: media,
                      muted: _isMuted,
                    ),
                  ),
                ],
              )
            : GestureDetector(
                onTap: () {
                  if (canEmbed) {
                    setState(() => _isPlaying = true);
                  } else {
                    _openInNewTab();
                  }
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      media.thumbnailUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: const Color(0xFF1B1B26),
                        child: Center(
                          child: Icon(
                            isInstagram
                                ? Icons.camera_alt
                                : (isYouTube ? Icons.play_circle_fill : Icons.article),
                            color: Colors.white24,
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                    // Ambient Gradient
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.3),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.85),
                          ],
                        ),
                      ),
                    ),

                    // Central Play Button
                    Center(
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          size: 34,
                          color: Colors.white,
                        ),
                      ),
                    ),

                    // Top Left Platform Chip
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              media.platform.iconEmoji,
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              "${media.platform.displayName} ${media.platform.shortName}",
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Top Right Metrics Chip
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                        ),
                        child: Text(
                          media.viewsMetric,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.appleGold,
                          ),
                        ),
                      ),
                    ),

                    // Bottom Details Strip
                    Positioned(
                      bottom: 12,
                      left: 12,
                      right: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            media.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (media.caption.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              media.caption,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
