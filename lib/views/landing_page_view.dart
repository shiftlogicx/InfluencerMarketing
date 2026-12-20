import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/influencer.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/creator_media_header_carousel.dart';
import '../widgets/pulse_logo.dart';
import 'auth_sso_dialog.dart';
import 'influencer_detail_modal.dart';

class LandingPageView extends StatefulWidget {
  final AppState appState;

  const LandingPageView({super.key, required this.appState});

  @override
  State<LandingPageView> createState() => _LandingPageViewState();
}

class _LandingPageViewState extends State<LandingPageView> {
  static const Color _neonGreen = Color(0xFF22E584);
  static const Color _purpleDark = Color(0xFF140836);
  static const Color _purpleMid = Color(0xFF3A1C96);
  static const Color _purpleBright = Color(0xFF6B4EFF);
  static const Color _lavender = Color(0xFFB4A4FF);
  static const Color _obsidian = Color(0xFF050508);
  static const Color _cardBlack = Color(0xFF0A0B0F);

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _creatorsKey = GlobalKey();
  final GlobalKey _compareKey = GlobalKey();
  final GlobalKey _faqKey = GlobalKey();

  final List<String> _rotatingWords = const [
    "INFLUENCERS",
    "FOOD BLOGGERS",
    "TECH REVIEWERS",
    "REEL CREATORS",
  ];
  int _wordIndex = 0;
  Timer? _wordTimer;

  int _activeFeatureTab = 0;
  int _expandedFaqIndex = 0;

