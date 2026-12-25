import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/pulse_logo.dart';
import 'auth_sso_dialog.dart';
import 'brand_campaigns_view.dart';
import 'brand_discovery_view.dart';
import 'brand_onboarding_modal.dart';
import 'influencer_detail_modal.dart';
import 'influencer_onboarding_wizard.dart';
import 'landing_page_view.dart';
import 'notification_engine_view.dart';
import 'profile_settings_modal.dart';
import 'support_faq_view.dart';
import 'paywall_modal.dart';

class HomeShell extends StatefulWidget {
  final AppState appState;

  const HomeShell({super.key, required this.appState});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedTabIndex = 0;

  @override
  void didUpdateWidget(covariant HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appState.currentRole != widget.appState.currentRole) {
      _selectedTabIndex = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;

    // If user is not inside the app dashboard, show the Public Landing Page!
    if (!state.isInApp) {
      return LandingPageView(appState: state);
    }

    final isBrand = state.isBrand;
    final isSubscribed = state.brandUser.isSubscribed;
    final isWide = MediaQuery.of(context).size.width > 1080;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Ambient background glow
          Positioned(
            top: -150,
            left: MediaQuery.of(context).size.width / 2 - 300,
            width: 600,
            height: 400,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    (isBrand ? AppTheme.appleBlue : AppTheme.appleGold).withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.7],
                ),
              ),
            ),
          ),

          // Main Column layout
          Column(
            children: [
              // Top Frosted Navigation Bar
              _buildTopNavBar(isWide, state, isBrand, isSubscribed),

              // Active Tab Content
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _buildCurrentTabContent(state, isBrand),
                ),
              ),

              // Mobile / Compact Bottom Navigation Bar
              if (!isWide && state.isOnboarded)
                Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: isBrand
                              ? [
                                  _buildNavTabItem("Discover", 0, Icons.explore_outlined),
                                  _buildNavTabItem("Unlocked", 1, Icons.contact_phone_outlined),
                                  _buildNavTabItem("Campaigns", 2, Icons.qr_code_scanner_rounded),
                                  _buildNavTabItem("Support", 3, Icons.help_outline),
                                ]
                              : [
                                  _buildNavTabItem("Leads", 0, Icons.dashboard_outlined),
                                  _buildNavTabItem("Support", 1, Icons.help_outline),
                                ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // Bottom Floating Status Banner
          if (state.statusBanner != null)
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 580),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.appleBlue.withValues(alpha: 0.4)),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black87,
                        blurRadius: 30,
                        spreadRadius: 4,
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline, color: AppTheme.appleGreen, size: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          state.statusBanner!,
                          style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16, color: AppTheme.textSecondary),
                        onPressed: () => state.clearStatusBanner(),
                      )
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopNavBar(bool isWide, AppState state, bool isBrand, bool isSubscribed) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 12, vertical: isWide ? 14 : 10),
      decoration: BoxDecoration(
        color: AppTheme.background.withValues(alpha: 0.85),
        border: const Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            // Logo & Return to Landing Page
            Flexible(
              flex: isWide ? 0 : 1,
              child: InkWell(
                onTap: () {
                  state.goToHome();
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PulseLogoMark(size: isWide ? 32 : 28, isBrand: isBrand),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        "influencer.io",
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontSize: isWide ? null : 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: (isBrand ? AppTheme.appleBlue : AppTheme.appleGold).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isBrand ? "BRAND" : "CREATOR",
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: isBrand ? AppTheme.appleBlue : AppTheme.appleGold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // On wide screens, keep quick Brand/Creator Profile shortcut on the left
            if (isWide && isBrand) ...[
              const SizedBox(width: 14),
              InkWell(
                onTap: () => ProfileSettingsModal.show(context, state),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.menu, size: 14, color: AppTheme.appleBlue),
                      const SizedBox(width: 6),
                      if (state.userPhotoUrl.isNotEmpty) ...[
                        CircleAvatar(
                          radius: 8,
                          backgroundImage: NetworkImage(state.userPhotoUrl),
                        ),
                        const SizedBox(width: 6),
                      ],
                      const Text(
                        "Brand Profile",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (isWide && !isBrand) ...[
              const SizedBox(width: 14),
              InkWell(
                onTap: () => setState(() => _selectedTabIndex = 99),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _selectedTabIndex == 99
                        ? AppTheme.appleGold.withValues(alpha: 0.2)
                        : AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _selectedTabIndex == 99 ? AppTheme.appleGold : AppTheme.borderSubtle,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 9,
                        backgroundImage: NetworkImage(
                          state.activeInfluencer.portfolioImages.isNotEmpty
                              ? state.activeInfluencer.portfolioImages[0]
                              : "https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=200&q=80",
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        "Creator Profile",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: _selectedTabIndex == 99 ? FontWeight.w700 : FontWeight.w500,
                          color: _selectedTabIndex == 99 ? AppTheme.appleGold : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            SizedBox(width: isWide ? 24 : 8),

            // Center Navigation Tabs
            if (isWide)
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: isBrand
                        ? [
                            _buildNavTabItem("Discover Feed", 0, Icons.explore_outlined),
                            _buildNavTabItem("Unlocked Contacts", 1, Icons.contact_phone_outlined),
                            _buildNavTabItem("Campaigns", 2, Icons.qr_code_scanner_rounded),
                            _buildNavTabItem("Support & FAQs", 3, Icons.help_outline),
                          ]
                        : [
                            _buildNavTabItem("Leads Dashboard", 0, Icons.dashboard_outlined),
                            _buildNavTabItem("Support & FAQs", 1, Icons.help_outline),
                          ],
                  ),
                ),
              ),

            // Right Profile & Quick Actions
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isBrand && isWide) ...[
                  InkWell(
                    onTap: () {
                      PaywallModal.show(context, state, target: 'influencer_upgrade');
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppTheme.appleGold.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.appleGold.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.stars, size: 14, color: AppTheme.appleGold),
                          const SizedBox(width: 6),
                          Text(
                            state.activeInfluencer.membershipTier.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.appleGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],

                // Preview Switcher (only shown to signed-out visitors; authenticated users stay locked to their account role)
                if (!state.isAuthenticated) ...[
                  InkWell(
                    onTap: () {
                      state.switchRole(isBrand ? 'influencer' : 'brand');
                      setState(() => _selectedTabIndex = 0);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: isWide ? 10 : 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.swap_horiz, size: 15, color: isBrand ? AppTheme.appleBlue : AppTheme.appleGold),
                          const SizedBox(width: 4),
                          Text(
                            isWide
                                ? (isBrand ? "Preview Creator" : "Preview Brand")
                                : (isBrand ? "Creator" : "Brand"),
                            style: const TextStyle(fontSize: 11.5, color: AppTheme.textPrimary, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: isWide ? 10 : 6),
                ],

                // Separate Brand Sign In & Creator Sign In buttons for guests
                if (!state.isAuthenticated) ...[
                  if (isWide) ...[
                    InkWell(
                      onTap: () => AuthSsoDialog.showBrandSignIn(context, state),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppTheme.appleBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.business_center_outlined, size: 14, color: Colors.white),
                            SizedBox(width: 5),
                            Text(
                              "Brand Sign In",
                              style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => AuthSsoDialog.showCreatorSignIn(context, state),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppTheme.appleGold,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.stars, size: 14, color: Colors.black),
                            SizedBox(width: 5),
                            Text(
                              "Creator Sign In",
                              style: TextStyle(fontSize: 12, color: Colors.black, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else
                    InkWell(
                      onTap: () => isBrand
                          ? AuthSsoDialog.showBrandSignIn(context, state)
                          : AuthSsoDialog.showCreatorSignIn(context, state),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: isBrand ? AppTheme.appleBlue : AppTheme.appleGold,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isBrand ? Icons.business_center_outlined : Icons.stars,
                              size: 13,
                              color: isBrand ? Colors.white : Colors.black,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isBrand ? "Brand Login" : "Creator Login",
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isBrand ? Colors.white : Colors.black,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ] else
                  InkWell(
                    onTap: () {
                      ProfileSettingsModal.show(context, state);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: isWide ? 10 : 7, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (state.userPhotoUrl.isNotEmpty)
                            CircleAvatar(
                              radius: 9,
                              backgroundImage: NetworkImage(state.userPhotoUrl),
                            )
                          else
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: isBrand ? AppTheme.appleBlue : AppTheme.appleGold,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  (state.userName.isNotEmpty ? state.userName[0] : (state.userEmail.isNotEmpty ? state.userEmail[0] : 'U')).toUpperCase(),
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.black),
                                ),
                              ),
                            ),
                          if (isWide && state.userEmail.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: Text(
                                state.userEmail,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                          const SizedBox(width: 5),
                          const Icon(Icons.settings_outlined, size: 14, color: AppTheme.textSecondary),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavTabItem(String label, int index, IconData icon) {
    final isSelected = _selectedTabIndex == index;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: TextButton.icon(
        onPressed: () => setState(() => _selectedTabIndex = index),
        icon: Icon(
          icon,
          size: 16,
          color: isSelected ? (widget.appState.isBrand ? AppTheme.appleBlue : AppTheme.appleGold) : AppTheme.textSecondary,
        ),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? Colors.white : AppTheme.textSecondary,
          ),
        ),
        style: TextButton.styleFrom(
          backgroundColor: isSelected ? AppTheme.surfaceElevated : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  Widget _buildCurrentTabContent(AppState state, bool isBrand) {
    // 1. If Brand user is not yet onboarded, show Brand Onboarding view first!
    if (isBrand && !state.isOnboarded) {
      return _buildBrandOnboardingView(state);
    }

    // 2. If Creator user is not yet onboarded, show Creator Onboarding Wizard first!
    if (!isBrand && !state.isOnboarded) {
      return InfluencerOnboardingWizard(
        appState: state,
        onGoToLeads: () => setState(() => _selectedTabIndex = 0),
      );
    }

    // Normal Onboarded Views
    if (isBrand) {
      switch (_selectedTabIndex) {
        case 0:
          return BrandDiscoveryView(
            appState: state,
            onSelectInfluencer: (creator) {
              state.recordProfileClick(creator, state.filteredInfluencers);
              final isWide = MediaQuery.of(context).size.width > 900;
              if (isWide) {
                state.selectInspectorInfluencer(creator);
              } else {
                InfluencerDetailModal.show(context, creator, state);
              }
            },
          );
        case 1:
          return _buildUnlockedLeadsView(state);
        case 2:
          return BrandCampaignsView(appState: state);
        case 3:
          return SupportFaqView(appState: state);
        default:
          return BrandDiscoveryView(
            appState: state,
            onSelectInfluencer: (creator) {
              state.recordProfileClick(creator, state.filteredInfluencers);
              final isWide = MediaQuery.of(context).size.width > 900;
              if (isWide) {
                state.selectInspectorInfluencer(creator);
              } else {
                InfluencerDetailModal.show(context, creator, state);
              }
            },
          );
      }
    } else {
      // Creator: only Leads Dashboard and Support & FAQs (or Creator Profile if tab index is 99)
      switch (_selectedTabIndex) {
        case 0:
          return NotificationEngineView(appState: state);
        case 1:
          return SupportFaqView(appState: state);
        case 99:
          return InfluencerOnboardingWizard(
            appState: state,
            onGoToLeads: () => setState(() => _selectedTabIndex = 0),
          );
        default:
          return NotificationEngineView(appState: state);
      }
    }
  }

  // Inline Brand Onboarding View for first-time brand SSO log-ins
  Widget _buildBrandOnboardingView(AppState state) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
        child: BrandOnboardingForm(appState: state),
      ),
    );
  }

  // Brand Unlocked Leads View
  Widget _buildUnlockedLeadsView(AppState state) {
    final unlocked = state.unlockedInfluencers;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Unlocked Creator Contacts",
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Direct phone numbers, emails, and social handles unlocked for your campaigns.",
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              if (unlocked.isEmpty)
                Container(
                  padding: const EdgeInsets.all(40),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.contact_phone_outlined, size: 40, color: AppTheme.textTertiary),
                      const SizedBox(height: 14),
                      const Text(
                        "No creator contacts unlocked yet.",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        "Browse creators in the Discover Feed and send an inquiry to unlock their contact details.",
                        style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: () => setState(() => _selectedTabIndex = 0),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.appleBlue,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text("Explore Creators in Discover Feed"),
                      )
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: unlocked.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (ctx, idx) {
                    final creator = unlocked[idx];
                    return Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              creator.portfolioImages.isNotEmpty
                                  ? creator.portfolioImages[0]
                                  : "https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=200&q=80",
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      creator.name,
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.surfaceElevated,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        creator.category,
                                        style: const TextStyle(fontSize: 10, color: AppTheme.appleBlue, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "${creator.canShareDirectPhone ? 'Phone: ${creator.contactPrimary}' : 'Phone: Private'} • Email: ${creator.emailWork} • ${creator.city}",
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              InfluencerDetailModal.show(context, creator, state);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.surfaceElevated,
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: AppTheme.borderSubtle),
                            ),
                            child: const Text("View Profile", style: TextStyle(fontSize: 12)),
                          )
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
