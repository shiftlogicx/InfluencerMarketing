import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/influencer.dart';
import '../models/platform_media.dart';
import '../services/app_state.dart';
import '../services/mock_data.dart';
import '../services/web_auth_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/creator_media_header_carousel.dart';
import 'omni_channel_inspector_view.dart';

class BrandDiscoveryView extends StatefulWidget {
  final AppState appState;
  final Function(Influencer) onSelectInfluencer;

  const BrandDiscoveryView({
    super.key,
    required this.appState,
    required this.onSelectInfluencer,
  });

  @override
  State<BrandDiscoveryView> createState() => _BrandDiscoveryViewState();
}

class _BrandDiscoveryViewState extends State<BrandDiscoveryView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.appState.searchQuery;
    // Silently pre-select regional city if location access is available
    _detectRealLocation();
  }

  void _detectRealLocation() async {
    try {
      final res = await WebAuthBridge.getCurrentCoordinates();
      if (res.isSuccess) {
        widget.appState.setCoordinates(res.latitude, res.longitude);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final filtered = state.filteredInfluencers;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 900;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 32 : 16,
        vertical: 24,
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Clean Hero Header
              _buildDiscoveryHero(),

              const SizedBox(height: 22),

              // Filter Controls Bar
              _buildFilterControls(),

              const SizedBox(height: 22),

              // Results Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        "${filtered.length} Creators in ${state.selectedCity}",
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Text(
                          state.selectedCategory,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.appleBlue),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Creators Grid & Split Master-Detail View
              if (filtered.isEmpty)
                _buildEmptyState()
              else if (isWide && state.selectedInspectorInfluencer != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left Column (Feed): 58%
                    Expanded(
                      flex: 58,
                      child: _buildCreatorsGrid(filtered, state, isSplitView: true),
                    ),
                    const SizedBox(width: 24),
                    // Right Column (Inspector): 42%
                    Expanded(
                      flex: 42,
                      child: SizedBox(
                        height: (MediaQuery.of(context).size.height - 150).clamp(520.0, 820.0),
                        child: OmniChannelInspectorView(
                          influencer: state.selectedInspectorInfluencer!,
                          appState: state,
                          onClose: () => state.closeInspector(),
                        ),
                      ),
                    ),
                  ],
                )
              else
                _buildCreatorsGrid(filtered, state, isSplitView: false),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDiscoveryHero() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt, color: AppTheme.appleBlue, size: 13),
              SizedBox(width: 6),
              Text(
                "REGIONAL MICRO-INFLUENCER DIRECTORY",
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.textSecondary, letterSpacing: 0.8),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          "Regional Creators.\nDirect Collaboration.",
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: MediaQuery.of(context).size.width > 700 ? 46 : 32,
              ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Text(
            "Discover verified creators across Pune, Mumbai, Bangalore, and all major regional hubs. Connect directly with zero middleman commissions.",
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterControls() {
    final state = widget.appState;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search row + City selector
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => state.setSearchQuery(val),
                  decoration: InputDecoration(
                    hintText: "Search by creator name, niche, brand collaboration (e.g. Zomato, Tech)...",
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              state.setSearchQuery("");
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 1,
                child: DropdownButtonFormField<String>(
                  value: state.selectedCity,
                  isExpanded: true,
                  dropdownColor: AppTheme.surfaceElevated,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.location_city, size: 18),
                  ),
                  items: MockData.cities.map((city) {
                    return DropdownMenuItem(value: city, child: Text(city));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) state.setCity(val);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Category Chips (Horizontal scrollable)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: MockData.categories.map((cat) {
                final isSelected = state.selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (_) => state.setCategory(cat),
                    selectedColor: AppTheme.appleBlue,
                    backgroundColor: AppTheme.surfaceElevated,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: isSelected ? AppTheme.appleBlue : AppTheme.borderSubtle,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 18),

          // Price Range Slider
          Row(
            children: [
              Text(
                "Price per Reel:",
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  "₹${state.priceRange.start.toInt()} – ₹${state.priceRange.end.toInt()}",
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.appleGold),
                ),
              ),
              Expanded(
                child: RangeSlider(
                  values: state.priceRange,
                  min: 500,
                  max: 20000,
                  divisions: 39,
                  activeColor: AppTheme.appleBlue,
                  inactiveColor: AppTheme.surfaceHigh,
                  onChanged: (newRange) => state.setPriceRange(newRange),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCreatorsGrid(List<Influencer> influencers, AppState state, {bool isSplitView = false}) {
    final screenWidth = MediaQuery.of(context).size.width;
    int crossAxisCount = 3;
    if (isSplitView) {
      crossAxisCount = screenWidth > 1280 ? 2 : 1;
    } else {
      if (screenWidth < 680) {
        crossAxisCount = 1;
      } else if (screenWidth < 1100) {
        crossAxisCount = 2;
      }
    }

    // Group cards into natural content-hugging rows so cards never have huge vertical blank voids
    final List<Widget> rows = [];
    for (int i = 0; i < influencers.length; i += crossAxisCount) {
      final rowItems = influencers.skip(i).take(crossAxisCount).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int j = 0; j < crossAxisCount; j++) ...[
                if (j > 0) const SizedBox(width: 18),
                Expanded(
                  child: j < rowItems.length
                      ? _buildCreatorTeaserCard(
                          rowItems[j],
                          state.isCreatorUnlocked(rowItems[j].id),
                          influencers,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
      if (i + crossAxisCount < influencers.length) {
        rows.add(const SizedBox(height: 18));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Widget _buildCreatorTeaserCard(Influencer creator, bool isUnlocked, List<Influencer> currentFeed) {
    final isBurgundy = creator.isBurgundy;
    final isGold = creator.isGold;
    final isWide = MediaQuery.of(context).size.width > 900;
    final isSelectedInInspector = widget.appState.selectedInspectorInfluencer?.id == creator.id;

    void handleSelectCreator({PlatformMedia? media}) {
      widget.appState.recordProfileClick(creator, currentFeed);
      if (isWide) {
        widget.appState.selectInspectorInfluencer(creator, initialMedia: media);
      } else {
        widget.onSelectInfluencer(creator);
      }
    }

    return InkWell(
      onTap: () => handleSelectCreator(),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelectedInInspector
                ? AppTheme.appleBlue
                : (isBurgundy
                    ? AppTheme.royalBurgundy.withValues(alpha: 0.5)
                    : (isGold ? AppTheme.appleGold.withValues(alpha: 0.4) : AppTheme.borderSubtle)),
            width: isSelectedInInspector ? 2.0 : ((isBurgundy || isGold) ? 1.5 : 1),
          ),
          boxShadow: [
            if (isSelectedInInspector)
              BoxShadow(
                color: AppTheme.appleBlue.withValues(alpha: 0.2),
                blurRadius: 18,
                spreadRadius: 2,
              )
            else if (isBurgundy)
              BoxShadow(
                color: AppTheme.royalBurgundy.withValues(alpha: 0.12),
                blurRadius: 18,
                spreadRadius: 2,
              )
            else if (isGold)
              BoxShadow(
                color: AppTheme.appleGold.withValues(alpha: 0.1),
                blurRadius: 16,
                spreadRadius: 1,
              )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top Media + Creator Identity
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CreatorMediaHeaderCarousel(
                    influencer: creator,
                    onMediaTapped: (media) => handleSelectCreator(media: media),
                    onCardTapped: () => handleSelectCreator(),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (isBurgundy)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: AppTheme.royalBurgundy,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: const Text("BURGUNDY VIP", style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white)),
                              )
                            else if (isGold)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: AppTheme.appleGold,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: const Text("GOLD", style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.black)),
                              )
                            else if (creator.isChannelVerified)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: AppTheme.appleGreen.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(color: AppTheme.appleGreen.withValues(alpha: 0.5)),
                                ),
                                child: const Text("✓ VERIFIED", style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppTheme.appleGreen)),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: const Text("PENDING", style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white60)),
                              ),
                            if (creator.isChannelVerified && (isBurgundy || isGold)) ...[
                              const SizedBox(width: 5),
                              const Icon(Icons.verified, size: 14, color: AppTheme.appleGreen),
                            ],
                            const Spacer(),
                            const Icon(Icons.star, size: 13, color: AppTheme.appleGold),
                            const SizedBox(width: 3),
                            Text(
                              "${creator.rating}",
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          creator.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 12, color: AppTheme.appleBlue),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                "${creator.city}, ${creator.state}",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.white70),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                creator.category,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.appleBlue),
                              ),
                            ),
                            Text(
                              "${creator.followersCount} Followers",
                              style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                        if (creator.collabs.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: creator.collabs.take(3).map((collab) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppTheme.borderFaint),
                                ),
                                child: Text(
                                  collab,
                                  style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              // Bottom Contact Block & Actions (tight, natural vertical rhythm)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isUnlocked
                              ? AppTheme.appleGreen.withValues(alpha: 0.35)
                              : AppTheme.borderSubtle,
                        ),
                      ),
                      child: isUnlocked
                          ? _buildUnlockedContactDetails(creator)
                          : _buildBlurredContactPreview(creator),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 38,
                            child: OutlinedButton(
                              onPressed: () => handleSelectCreator(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: isSelectedInInspector ? AppTheme.appleBlue.withValues(alpha: 0.2) : Colors.transparent,
                                side: BorderSide(
                                  color: isSelectedInInspector ? AppTheme.appleBlue : AppTheme.borderSubtle,
                                ),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              child: Text(
                                isSelectedInInspector ? "Viewing" : "View Profile",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                        if (!isUnlocked) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: SizedBox(
                              height: 38,
                              child: ElevatedButton(
                                onPressed: () {
                                  widget.appState.unlockDirectContact(creator.id);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.appleBlue,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                ),
                                child: const Text(
                                  "Send Inquiry",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Natural blurred contact preview showing first initials + visible location
  Widget _buildBlurredContactPreview(Influencer creator) {
    final cleanPhone = creator.contactPrimary.trim();
    final phoneVisible = cleanPhone.length >= 4 ? cleanPhone.substring(0, 4) : "+91 ";
    final phoneRest = cleanPhone.length > 4 ? cleanPhone.substring(4) : "98231 44521";

    final cleanEmail = creator.emailWork.trim();
    final emailVisible = cleanEmail.isNotEmpty ? cleanEmail.substring(0, cleanEmail.length >= 2 ? 2 : 1) : "c";
    final emailRest = cleanEmail.length > 2 ? cleanEmail.substring(2) : "reator@work.in";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.contact_mail_outlined, size: 12, color: AppTheme.textTertiary),
                SizedBox(width: 5),
                Text(
                  "Creator Contact",
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppTheme.textTertiary),
                ),
              ],
            ),
            Text(
              creator.city,
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppTheme.appleBlue),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text("Phone: $phoneVisible", style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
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
            Text("Email: $emailVisible", style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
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

  // Unlocked contact details
  Widget _buildUnlockedContactDetails(Influencer creator) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.check_circle, size: 12, color: AppTheme.appleGreen),
            SizedBox(width: 5),
            Text(
              "Contact Unlocked",
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppTheme.appleGreen),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text("Phone: ${creator.contactPrimary}", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w500)),
        Text("Email: ${creator.emailWork}", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w500)),
        Text("IG: ${creator.socialLinks['ig'] ?? '@creator'}", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppTheme.appleBlue, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        children: [
          const Icon(Icons.search_off, size: 48, color: AppTheme.textTertiary),
          const SizedBox(height: 16),
          Text(
            "No regional creators found matching these filters.",
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            "Try expanding your price range slider or switching category.",
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              widget.appState.setCategory("All Categories");
              widget.appState.setCity("Pune");
              widget.appState.setPriceRange(const RangeValues(500, 20000));
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.surfaceElevated),
            child: const Text("Reset All Filters"),
          )
        ],
      ),
    );
  }
}
