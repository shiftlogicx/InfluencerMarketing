import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/influencer.dart';
import '../models/platform_media.dart';
import '../services/app_state.dart';
import '../services/mock_data.dart';
import '../services/web_auth_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/creator_media_header_carousel.dart';
import '../widgets/inquiry_composer_dialog.dart';
import '../widgets/spotlight_creator_page.dart';
import 'influencer_detail_modal.dart';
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
  final PageController _feedPageController = PageController();
  final Map<int, GlobalKey<SpotlightCreatorPageState>> _spotlightKeys = {};
  bool _isFeedMode = true; // Default to vertical swipe-up Spotlight Feed
  bool _showBudgetDrawer = false;
  int _currentFeedIndex = 0;
  DateTime _lastWheelScrollAt = DateTime.fromMillisecondsSinceEpoch(0);
  double _verticalDragAccum = 0.0;
  bool _verticalDragTriggered = false;
  bool _isAnimatingFeedPage = false;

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
    _feedPageController.dispose();
    super.dispose();
  }

  Future<void> _goToFeedPage(int index, int totalCount) async {
    if (totalCount == 0 || _isAnimatingFeedPage) return;
    final target = index.clamp(0, totalCount - 1);
    if (target == _currentFeedIndex) return;
    if (_feedPageController.hasClients) {
      _isAnimatingFeedPage = true;
      try {
        await _feedPageController.animateToPage(
          target,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      } finally {
        if (mounted) {
          _isAnimatingFeedPage = false;
        }
      }
    }
  }

  void _handleDesktopWheel(PointerSignalEvent event, int totalCount) {
    if (event is! PointerScrollEvent || totalCount <= 1) return;
    if (event.scrollDelta.dy.abs() < 16) return;

    final now = DateTime.now();
    if (now.difference(_lastWheelScrollAt).inMilliseconds < 480) return;
    _lastWheelScrollAt = now;

    if (event.scrollDelta.dy > 0 && _currentFeedIndex < totalCount - 1) {
      _goToFeedPage(_currentFeedIndex + 1, totalCount);
    } else if (event.scrollDelta.dy < 0 && _currentFeedIndex > 0) {
      _goToFeedPage(_currentFeedIndex - 1, totalCount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final filtered = state.filteredInfluencers;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 900;

    if (_currentFeedIndex >= filtered.length && filtered.isNotEmpty) {
      _currentFeedIndex = filtered.length - 1;
    } else if (filtered.isEmpty) {
      _currentFeedIndex = 0;
    }

    if (_isFeedMode) {
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowDown): () {
            if (FocusManager.instance.primaryFocus?.context?.widget is EditableText) return;
            _goToFeedPage(_currentFeedIndex + 1, filtered.length);
          },
          const SingleActivator(LogicalKeyboardKey.arrowUp): () {
            if (FocusManager.instance.primaryFocus?.context?.widget is EditableText) return;
            _goToFeedPage(_currentFeedIndex - 1, filtered.length);
          },
          const SingleActivator(LogicalKeyboardKey.arrowRight): () {
            if (FocusManager.instance.primaryFocus?.context?.widget is EditableText) return;
            _spotlightKeys[_currentFeedIndex]?.currentState?.stepMedia(1);
          },
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
            if (FocusManager.instance.primaryFocus?.context?.widget is EditableText) return;
            _spotlightKeys[_currentFeedIndex]?.currentState?.stepMedia(-1);
          },
        },
        child: Focus(
          autofocus: true,
          child: Column(
            children: [
              _buildCompactStickyBar(state, filtered.length, isWide),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child: _buildEmptyState())
                    : Listener(
                        onPointerSignal: (ev) => _handleDesktopWheel(ev, filtered.length),
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onVerticalDragStart: (_) {
                            _verticalDragAccum = 0.0;
                            _verticalDragTriggered = false;
                          },
                          onVerticalDragUpdate: (details) {
                            if (_verticalDragTriggered || _isAnimatingFeedPage) return;
                            _verticalDragAccum += details.delta.dy;
                            if (_verticalDragAccum <= -48 && _currentFeedIndex < filtered.length - 1) {
                              _verticalDragTriggered = true;
                              _goToFeedPage(_currentFeedIndex + 1, filtered.length);
                            } else if (_verticalDragAccum >= 48 && _currentFeedIndex > 0) {
                              _verticalDragTriggered = true;
                              _goToFeedPage(_currentFeedIndex - 1, filtered.length);
                            }
                          },
                          onVerticalDragEnd: (details) {
                            if (_verticalDragTriggered || _isAnimatingFeedPage) return;
                            final vy = details.primaryVelocity ?? 0;
                            if (vy < -220 && _currentFeedIndex < filtered.length - 1) {
                              _verticalDragTriggered = true;
                              _goToFeedPage(_currentFeedIndex + 1, filtered.length);
                            } else if (vy > 220 && _currentFeedIndex > 0) {
                              _verticalDragTriggered = true;
                              _goToFeedPage(_currentFeedIndex - 1, filtered.length);
                            }
                          },
                          child: Stack(
                            children: [
                              PageView.builder(
                                controller: _feedPageController,
                                scrollDirection: Axis.vertical,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: filtered.length,
                              onPageChanged: (idx) {
                                setState(() => _currentFeedIndex = idx);
                                if (idx >= filtered.length - 3 &&
                                    state.hasMoreCreators &&
                                    !state.isLoadingMoreCreators) {
                                  state.loadMoreCreators();
                                }
                              },
                              itemBuilder: (ctx, idx) {
                                final creator = filtered[idx];
                                final pageKey = _spotlightKeys.putIfAbsent(
                                  idx,
                                  () => GlobalKey<SpotlightCreatorPageState>(),
                                );
                                return SpotlightCreatorPage(
                                  key: pageKey,
                                  creator: creator,
                                  appState: state,
                                  isActivePage: idx == _currentFeedIndex,
                                  pageIndex: idx,
                                  totalCount: filtered.length,
                                  onOpenFullProfile: () {
                                    state.recordProfileClick(creator, filtered);
                                    InfluencerDetailModal.show(context, creator, state);
                                  },
                                  onPrevCreator: idx > 0
                                      ? () => _goToFeedPage(idx - 1, filtered.length)
                                      : null,
                                  onNextCreator: idx < filtered.length - 1
                                      ? () => _goToFeedPage(idx + 1, filtered.length)
                                      : null,
                                );
                              },
                            ),
                            if (isWide && filtered.length > 1)
                              Positioned(
                                right: 8,
                                top: 0,
                                bottom: 0,
                                child: Center(
                                  child: _buildVerticalRail(filtered.length),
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
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 32 : 16,
        vertical: 20,
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Compact Header Row + Grid/Feed Toggle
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
                  _buildViewModeToggle(),
                ],
              ),

              const SizedBox(height: 16),

              // Filter Controls Bar
              _buildFilterControls(),

              const SizedBox(height: 18),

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

  Widget _buildViewModeToggle() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildModeChip(
            icon: Icons.view_carousel_outlined,
            label: 'Feed',
            selected: _isFeedMode,
            onTap: () => setState(() => _isFeedMode = true),
          ),
          _buildModeChip(
            icon: Icons.grid_view_rounded,
            label: 'Grid',
            selected: !_isFeedMode,
            onTap: () => setState(() => _isFeedMode = false),
          ),
        ],
      ),
    );
  }

  Widget _buildModeChip({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppTheme.appleBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: selected ? Colors.white : AppTheme.textSecondary),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerticalRail(int totalCount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 16, spreadRadius: 1),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: 'Previous Creator (↑)',
            child: InkWell(
              onTap: _currentFeedIndex > 0
                  ? () => _goToFeedPage(_currentFeedIndex - 1, totalCount)
                  : null,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _currentFeedIndex > 0 ? AppTheme.surfaceElevated : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _currentFeedIndex > 0 ? AppTheme.borderSubtle : Colors.white10,
                  ),
                ),
                child: Icon(
                  Icons.arrow_upward_rounded,
                  size: 18,
                  color: _currentFeedIndex > 0 ? Colors.white : Colors.white24,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${_currentFeedIndex + 1}/$totalCount',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.appleBlue),
            ),
          ),
          const SizedBox(height: 6),
          ...List.generate(totalCount.clamp(0, 8), (i) {
            final isDotActive = i == _currentFeedIndex;
            return GestureDetector(
              onTap: () => _goToFeedPage(i, totalCount),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(vertical: 2.5),
                width: 6,
                height: isDotActive ? 16 : 6,
                decoration: BoxDecoration(
                  color: isDotActive ? AppTheme.appleBlue : Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          Tooltip(
            message: 'Next Creator (↓)',
            child: InkWell(
              onTap: _currentFeedIndex < totalCount - 1
                  ? () => _goToFeedPage(_currentFeedIndex + 1, totalCount)
                  : null,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _currentFeedIndex < totalCount - 1 ? AppTheme.appleBlue : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _currentFeedIndex < totalCount - 1 ? AppTheme.appleBlue : Colors.white10,
                  ),
                ),
                child: Icon(
                  Icons.arrow_downward_rounded,
                  size: 18,
                  color: _currentFeedIndex < totalCount - 1 ? Colors.white : Colors.white24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactStickyBar(AppState state, int resultCount, bool isWide) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 24 : 10,
        vertical: isWide ? 10 : 8,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 36,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) => state.setSearchQuery(val),
                        style: const TextStyle(fontSize: 12.5, color: Colors.white),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                          hintText: isWide
                              ? "Search creators, niches, collabs..."
                              : "Search creators, niches...",
                          hintStyle: const TextStyle(fontSize: 12, color: AppTheme.textTertiary),
                          prefixIcon: const Icon(Icons.search, size: 16),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 15),
                                  onPressed: () {
                                    _searchController.clear();
                                    state.setSearchQuery("");
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                  if (isWide) ...[
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 150,
                      height: 36,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('sticky_city_wide_${state.selectedCity}'),
                        value: MockData.cities.contains(state.selectedCity) ? state.selectedCity : MockData.cities.first,
                        isExpanded: true,
                        dropdownColor: AppTheme.surfaceElevated,
                        style: const TextStyle(fontSize: 12, color: Colors.white),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        items: MockData.cities.map((city) {
                          return DropdownMenuItem(value: city, child: Text(city, overflow: TextOverflow.ellipsis));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) state.setCity(val);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 170,
                      height: 36,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('sticky_cat_${state.selectedCategory}'),
                        value: state.selectedCategory,
                        isExpanded: true,
                        dropdownColor: AppTheme.surfaceElevated,
                        style: const TextStyle(fontSize: 12, color: Colors.white),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        items: MockData.categories.map((cat) {
                          return DropdownMenuItem(value: cat, child: Text(cat, overflow: TextOverflow.ellipsis));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) state.setCategory(val);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildBudgetButton(state, isWide: true),
                  ],
                  const SizedBox(width: 8),
                  _buildViewModeToggle(),
                ],
              ),
              if (!isWide) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    SizedBox(
                      width: 104,
                      height: 32,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('sticky_city_mobile_${state.selectedCity}'),
                        value: MockData.cities.contains(state.selectedCity) ? state.selectedCity : MockData.cities.first,
                        isExpanded: true,
                        dropdownColor: AppTheme.surfaceElevated,
                        style: const TextStyle(fontSize: 11.5, color: Colors.white),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        ),
                        items: MockData.cities.map((city) {
                          return DropdownMenuItem(value: city, child: Text(city, overflow: TextOverflow.ellipsis));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) state.setCity(val);
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SizedBox(
                        height: 32,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: MockData.categories.map((cat) {
                            final isSelected = state.selectedCategory == cat;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(
                                  cat,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isSelected ? Colors.white : AppTheme.textSecondary,
                                  ),
                                ),
                                selected: isSelected,
                                onSelected: (_) => state.setCategory(cat),
                                selectedColor: AppTheme.appleBlue,
                                backgroundColor: AppTheme.surfaceElevated,
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildBudgetButton(state, isWide: false),
                  ],
                ),
              ],
              if (_showBudgetDrawer) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '$resultCount Creators',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(width: 10),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBudgetButton(AppState state, {required bool isWide}) {
    return InkWell(
      onTap: () => setState(() => _showBudgetDrawer = !_showBudgetDrawer),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: isWide ? 36 : 32,
        padding: EdgeInsets.symmetric(horizontal: isWide ? 10 : 8),
        decoration: BoxDecoration(
          color: _showBudgetDrawer ? AppTheme.appleBlue.withValues(alpha: 0.16) : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _showBudgetDrawer ? AppTheme.appleBlue : AppTheme.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isWide
                  ? '₹${state.priceRange.start.toInt()}–₹${state.priceRange.end.toInt()}'
                  : 'Budget',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.appleGold),
            ),
            const SizedBox(width: 2),
            Icon(
              _showBudgetDrawer ? Icons.expand_less : Icons.expand_more,
              size: 14,
              color: Colors.white70,
            ),
          ],
        ),
      ),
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
      children: [
        ...rows,
        if (state.hasMoreCreators || state.isLoadingMoreCreators) ...[
          const SizedBox(height: 24),
          Center(
            child: OutlinedButton.icon(
              onPressed: state.isLoadingMoreCreators ? null : () => state.loadMoreCreators(),
              icon: state.isLoadingMoreCreators
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.appleBlue),
                    )
                  : const Icon(Icons.expand_more_rounded, size: 18),
              label: Text(
                state.isLoadingMoreCreators
                    ? "Loading next page..."
                    : "Load More Creators (${state.selectedCity})",
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.appleBlue,
                side: BorderSide(color: AppTheme.appleBlue.withValues(alpha: 0.45)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ] else if (influencers.isNotEmpty) ...[
          const SizedBox(height: 20),
          Center(
            child: Text(
              "Showing all ${influencers.length} matching creators in ${state.selectedCity}",
              style: const TextStyle(fontSize: 11.5, color: AppTheme.textTertiary),
            ),
          ),
        ],
      ],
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
                          : _buildPrivateContactPreview(creator),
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
                                  InquiryComposerDialog.show(
                                    context,
                                    appState: widget.appState,
                                    creator: creator,
                                    reelTitle: creator.topInstagramReel?.title,
                                  );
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
                        ] else ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: SizedBox(
                              height: 38,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  InquiryComposerDialog.show(
                                    context,
                                    appState: widget.appState,
                                    creator: creator,
                                    reelTitle: creator.topInstagramReel?.title,
                                    onCompleted: () {
                                      if (mounted) setState(() {});
                                    },
                                  );
                                },
                                icon: const Icon(Icons.send_rounded, size: 13),
                                label: const Text(
                                  "Send Inquiry",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.appleGreen,
                                  foregroundColor: Colors.black,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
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

  // Privacy-safe contact preview (never leaks real contact values under CSS/image blur)
  Widget _buildPrivateContactPreview(Influencer creator) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.lock_outline, size: 12, color: AppTheme.textTertiary),
                SizedBox(width: 5),
                Text(
                  "Direct Contact",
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
        const Text(
          "Send a quick inquiry to view WhatsApp, phone, and email.",
          style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary, height: 1.3),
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
        Text(
          creator.canShareDirectPhone
              ? "Phone: ${creator.contactPrimary}"
              : "Phone: Private (Automated Alert Sent)",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w500),
        ),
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
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton(
                onPressed: () {
                  _searchController.clear();
                  widget.appState.resetDiscoveryFilters(city: "All Locations");
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.appleBlue),
                child: const Text("Show All Locations & Categories", style: TextStyle(color: Colors.white)),
              ),
              OutlinedButton(
                onPressed: () {
                  _searchController.clear();
                  widget.appState.resetDiscoveryFilters(city: "Pune");
                },
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.borderSubtle)),
                child: const Text("Reset to Pune", style: TextStyle(color: Colors.white70)),
              ),
            ],
          )
        ],
      ),
    );
  }
}
