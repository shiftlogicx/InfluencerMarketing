// ignore_for_file: avoid_web_libraries_in_flutter
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/platform_media.dart';
import '../theme/app_theme.dart';
import 'dart:js' as js;

// Conditional registration for Flutter Web
import 'dart:ui_web' as ui_web;
import 'dart:html' as html;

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
  late String _viewId;
  static final Set<String> _registeredViews = {};

  @override
  void initState() {
    super.initState();
    _isPlaying = widget.autoPlay;
    _registerWebIFrame();
  }

  @override
  void didUpdateWidget(covariant UniversalMediaPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.media.id != widget.media.id) {
      _isPlaying = widget.autoPlay;
      _registerWebIFrame();
    }
  }

  void _registerWebIFrame() {
    if (!kIsWeb) return;
    final sanitizedId = widget.media.externalId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    _viewId = "player_${widget.media.platform.name}_${widget.media.id}_$sanitizedId";

    if (!_registeredViews.contains(_viewId)) {
      _registeredViews.add(_viewId);
      // Register iframe with Flutter Web PlatformViewRegistry
      // ignore: undefined_prefixed_name
      ui_web.platformViewRegistry.registerViewFactory(_viewId, (int viewId) {
        final iframe = html.IFrameElement()
          ..src = widget.media.embedUrl
          ..style.border = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..allowFullscreen = true
          ..allow = "accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share";

        if (widget.media.platform == SocialPlatform.instagram) {
          iframe.style.overflow = "hidden";
        }

        return iframe;
      });
    }
  }

  void _openInNewTab() {
    try {
      if (kIsWeb) {
        js.context.callMethod('open', [widget.media.mediaUrl, '_blank']);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final media = widget.media;
    final isInstagram = media.platform == SocialPlatform.instagram;
    final isYouTube = media.platform == SocialPlatform.youtube;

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
        child: Stack(
          fit: StackFit.expand,
          children: [
            // If playing on web, show the interactive iframe player
            if (_isPlaying && kIsWeb)
              HtmlElementView(key: ValueKey(_viewId), viewType: _viewId)
            else
              // Thumbnail Poster with Play Overlay
              GestureDetector(
                onTap: () {
                  setState(() => _isPlaying = true);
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

            // Controls overlay when playing
            if (_isPlaying)
              Positioned(
                top: 8,
                right: 8,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.open_in_new, size: 16, color: Colors.white70),
                      tooltip: "Open on ${media.platform.displayName}",
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        padding: const EdgeInsets.all(6),
                      ),
                      onPressed: _openInNewTab,
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16, color: Colors.white70),
                      tooltip: "Close Player",
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        padding: const EdgeInsets.all(6),
                      ),
                      onPressed: () {
                        setState(() => _isPlaying = false);
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
