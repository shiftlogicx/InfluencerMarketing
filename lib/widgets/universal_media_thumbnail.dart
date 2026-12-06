import 'package:flutter/material.dart';
import '../models/platform_media.dart';
import '../theme/app_theme.dart';

class UniversalMediaThumbnail extends StatelessWidget {
  final PlatformMedia media;
  final VoidCallback? onTap;
  final bool isSelected;

  const UniversalMediaThumbnail({
    super.key,
    required this.media,
    this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Media Thumbnail
          Image.network(
            media.thumbnailUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: const Color(0xFF1B1B26),
              child: const Center(
                child: Icon(Icons.movie_creation_outlined, color: Colors.white24, size: 36),
              ),
            ),
          ),

          // Gradient overlay for legibility
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.5),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.85),
                ],
              ),
            ),
          ),

          // Platform Badge (Top Left)
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: _getPlatformBorderColor(media.platform),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    media.platform.iconEmoji,
                    style: const TextStyle(fontSize: 10),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    media.platform.shortName.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // View Metric (Top Right)
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.visibility_outlined, size: 10, color: AppTheme.appleGold),
                  const SizedBox(width: 4),
                  Text(
                    media.viewsMetric,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Center Video Play Pill Indicator
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white30, width: 1),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.play_arrow, color: Colors.white, size: 15),
                  SizedBox(width: 4),
                  Text(
                    "PREVIEW",
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Media Title Snippet (leaves clean room below for carousel dots)
          Positioned(
            bottom: 20,
            left: 10,
            right: 10,
            child: Text(
              media.title,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                height: 1.25,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Selected Border Ring
          if (isSelected)
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.appleBlue, width: 2),
              ),
            ),
        ],
      ),
    );
  }

  Color _getPlatformBorderColor(SocialPlatform platform) {
    switch (platform) {
      case SocialPlatform.instagram:
        return const Color(0xFFE1306C).withValues(alpha: 0.6);
      case SocialPlatform.youtube:
        return const Color(0xFFFF0000).withValues(alpha: 0.6);
      case SocialPlatform.linkedin:
        return const Color(0xFF0077B5).withValues(alpha: 0.6);
      case SocialPlatform.facebook:
        return const Color(0xFF1877F2).withValues(alpha: 0.6);
      case SocialPlatform.twitter:
        return Colors.white38;
    }
  }
}
