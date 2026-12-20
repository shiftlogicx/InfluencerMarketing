import 'package:flutter/material.dart';
import '../models/influencer.dart';
import '../models/platform_media.dart';
import '../theme/app_theme.dart';
import 'universal_media_thumbnail.dart';

class CreatorMediaHeaderCarousel extends StatefulWidget {
  final Influencer influencer;
  final Function(PlatformMedia media)? onMediaTapped;
  final VoidCallback? onCardTapped;

  const CreatorMediaHeaderCarousel({
    super.key,
    required this.influencer,
    this.onMediaTapped,
    this.onCardTapped,
  });

  @override
  State<CreatorMediaHeaderCarousel> createState() => _CreatorMediaHeaderCarouselState();
}

class _CreatorMediaHeaderCarouselState extends State<CreatorMediaHeaderCarousel> {
  final PageController _pageController = PageController();
  int _activePage = 0;

  List<PlatformMedia> _getCarouselSlides(Influencer creator) {
    final slides = <PlatformMedia>[];

    // Slide 1: Instagram Reel (Default)
    final ig = creator.topInstagramReel;
    if (ig != null) slides.add(ig);

    // Slide 2: YouTube Video / Short
    final yt = creator.topYouTubeVideo;
    if (yt != null) slides.add(yt);

    // Slide 3: LinkedIn Post
    final li = creator.topLinkedInPost;
    if (li != null) slides.add(li);

    // Slide 4: Facebook Video / Post
    final fb = creator.topFacebookPost;
    if (fb != null) slides.add(fb);

    // Slide 5: Twitter / X
    final tw = creator.topTwitterPost;
    if (tw != null) slides.add(tw);

    // Keep strictly valid, embeddable slides — never show dead/blank placeholders
    return slides.where((m) => m.externalId.isNotEmpty && m.externalId != 'default').toList();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = _getCarouselSlides(widget.influencer);
    final creator = widget.influencer;

    if (slides.isEmpty) {
      final fallbackImage = creator.portfolioImages.isNotEmpty
          ? creator.portfolioImages[0]
          : "https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=800&q=80";
      return InkWell(
        onTap: widget.onCardTapped,
        child: SizedBox(
          height: 200,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                fallbackImage,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1B1B26)),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Text(
                    "₹${creator.pricePerReel.toInt()} / reel",
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 200,
      width: double.infinity,
      child: Stack(
        children: [
          // Horizontal PageView
          PageView.builder(
            controller: _pageController,
            itemCount: slides.length,
            onPageChanged: (page) {
              setState(() => _activePage = page);
            },
            itemBuilder: (ctx, idx) {
              final media = slides[idx];
              return UniversalMediaThumbnail(
                media: media,
                onTap: () {
                  if (widget.onMediaTapped != null) {
                    widget.onMediaTapped!(media);
                  } else if (widget.onCardTapped != null) {
                    widget.onCardTapped!();
                  }
                },
              );
            },
          ),

          // Price Tag (Top Right)
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Text(
                "₹${creator.pricePerReel.toInt()} / reel",
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),

          // Previous / Next subtle navigation arrows (visible on mouse hover)
          if (slides.length > 1) ...[
            if (_activePage > 0)
              Positioned(
                left: 6,
                top: 80,
                child: InkWell(
                  onTap: () {
                    _pageController.previousPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.chevron_left, color: Colors.white, size: 18),
                  ),
                ),
              ),
            if (_activePage < slides.length - 1)
              Positioned(
                right: 6,
                top: 80,
                child: InkWell(
                  onTap: () {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.chevron_right, color: Colors.white, size: 18),
                  ),
                ),
              ),
          ],

          // Dots Indicator (Bottom Center)
          if (slides.length > 1)
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(slides.length, (idx) {
                  final isActive = _activePage == idx;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: isActive ? 16 : 6,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isActive ? AppTheme.appleBlue : Colors.white38,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