  @override
  void initState() {
    super.initState();
    _wordTimer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (mounted) {
        setState(() => _wordIndex = (_wordIndex + 1) % _rotatingWords.length);
      }
    });
  }

  @override
  void dispose() {
    _wordTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSection(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 900;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Main Scrollable Sections
          SingleChildScrollView(
            controller: _scrollController,
            child: Column(
              children: [
                // 1. Deep Royal Purple Hero + Orbital Lines + App Window Preview
                _buildHeroAndMockupSection(context, isWide, screenWidth),

                // 2. Discover & Analyze Winning Creators Orbit + Why Influencer Pulse
                _buildCreatorOrbitAndWhySection(context, isWide),

                // 3. Features Tabbed Showcase ("Found With Speed & Precision")
                Container(
                  key: _featuresKey,
                  child: _buildFeaturesShowcaseSection(context, isWide),
                ),

                // 4. Live Featured Regional Creators Grid
                Container(
                  key: _creatorsKey,
                  child: _buildFeaturedCreatorsSection(context, isWide),
                ),

                // 5. Who Is It For? Horizontal Cards
                _buildWhoIsItForSection(context, isWide),

                // 6. How Influencer Pulse Compares
                Container(
                  key: _compareKey,
                  child: _buildComparisonSection(context, isWide),
                ),

                // 7. FAQ Accordion
                Container(
                  key: _faqKey,
                  child: _buildFaqSection(context, isWide),
                ),

                // 8. Pre-Footer CTA ("Ready To Get Influenzed?")
                _buildPreFooterCtaSection(context, isWide),

                // 9. Violet Radial-Arc Footer
                _buildFooterSection(context, isWide),
              ],
            ),
          ),

          // Sticky Detached Floating Green-Bordered Pill Navbar
          Positioned(
            top: 16,
            left: isWide ? 32 : 12,
            right: isWide ? 32 : 12,
            child: Center(
              child: _buildFloatingPillNavbar(context, isWide),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // FLOATING PILL NAVBAR
  // ---------------------------------------------------------------------------
  Widget _buildFloatingPillNavbar(BuildContext context, bool isWide) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 1280),
      padding: EdgeInsets.symmetric(horizontal: isWide ? 22 : 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xF20B0819),
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: _neonGreen.withValues(alpha: 0.75), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: _neonGreen.withValues(alpha: 0.12),
            blurRadius: 24,
            spreadRadius: 1,
          ),
          const BoxShadow(
            color: Colors.black54,
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Brand Wordmark
          InkWell(
            onTap: () {
              _scrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
              );
            },
            borderRadius: BorderRadius.circular(24),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PulseLogoMark(size: 30, isBrand: true),
                const SizedBox(width: 10),
                const Text(
                  "influencer.io",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.6,
                  ),
                ),
                if (isWide) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: _neonGreen,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Text(
                      "PRO ↗",
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.black,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Center Navigation Links
          if (isWide)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _navLink("Features", () => _scrollToSection(_featuresKey)),
                _navLink("Creators", () => _scrollToSection(_creatorsKey)),
                _navLink("Compare", () => _scrollToSection(_compareKey)),
                _navLink("FAQs", () => _scrollToSection(_faqKey)),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => widget.appState.enterAppWithRole('brand'),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      children: [
                        const Text(
                          "Directory",
                          style: TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: _neonGreen,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: const Text(
                            "Live ↗",
                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.black),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

          // Right Separate Brand & Creator Sign-In Pills
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _neonPillButton(
                label: isWide ? "Brand Sign In" : "Brand",
                icon: Icons.business_center_outlined,
                onPressed: () => AuthSsoDialog.showBrandSignIn(context, widget.appState),
                compact: !isWide,
              ),
              SizedBox(width: isWide ? 8 : 6),
              InkWell(
                onTap: () => AuthSsoDialog.showCreatorSignIn(context, widget.appState),
                borderRadius: BorderRadius.circular(9999),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 16 : 10,
                    vertical: isWide ? 11 : 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.appleGold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(color: AppTheme.appleGold, width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.stars, size: 14, color: AppTheme.appleGold),
                      const SizedBox(width: 5),
                      Text(
                        isWide ? "Creator Sign In" : "Creator",
                        style: TextStyle(
                          fontSize: isWide ? 13 : 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _navLink(String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 13.5,
            color: Colors.white70,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _neonPillButton({
    required String label,
    VoidCallback? onPressed,
    IconData? icon,
    bool compact = false,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(9999),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 22,
          vertical: compact ? 8 : 11,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1513),
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(color: _neonGreen, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: _neonGreen.withValues(alpha: 0.18),
              blurRadius: 16,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: _neonGreen),
              const SizedBox(width: 7),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: compact ? 12 : 13.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. HERO + ORBITAL LINES + INTERACTIVE MOCKUP
  // ---------------------------------------------------------------------------
  Widget _buildHeroAndMockupSection(BuildContext context, bool isWide, double screenWidth) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1A0B4D),
            Color(0xFF3E1EA8),
            Color(0xFF28126E),
            Color(0xFF090616),
          ],
          stops: [0.0, 0.35, 0.72, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Sweeping Concentric Orbital Vectors
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _OrbitalCurvesPainter(),
              ),
            ),
          ),

          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1120),
              padding: EdgeInsets.fromLTRB(isWide ? 32 : 16, 128, isWide ? 32 : 16, 48),
              child: Column(
                children: [
                  // Rotating Hero Headline
                  const Text(
                    "Find The Right",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 54,
                      fontWeight: FontWeight.w500,
                      color: _neonGreen,
                      height: 1.05,
                      letterSpacing: -1.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: isWide ? 86 : 54,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 450),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.18),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: FittedBox(
                        key: ValueKey(_rotatingWords[_wordIndex]),
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _rotatingWords[_wordIndex],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isWide ? 74 : 42,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            height: 1.02,
                            letterSpacing: -1.2,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Frosted Rectangular Subheadline Box (Signature influenze.ai motif)
                  Container(
                    constraints: const BoxConstraints(maxWidth: 460),
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1),
                    ),
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: const TextSpan(
                        style: TextStyle(fontSize: 14.5, color: Colors.white, height: 1.5),
                        children: [
                          TextSpan(text: "Connect directly with verified "),
                          TextSpan(
                            text: "regional micro-creators",
                            style: TextStyle(color: _neonGreen, fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: " across Pune, Mumbai & Bengaluru with zero agency markups."),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Role Action Pills
                  Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      _neonPillButton(
                        label: "I'm a Brand Looking to Hire",
                        icon: Icons.business_center_outlined,
                        onPressed: () {
                          AuthSsoDialog.showBrandSignIn(context, widget.appState);
                        },
                      ),
                      InkWell(
                        onTap: () {
                          AuthSsoDialog.showCreatorSignIn(context, widget.appState);
                        },
                        borderRadius: BorderRadius.circular(9999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(9999),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.1),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.stars, size: 15, color: AppTheme.appleGold),
                              SizedBox(width: 7),
                              Text(
                                "I'm a Creator Joining Roster",
                                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 44),

                  // Interactive Product Dashboard Mockup Window
                  _buildHeroProductWindow(context, isWide),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroProductWindow(BuildContext context, bool isWide) {
    final previewCreators = widget.appState.influencers.take(2).toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0E1017),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _purpleBright.withValues(alpha: 0.25),
            blurRadius: 50,
            spreadRadius: 2,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.all(isWide ? 24 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mockup Top Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const PulseLogoMark(size: 24, isBrand: true),
                        const SizedBox(width: 8),
                        const Text(
                          "influencer.io",
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                        if (isWide) ...[
                          const SizedBox(width: 28),
                          const Text("Discover", style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 18),
                          const Text("Unlocked Contacts", style: TextStyle(fontSize: 12, color: Colors.white54)),
                          const SizedBox(width: 18),
                          const Text("Lead Inbox", style: TextStyle(fontSize: 12, color: Colors.white54)),
                        ],
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: _neonGreen.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(9999),
                            border: Border.all(color: _neonGreen.withValues(alpha: 0.6)),
                          ),
                          child: const Text(
                            "Promo • ₹0 Inquiry Active",
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _neonGreen),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(color: Colors.white10, height: 1),
                const SizedBox(height: 18),

                // Mockup Body Split
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left Filter Column (wide only)
                    if (isWide)
                      Container(
                        width: 210,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141722),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("REGIONAL FILTERS", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _neonGreen, letterSpacing: 0.7)),
                            const SizedBox(height: 12),
                            _mockupFilterPill("City", "Pune • Maharashtra", true),
                            const SizedBox(height: 8),
                            _mockupFilterPill("Niche", "Food & Tech", false),
                            const SizedBox(height: 8),
                            _mockupFilterPill("Budget", "₹1,000 – ₹5,000", false),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: _purpleBright.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: _lavender.withValues(alpha: 0.4)),
                              ),
                              child: const Center(
                                child: Text("Local Discovery Active", style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (isWide) const SizedBox(width: 18),

                    // Right Creator Directory Preview Cards
                    Expanded(
                      child: Column(
                        children: [
                          for (final creator in previewCreators) ...[
                            _buildMockupCreatorRow(context, creator, isWide),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Floating Walkthrough Callout Card (Bottom Right)
          if (isWide)
            Positioned(
              right: 20,
              bottom: 18,
              child: Container(
                width: 270,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xF212131B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                  boxShadow: const [
                    BoxShadow(color: Colors.black87, blurRadius: 24, offset: Offset(0, 8)),
                  ],
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Direct Creator Outreach",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "Watch video reels, connect on WhatsApp & send inquiries for ₹0.",
                            style: TextStyle(fontSize: 11, color: Colors.white60, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "01",
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w300,
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _mockupFilterPill(String label, String value, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: active ? _neonGreen.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: active ? _neonGreen.withValues(alpha: 0.45) : Colors.white10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          Flexible(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMockupCreatorRow(BuildContext context, Influencer creator, bool isWide) {
    return InkWell(
      onTap: () => InfluencerDetailModal.show(context, creator, widget.appState),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF141722),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                creator.portfolioImages.isNotEmpty
                    ? creator.portfolioImages[0]
                    : "https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80",
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 48,
                  height: 48,
                  color: AppTheme.surfaceElevated,
                  child: const Icon(Icons.person, color: Colors.white54),
                ),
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
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.verified, size: 13, color: _neonGreen),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    "${creator.category} • ${creator.city} • ${creator.followersCount} Reach",
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: Colors.white60),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _lavender.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _lavender.withValues(alpha: 0.35)),
              ),
              child: Text(
                "₹${creator.pricePerReel.toInt()} / reel",
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. CREATOR ORBIT SHOWCASE + WHY INFLUENCER PULSE
  // ---------------------------------------------------------------------------
  Widget _buildCreatorOrbitAndWhySection(BuildContext context, bool isWide) {
    final orbitCreators = widget.appState.influencers.take(4).toList();

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF090616),
            Color(0xFF28126E),
            Color(0xFF140938),
            Colors.black,
          ],
          stops: [0.0, 0.28, 0.58, 0.85],
        ),
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1120),
          padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 72),
          child: Column(
            children: [
              // Discover & Analyze Winning Creators
              const Text(
                "Discover & Analyze",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 38, fontWeight: FontWeight.w500, color: Colors.white, letterSpacing: -1),
              ),
              const Text(
                "Winning Creators",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 38, fontWeight: FontWeight.w500, color: _neonGreen, letterSpacing: -1),
              ),
              const SizedBox(height: 36),

              // Glass Creator Bubbles & Floating Stat Pills
              Wrap(
                spacing: 24,
                runSpacing: 20,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _floatingStatPill("Engagement", "4.9 ★", isLavender: true),
                  for (int i = 0; i < orbitCreators.length; i++)
                    _creatorGlassBubble(context, orbitCreators[i], i == 1 ? 104 : 88),
                  _floatingStatPill("Direct Inquiries", "₹0 FREE", isLavender: false),
                ],
              ),

              const SizedBox(height: 84),

              // WHY INFLUENCER PULSE?
              const Text(
                "WHY INFLUENCER.IO?",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _neonGreen,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(
                    fontSize: isWide ? 38 : 28,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                    letterSpacing: -1,
                    height: 1.15,
                  ),
                  children: const [
                    TextSpan(text: "We Are The First Step For\n"),
                    TextSpan(text: "Every Local Campaign", style: TextStyle(color: _neonGreen)),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // 3-Column Dark Value Cards (Discover, Analyze, Send Inquiry)
              LayoutBuilder(
                builder: (ctx, constraints) {
                  final isNarrow = constraints.maxWidth < 760;
                  final cards = [
                    _buildValueCard(
                      icon: Icons.search,
                      title: "Discover",
                      desc: "Filter hyper-local Food, Tech, Lifestyle & Fitness creators by city, reel budget, and audience reach.",
                    ),
                    _buildValueCard(
                      icon: Icons.visibility_outlined,
                      title: "Analyze",
                      desc: "Watch live Instagram Reels & YouTube Shorts inside profiles, inspect brand collabs & verified ratings.",
                    ),
                    _buildValueCard(
                      icon: Icons.flash_on,
                      title: "Send Inquiry",
                      desc: "Unlock verified WhatsApp, mobile numbers & direct emails with zero middleman commissions.",
                    ),
                  ];

                  if (isNarrow) {
                    return Column(
                      children: [
                        cards[0],
                        const SizedBox(height: 16),
                        cards[1],
                        const SizedBox(height: 16),
                        cards[2],
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cards[0]),
                      const SizedBox(width: 18),
                      Expanded(child: cards[1]),
                      const SizedBox(width: 18),
                      Expanded(child: cards[2]),
                    ],
                  );
                },
              ),

              const SizedBox(height: 36),
              _neonPillButton(
                label: "Explore Live Creators",
                onPressed: () => widget.appState.enterAppWithRole('brand'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _floatingStatPill(String label, String val, {required bool isLavender}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isLavender ? _lavender : const Color(0xFF151926),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLavender ? Colors.white24 : _neonGreen.withValues(alpha: 0.5),
        ),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 16)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "$label  ",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isLavender ? Colors.black87 : Colors.white70,
            ),
          ),
          Text(
            val,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isLavender ? Colors.black : _neonGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _creatorGlassBubble(BuildContext context, Influencer creator, double size) {
    return InkWell(
      onTap: () => InfluencerDetailModal.show(context, creator, widget.appState),
      borderRadius: BorderRadius.circular(size),
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.45),
              _purpleBright.withValues(alpha: 0.5),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: _purpleBright.withValues(alpha: 0.35),
              blurRadius: 20,
            ),
          ],
        ),
        child: ClipOval(
          child: Image.network(
            creator.portfolioImages.isNotEmpty
                ? creator.portfolioImages[0]
                : "https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80",
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: AppTheme.surfaceElevated,
              child: const Icon(Icons.person, color: Colors.white70, size: 32),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildValueCard({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _cardBlack,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _neonGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _neonGreen.withValues(alpha: 0.35)),
                ),
                child: Icon(icon, size: 18, color: _neonGreen),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            desc,
            style: const TextStyle(fontSize: 13.5, color: Color(0xFF9CA3AF), height: 1.5),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. TABBED FEATURE SHOWCASE ("Regional Creators, Connected With Precision")
  // ---------------------------------------------------------------------------
  Widget _buildFeaturesShowcaseSection(BuildContext context, bool isWide) {
    final tabs = [
      (
        icon: Icons.explore,
        title: "Hyper-Local Geo Search",
        desc: "Search verified regional creators across Pune, Mumbai, Bengaluru & Delhi NCR by niche and budget.",
        kpi1: ("Avg Reel Rate", "₹1,800"),
        kpi2: ("Avg Reach", "125K+"),
        kpi3: ("Agency Cut", "0%"),
        listTitle: "Top Local Categories",
        items: ["Food & Artisanal Cafes", "Tech & Consumer Gadgets", "Fashion & Streetwear", "Health, Fitness & Lifestyle"],
      ),
      (
        icon: Icons.play_circle_outline,
        title: "Omni-Channel Video & Reels",
        desc: "Preview embedded Instagram Reels, Posts & YouTube Shorts directly inside creator media kits.",
        kpi1: ("Media Kits", "Synced"),
        kpi2: ("Reel Previews", "Instant"),
        kpi3: ("Turnaround", "48 hrs"),
        listTitle: "Supported Platforms",
        items: ["Instagram Reels & Posts", "YouTube Shorts & Reviews", "WhatsApp Direct Connect", "Verified Portfolio Galleries"],
      ),
      (
        icon: Icons.verified_user_outlined,
        title: "Quick Sign-In & Verified Brands",
        desc: "Instant Google Single Sign-On for brands & creators with mandatory first-time business verification.",
        kpi1: ("Sign-In", "With Google"),
        kpi2: ("Brand Check", "Mandatory"),
        kpi3: ("Onboarding", "< 60s"),
        listTitle: "Verified Brand Profile Fields",
        items: ["Registered Business Name", "Verified Physical Address", "Owner / Account Manager Name", "Direct Verified Mobile Number"],
      ),
      (
        icon: Icons.send,
        title: "Direct Inquiries & Lead Alerts",
        desc: "Send direct inquiries at ₹0 promo. Creators get instant alerts and see your business details on every inquiry.",
        kpi1: ("Inquiry Fee", "₹0 FREE"),
        kpi2: ("Privacy First", "Active"),
        kpi3: ("Lead Sync", "Real-Time"),
        listTitle: "Two-Tier Lead Visibility",
        items: ["Profile Views: Initials + Location", "Direct Inquiries: Full Phone Unlocked", "Instant Creator Feed Alerts", "Saved Unlocked Contacts Vault"],
      ),
    ];

    final active = tabs[_activeFeatureTab];

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black,
            _purpleDark,
            _purpleMid,
            Colors.black,
          ],
          stops: [0.0, 0.2, 0.72, 1.0],
        ),
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1120),
          padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 72),
          child: Column(
            children: [
              const Text(
                "India's Regional Creators,",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 38, fontWeight: FontWeight.w500, color: Colors.white, letterSpacing: -1),
              ),
              const Text(
                "Connected Directly",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 38, fontWeight: FontWeight.w500, color: _neonGreen, letterSpacing: -1),
              ),
              const SizedBox(height: 36),

              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 18),
                    padding: EdgeInsets.all(isWide ? 32 : 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _purpleBright,
                          Color(0xFF42289B),
                          Color(0xFF1D1535),
                        ],
                      ),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                    ),
                    child: LayoutBuilder(
                      builder: (ctx, constraints) {
                        final split = constraints.maxWidth > 760;
                        final leftTabs = Column(
                          children: List.generate(tabs.length, (idx) {
                            final item = tabs[idx];
                            final isSelected = idx == _activeFeatureTab;
                            return Column(
                              children: [
                                InkWell(
                                  onTap: () => setState(() => _activeFeatureTab = idx),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? const Color(0xFF0E1513)
                                                : Colors.white.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(
                                              color: isSelected ? _neonGreen : Colors.white24,
                                            ),
                                          ),
                                          child: Icon(
                                            item.icon,
                                            size: 18,
                                            color: isSelected ? _neonGreen : Colors.white70,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.title,
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                  color: isSelected ? Colors.white : Colors.white70,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                item.desc,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  color: isSelected
                                                      ? Colors.white.withValues(alpha: 0.85)
                                                      : Colors.white54,
                                                  height: 1.45,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (idx < tabs.length - 1)
                                  Divider(color: Colors.white.withValues(alpha: 0.15), height: 1),
                              ],
                            );
                          }),
                        );

                        final rightPreview = Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: _previewMetricBox(active.kpi1.$1, active.kpi1.$2)),
                                  const SizedBox(width: 10),
                                  Expanded(child: _previewMetricBox(active.kpi2.$1, active.kpi2.$2)),
                                  const SizedBox(width: 10),
                                  Expanded(child: _previewMetricBox(active.kpi3.$1, active.kpi3.$2)),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF13151E),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.white12),
                                  boxShadow: const [
                                    BoxShadow(color: Colors.black45, blurRadius: 20, offset: Offset(0, 8)),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          active.listTitle,
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: _neonGreen.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(9999),
                                          ),
                                          child: const Text("LIVE", style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: _neonGreen)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    for (int i = 0; i < active.items.length; i++) ...[
                                      Row(
                                        children: [
                                          Text(
                                            "#${i + 1}",
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _neonGreen),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              active.items[i],
                                              style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500),
                                            ),
                                          ),
                                          const Icon(Icons.check_circle_outline, size: 15, color: _neonGreen),
                                        ],
                                      ),
                                      if (i < active.items.length - 1) const SizedBox(height: 10),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );

                        if (!split) {
                          return Column(
                            children: [
                              const SizedBox(height: 12),
                              leftTabs,
                              const SizedBox(height: 20),
                              rightPreview,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 5, child: leftTabs),
                            const SizedBox(width: 28),
                            Expanded(flex: 6, child: rightPreview),
                          ],
                        );
                      },
                    ),
                  ),

                  // Top Floating Pill Badge ("Features")
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1513),
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(color: _neonGreen, width: 1.1),
                      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 12)],
                    ),
                    child: const Text(
                      "Features",
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _previewMetricBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF13151E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: Colors.white54),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _neonGreen),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. FEATURED REGIONAL CREATORS PREVIEW GRID
  // ---------------------------------------------------------------------------
  Widget _buildFeaturedCreatorsSection(BuildContext context, bool isWide) {
    final sample = widget.appState.influencers.take(3).toList();

    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 64),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            children: [
              const Text(
                "VERIFIED TALENT ROSTER",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _neonGreen, letterSpacing: 1.4),
              ),
              const SizedBox(height: 10),
              const Text(
                "Featured Regional Creators",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 36, fontWeight: FontWeight.w500, color: Colors.white, letterSpacing: -1),
              ),
              const SizedBox(height: 8),
              const Text(
                "Preview live creator profiles across Maharashtra, Karnataka & Delhi NCR",
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
              ),
              const SizedBox(height: 32),

              LayoutBuilder(
                builder: (ctx, constraints) {
                  final useRow = constraints.maxWidth >= 780;
                  final cards = sample.map((creator) {
                    return InkWell(
                      onTap: () => InfluencerDetailModal.show(context, creator, widget.appState),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _cardBlack,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                              child: CreatorMediaHeaderCarousel(
                                influencer: creator,
                                onCardTapped: () => InfluencerDetailModal.show(context, creator, widget.appState),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          creator.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        "₹${creator.pricePerReel.toInt()} / reel",
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _neonGreen),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "${creator.category} • ${creator.city}",
                                    style: const TextStyle(fontSize: 12, color: _lavender),
                                  ),
                                  const SizedBox(height: 14),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 38,
                                    child: OutlinedButton(
                                      onPressed: () => InfluencerDetailModal.show(context, creator, widget.appState),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: BorderSide(color: _neonGreen.withValues(alpha: 0.65)),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9999)),
                                      ),
                                      child: const Text("View Profile", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList();

                  if (useRow && cards.length == 3) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: cards[0]),
                        const SizedBox(width: 18),
                        Expanded(child: cards[1]),
                        const SizedBox(width: 18),
                        Expanded(child: cards[2]),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      for (int i = 0; i < cards.length; i++) ...[
                        cards[i],
                        if (i < cards.length - 1) const SizedBox(height: 18),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. WHO IS IT FOR? HORIZONTAL CARDS
  // ---------------------------------------------------------------------------
  Widget _buildWhoIsItForSection(BuildContext context, bool isWide) {
    final segments = [
      ("LOCAL CAFÉS & HOSPITALITY", "Bring regional food bloggers in-store this weekend with transparent per-reel pricing."),
      ("D2C & FASHION BRANDS", "Partner with hyper-local style & lifestyle creators who convert regional audiences fast."),
      ("MARKETING AGENCIES", "Build regional creator shortlists in minutes and export direct WhatsApp contacts cleanly."),
      ("TECH & GADGET LAUNCHES", "Send review units to trusted regional tech reviewers across Pune, Mumbai & Bengaluru."),
      ("TALENT & CREATOR STUDIOS", "Claim your free early access Gold plan and receive direct brand inquiries."),
    ];

    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 56),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            children: [
              const Text(
                "Who Is It For?",
                style: TextStyle(fontSize: 36, fontWeight: FontWeight.w500, color: _neonGreen, letterSpacing: -1),
              ),
              const SizedBox(height: 30),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: segments.map((seg) {
                    return Container(
                      width: 280,
                      margin: const EdgeInsets.only(right: 16),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: _cardBlack,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            seg.$1,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            seg.$2,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF), height: 1.45),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. HOW INFLUENCER PULSE COMPARES
  // ---------------------------------------------------------------------------
  Widget _buildComparisonSection(BuildContext context, bool isWide) {
    final rows = [
      ("Regional Creator Access", "100% Verified Local", "Limited", "Manual Search"),
      ("Agency Commission", "0% Markup", "30–50% Fee", "15–25% Fee"),
      ("Direct Phone & WhatsApp", "check", "dash", "dash"),
      ("Send Brand Inquiry Cost", "promo49", "High Retainers", "Paid Credits"),
      ("Real-Time Lead Alerts", "check", "dash", "dash"),
      ("Creator Early Access", "FREE Gold Tier", "Paid Commission", "Locked"),
    ];

    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 72),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(
                    fontSize: isWide ? 38 : 28,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                  children: const [
                    TextSpan(text: "How influencer.io "),
                    TextSpan(text: "Compares", style: TextStyle(color: _neonGreen)),
                  ],
                ),
              ),
              const SizedBox(height: 36),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: isWide ? 936 : 740,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _obsidian,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                    ),
                    child: Column(
                      children: [
                        // Header Row
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                          ),
                          child: Row(
                            children: [
                              const Expanded(flex: 3, child: Text("Capability", style: TextStyle(fontSize: 13, color: Colors.white54, fontWeight: FontWeight.w600))),
                              Expanded(
                                flex: 3,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: _purpleDark,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: _neonGreen.withValues(alpha: 0.65)),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      PulseLogoMark(size: 18, isBrand: true),
                                      SizedBox(width: 6),
                                      Text("influencer.io", style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white)),
                                    ],
                                  ),
                                ),
                              ),
                              const Expanded(flex: 2, child: Center(child: Text("Agencies", style: TextStyle(fontSize: 13, color: Colors.white60, fontWeight: FontWeight.w600)))),
                              const Expanded(flex: 2, child: Center(child: Text("Spreadsheets", style: TextStyle(fontSize: 13, color: Colors.white60, fontWeight: FontWeight.w600)))),
                            ],
                          ),
                        ),
                        // Rows
                        for (int i = 0; i < rows.length; i++)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                            decoration: BoxDecoration(
                              border: i < rows.length - 1
                                  ? Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)))
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(rows[i].$1, style: const TextStyle(fontSize: 13.5, color: Colors.white, fontWeight: FontWeight.w500)),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Center(child: _comparisonCell(rows[i].$2, highlighted: true)),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Center(child: _comparisonCell(rows[i].$3, highlighted: false)),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Center(child: _comparisonCell(rows[i].$4, highlighted: false)),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _comparisonCell(String value, {required bool highlighted}) {
    if (value == "check") {
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _neonGreen.withValues(alpha: 0.16),
          border: Border.all(color: _neonGreen),
        ),
        child: const Icon(Icons.check, size: 13, color: _neonGreen),
      );
    }
    if (value == "dash") {
      return const Text("—", style: TextStyle(fontSize: 16, color: Colors.white38));
    }
    if (value == "promo49") {
      return RichText(
        textAlign: TextAlign.center,
        text: const TextSpan(
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _neonGreen),
          children: [
            TextSpan(text: "₹0 FREE (Promo "),
            TextSpan(
              text: "₹49",
              style: TextStyle(decoration: TextDecoration.lineThrough, color: Colors.white54, fontWeight: FontWeight.w500),
            ),
            TextSpan(text: ")"),
          ],
        ),
      );
    }
    return Text(
      value,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 13,
        fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
        color: highlighted ? _neonGreen : Colors.white60,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 7. FAQ ACCORDION (2-COLUMN ASYMMETRIC SPLIT)
  // ---------------------------------------------------------------------------
  Widget _buildFaqSection(BuildContext context, bool isWide) {
    final faqs = [
      (
        "How does Brand sign-in & onboarding work?",
        "Click Sign In as a Brand to continue with Google. On your first login, enter your business name, address, your name, and mobile number (email is optional) before exploring creators."
      ),
      (
        "How much does it cost to send an inquiry to a creator?",
        "Sending a direct collaboration inquiry and unlocking verified phone & WhatsApp details is currently ₹0 FREE (early access promo, down from ₹49) with zero agency markups."
      ),
      (
        "What do creators see when a brand views their profile?",
        "If a brand only views a creator profile without sending an inquiry, free-tier creators see an alert that someone viewed their profile and can upgrade to Gold or Burgundy membership to reveal their name & contact number."
      ),
      (
        "Are creator reels & portfolios updated live?",
        "Yes! Creators publish real media kits, portfolio images, and embedded Instagram Reels or YouTube Shorts in their verified showcase."
      ),
      (
        "How fast can a brand launch a local campaign?",
        "Under 2 minutes: sign in with Google, complete your business profile, filter creators by neighborhood & reel rate, and message them directly."
      ),
    ];

    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 72),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              final split = constraints.maxWidth > 760;

              final leftCol = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    "Questions We\nGet Asked A Lot",
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                      height: 1.15,
                      letterSpacing: -1,
                    ),
                  ),
                  SizedBox(height: 14),
                  Text(
                    "Still have questions? Write to us at shiftlogiciq@gmail.com",
                    style: TextStyle(fontSize: 13.5, color: Color(0xFF9CA3AF)),
                  ),
                ],
              );

              final rightCol = Column(
                children: List.generate(faqs.length, (idx) {
                  final expanded = idx == _expandedFaqIndex;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1015),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: expanded ? _neonGreen.withValues(alpha: 0.45) : Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: InkWell(
                      onTap: () => setState(() => _expandedFaqIndex = expanded ? -1 : idx),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    faqs[idx].$1,
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Colors.white),
                                  ),
                                ),
                                Icon(
                                  expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                  color: expanded ? _neonGreen : Colors.white60,
                                ),
                              ],
                            ),
                            if (expanded) ...[
                              const SizedBox(height: 12),
                              Text(
                                faqs[idx].$2,
                                style: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF), height: 1.5),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );

              if (!split) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    leftCol,
                    const SizedBox(height: 28),
                    rightCol,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: leftCol),
                  const SizedBox(width: 48),
                  Expanded(flex: 6, child: rightCol),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 8. PRE-FOOTER CTA ("Ready To Get Influenced?")
  // ---------------------------------------------------------------------------
  Widget _buildPreFooterCtaSection(BuildContext context, bool isWide) {
    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 72),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              Text(
                "Ready To Launch\nYour Next Campaign?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isWide ? 44 : 30,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                  height: 1.15,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(height: 14),
              RichText(
                textAlign: TextAlign.center,
                text: const TextSpan(
                  style: TextStyle(fontSize: 13.5, color: _neonGreen, fontWeight: FontWeight.w600),
                  children: [
                    TextSpan(text: "Brand Inquiries ("),
                    TextSpan(
                      text: "₹49",
                      style: TextStyle(decoration: TextDecoration.lineThrough, color: Colors.white54),
                    ),
                    TextSpan(text: " ₹0 Early Access)  •  Creator Gold ("),
                    TextSpan(
                      text: "₹149",
                      style: TextStyle(decoration: TextDecoration.lineThrough, color: Colors.white54),
                    ),
                    TextSpan(text: " FREE 90 Days)"),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  _neonPillButton(
                    label: "Brand Sign In",
                    icon: Icons.business_center_outlined,
                    onPressed: () => AuthSsoDialog.showBrandSignIn(context, widget.appState),
                  ),
                  InkWell(
                    onTap: () => AuthSsoDialog.showCreatorSignIn(context, widget.appState),
                    borderRadius: BorderRadius.circular(9999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                      decoration: BoxDecoration(
                        color: AppTheme.appleGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(9999),
                        border: Border.all(color: AppTheme.appleGold, width: 1.2),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.stars, size: 15, color: AppTheme.appleGold),
                          SizedBox(width: 7),
                          Text(
                            "Creator Sign In",
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 9. ATMOSPHERIC VIOLET RADIAL-ARC FOOTER
  // ---------------------------------------------------------------------------
  Widget _buildFooterSection(BuildContext context, bool isWide) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.55, 1.15),
          radius: 1.25,
          colors: [
            Color(0xFF6B4EFF),
            Color(0xFF28126E),
            Color(0xFF0A0518),
            Colors.black,
          ],
          stops: [0.0, 0.35, 0.7, 1.0],
        ),
      ),
      padding: EdgeInsets.fromLTRB(isWide ? 48 : 20, 64, isWide ? 48 : 20, 28),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (isWide)
                    const Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              PulseLogoMark(size: 30, isBrand: true),
                              SizedBox(width: 10),
                              Text(
                                "influencer.io",
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                            ],
                          ),
                          SizedBox(height: 12),
                          Text(
                            "Connecting regional Indian brands and micro-creators directly without agency markups.",
                            style: TextStyle(fontSize: 13, color: Colors.white70, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Quick Links", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                        const SizedBox(height: 14),
                        _footerLink("Features", () => _scrollToSection(_featuresKey)),
                        _footerLink("Featured Creators", () => _scrollToSection(_creatorsKey)),
                        _footerLink("Compare", () => _scrollToSection(_compareKey)),
                        _footerLink("FAQs", () => _scrollToSection(_faqKey)),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Get Started", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                        const SizedBox(height: 14),
                        _footerLink("Brand Sign In", () => AuthSsoDialog.show(context, widget.appState, targetRole: 'brand')),
                        _footerLink("Creator Sign In", () => AuthSsoDialog.show(context, widget.appState, targetRole: 'influencer')),
                        _footerLink("Explore Directory", () => widget.appState.enterAppWithRole('brand')),
                        _footerLink("Support: shiftlogiciq@gmail.com", () {}),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  "influencer.io",
                  style: TextStyle(
                    fontSize: isWide ? 112 : 48,
                    fontWeight: FontWeight.w800,
                    color: Colors.white.withValues(alpha: 0.08),
                    letterSpacing: -3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _footerLink(String title, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        child: Text(
          title,
          style: const TextStyle(fontSize: 13, color: Colors.white70),
        ),
      ),
    );
  }
}

class _OrbitalCurvesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final center = Offset(size.width / 2, -size.height * 0.12);
    for (int i = 1; i <= 5; i++) {
      final radius = size.width * (0.38 + i * 0.14);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        math.pi * 0.08,
        math.pi * 0.84,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
