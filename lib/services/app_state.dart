import 'dart:math';
import 'package:flutter/material.dart';
import '../models/influencer.dart';
import '../models/brand_user.dart';
import '../models/campaign.dart';
import '../models/profile_view.dart';
import '../models/platform_media.dart';
import 'mock_data.dart';
import 'inquiry_bridge_service.dart';
import 'social_sync_service.dart';
import 'supabase_service.dart';
import 'web_auth_bridge.dart';

class AppState extends ChangeNotifier {
  // Navigation State: whether user is on the Public Homepage or inside the Platform Dashboard
  bool _isInApp = true;
  bool get isInApp => _isInApp;

  // Omni-Channel Inspector & Active Media State
  Influencer? _selectedInspectorInfluencer;
  Influencer? get selectedInspectorInfluencer => _selectedInspectorInfluencer;

  PlatformMedia? _activePlayingMedia;
  PlatformMedia? get activePlayingMedia => _activePlayingMedia;

  bool _isSyncingFeeds = false;
  bool get isSyncingFeeds => _isSyncingFeeds;

  // Authentication State
  bool _isAuthenticated = false;
  bool get isAuthenticated => _isAuthenticated;

  String _userEmail = "";
  String get userEmail => _userEmail;

  String _userName = "";
  String get userName => _userName;

  String _userPhone = "";
  String get userPhone => _userPhone;

  String _brandArea = "Koregaon Park";
  String get brandArea => _brandArea;

  String _userPhotoUrl = "";
  String get userPhotoUrl => _userPhotoUrl;

  // Onboarding state: tracked independently per persona
  bool _isBrandOnboarded = true;
  bool _isCreatorOnboarded = true;
  bool get isOnboarded => isBrand ? _isBrandOnboarded : _isCreatorOnboarded;

  // Real Geolocation coordinates
  double _latitude = 18.5204;
  double _longitude = 73.8567;
  double get latitude => _latitude;
  double get longitude => _longitude;
  String get coordinatesText => "${_latitude.toStringAsFixed(4)}° N, ${_longitude.toStringAsFixed(4)}° E";

  // Theme preference
  String _selectedTheme = "Space Black";
  String get selectedTheme => _selectedTheme;

  // Role: 'brand' (Business / Customer) or 'influencer' (Creator)
  String _currentRole = 'brand';
  String get currentRole => _currentRole;
  bool get isBrand => _currentRole == 'brand';
  bool get isCreator => _currentRole == 'influencer';

  // Active Brand User
  BrandUser _brandUser = const BrandUser(
    id: "",
    email: "",
    name: "Brand Partner",
    companyName: "",
    address: "",
    city: "Pune",
    phone: "",
    subscriptionStatus: false,
    subscriptionExpiry: null,
  );
  BrandUser get brandUser => _brandUser;

  // Active Influencer Profile (for creator portal view)
  bool _hasCustomCreatorProfile = false;
  bool get isCreatorOnboarded => _isCreatorOnboarded;
  late Influencer _activeInfluencer;
  Influencer get activeInfluencer => _activeInfluencer;

  // Master Influencers List
  List<Influencer> _influencers = List.from(MockData.initialInfluencers);
  List<Influencer> get influencers => _influencers;

  // Set of unlocked creator IDs for the brand
  final Set<String> _unlockedCreatorIds = {};
  Set<String> get unlockedCreatorIds => _unlockedCreatorIds;

  // Per-creator traceable deal reference IDs (#PULSE-XXX) for attribution
  final Map<String, String> _inquiryDealRefs = {};
  String getDealRefFor(String influencerId) {
    return _inquiryDealRefs.putIfAbsent(
      influencerId,
      () => InquiryBridgeService.generateDealRef(influencerId),
    );
  }

  // Set of shortlisted/saved creator IDs during Feed swiping
  final Set<String> _shortlistedCreatorIds = {};
  Set<String> get shortlistedCreatorIds => _shortlistedCreatorIds;

  bool isCreatorShortlisted(String influencerId) =>
      _shortlistedCreatorIds.contains(influencerId);

  void toggleCreatorShortlist(String influencerId) {
    if (_shortlistedCreatorIds.contains(influencerId)) {
      _shortlistedCreatorIds.remove(influencerId);
    } else {
      _shortlistedCreatorIds.add(influencerId);
    }
    notifyListeners();
  }

  bool isCreatorUnlocked(String influencerId) {
    return _brandUser.isSubscribed || _unlockedCreatorIds.contains(influencerId);
  }

  // Search & Filter State
  String _selectedCategory = "All Categories";
  String get selectedCategory => _selectedCategory;

  String _selectedCity = "Pune";
  String get selectedCity => _selectedCity;

  RangeValues _priceRange = const RangeValues(500, 10000);
  RangeValues get priceRange => _priceRange;

  String _searchQuery = "";
  String get searchQuery => _searchQuery;

  bool _isGeoLocationEnabled = true;
  bool get isGeoLocationEnabled => _isGeoLocationEnabled;

  String _detectedCity = "Pune";
  String get detectedCity => _detectedCity;

  // Profile Views History
  List<ProfileView> _profileViews = [];
  List<ProfileView> get profileViews => _profileViews;

  // Brand Campaigns & Guest QR Check-Ins (Brands only)
  final List<BrandCampaign> _campaigns = [];
  final Map<String, List<CampaignCheckIn>> _campaignCheckIns = {};

  List<BrandCampaign> get campaigns {
    final cleanEmail = _userEmail.trim().toLowerCase();
    if (cleanEmail.isEmpty || cleanEmail == 'guest@gmail.com') {
      return List.unmodifiable(_campaigns);
    }
    return List.unmodifiable(
      _campaigns.where(
        (c) =>
            c.brandEmail.trim().isEmpty ||
            c.brandEmail.trim().toLowerCase() == cleanEmail,
      ),
    );
  }

  List<CampaignCheckIn> checkInsForCampaign(String campaignId) =>
      List.unmodifiable(_campaignCheckIns[campaignId] ?? const []);

  int get campaignsHostedCount => campaigns.length;
  int get successfulCampaignsCount =>
      campaigns.where((c) => c.actualCheckIns > 0).length;
  int get totalCampaignCheckIns =>
      campaigns.fold(0, (sum, c) => sum + c.actualCheckIns);

  double get averageTurnaroundRatioPercent {
    final list = campaigns;
    if (list.isEmpty) return 0.0;
    final total = list.fold<double>(
      0.0,
      (sum, c) => sum + c.turnaroundRatioPercent,
    );
    return total / list.length;
  }

  // Toast / Status Message
  String? _statusBanner;
  String? get statusBanner => _statusBanner;

  bool _isSyncingWithDb = false;
  bool get isSyncingWithDb => _isSyncingWithDb;

  bool _hasMoreCreators = true;
  bool get hasMoreCreators => _hasMoreCreators;

  bool _isLoadingMoreCreators = false;
  bool get isLoadingMoreCreators => _isLoadingMoreCreators;

  int _feedPageOffset = 0;
  int _feedRequestGeneration = 0;

  String _generateUuidV4() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  void _checkPendingRedirectSignIn() {
    final pending = WebAuthBridge.consumePendingGoogleAuthResult();
    if (pending == null) return;
    if (!pending.isSuccess || pending.email.isEmpty) {
      if (pending.errorMessage != null && pending.errorMessage!.isNotEmpty) {
        _statusBanner = pending.errorMessage;
        notifyListeners();
      }
      return;
    }
    final role = pending.role ?? _currentRole;
    _restoreUserAfterRedirect(pending, role);
  }

  Future<void> _restoreUserAfterRedirect(GoogleAuthResult res, String role) async {
    try {
      await SupabaseService.syncGoogleUser(
        email: res.email,
        name: res.displayName,
        role: role,
        photoUrl: res.photoUrl,
      );
      if (role == 'brand') {
        final existingBrand = await SupabaseService.fetchBrandByEmail(res.email);
        final dbCompany = (existingBrand?['company_name'] ?? '').toString().trim();
        final dbContact = (existingBrand?['contact_person'] ?? '').toString().trim();
        final dbPhone = (existingBrand?['phone'] ?? '').toString().trim();
        final dbCityRaw = (existingBrand?['city'] ?? '').toString().trim();
        final dbIndustry = (existingBrand?['industry'] ?? '').toString().trim();
        String parsedAddress = "";
        String parsedCity = "Pune";
        if (dbCityRaw.contains(' • ')) {
          final parts = dbCityRaw.split(' • ');
          parsedAddress = parts.first.trim();
          parsedCity = parts.last.trim();
        } else if (dbCityRaw.isNotEmpty) {
          parsedAddress = dbCityRaw;
          if (["Pune", "Mumbai", "Bengaluru", "Delhi NCR"].contains(dbCityRaw)) {
            parsedCity = dbCityRaw;
          }
        }
        final hasAll = dbCompany.isNotEmpty &&
            dbCompany != 'Brand Enterprise' &&
            dbContact.isNotEmpty &&
            dbPhone.isNotEmpty &&
            parsedAddress.isNotEmpty;
        signInWithGoogle(
          email: res.email,
          name: res.displayName,
          role: 'brand',
          photoUrl: res.photoUrl,
          isOnboarded: existingBrand != null && existingBrand['is_onboarded'] == true && hasAll,
          brandId: existingBrand?['id']?.toString(),
          companyName: dbCompany,
          contactPerson: dbContact,
          phone: dbPhone,
          address: parsedAddress,
          city: parsedCity,
          industry: dbIndustry.isNotEmpty ? dbIndustry : null,
        );
      } else {
        final existingCreator = await SupabaseService.fetchInfluencerByEmail(res.email);
        signInWithGoogle(
          email: res.email,
          name: res.displayName,
          role: 'influencer',
          photoUrl: res.photoUrl,
          isOnboarded: existingCreator != null,
          existingInfluencer: existingCreator,
        );
      }
    } catch (_) {
      signInWithGoogle(
        email: res.email,
        name: res.displayName,
        role: role,
        photoUrl: res.photoUrl,
        isOnboarded: false,
      );
    }
  }

  AppState() {
    _activeInfluencer = _influencers[0];
    if (_influencers.isNotEmpty) {
      _selectedInspectorInfluencer = _influencers[0];
      _activePlayingMedia = _influencers[0].topInstagramReel ??
          (_influencers[0].mediaFeed.isNotEmpty ? _influencers[0].mediaFeed[0] : null);
    }
    _seedInitialViews();
    loadFromSupabase();
    _checkPendingRedirectSignIn();
  }

  void _seedInitialViews() {
    _profileViews = [
      ProfileView(
        id: "view_seed_01",
        influencerId: _activeInfluencer.id,
        brandId: "brand_swiggy_01",
        brandName: "Swiggy Gourmet",
        brandEmail: "marketing@swiggy.in",
        brandCategory: "Food & Beverage",
        brandLocation: "Koregaon Park, Pune",
        brandArea: "Koregaon Park",
        brandPhone: "+91 98220 11440",
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        notifiedViaEmail: true,
        isDirectConnect: false,
        isUnlockedByCreator: false,
      ),
      ProfileView(
        id: "view_seed_02",
        influencerId: _activeInfluencer.id,
        brandId: "brand_zomato_01",
        brandName: "Zomato Gold Events",
        brandEmail: "partnerships@zomato.com",
        brandCategory: "Direct Connection Request",
        brandLocation: "FC Road, Pune",
        brandArea: "FC Road",
        brandPhone: "+91 91580 99882",
        createdAt: DateTime.now().subtract(const Duration(hours: 8)),
        notifiedViaEmail: true,
        isDirectConnect: true,
        isUnlockedByCreator: true,
      ),
    ];
  }

  // Asynchronously load real remote data from Supabase (server-filtered + paged)
  Future<void> loadFromSupabase() async {
    _isSyncingWithDb = true;
    try {
      await refreshCreatorFeed(fallbackToMockOnEmpty: true, notifyOnStart: false);

      final dbViews = await SupabaseService.fetchProfileViews();
      if (dbViews.isNotEmpty) {
        _profileViews = dbViews;
      }

      final dbCampaigns = await SupabaseService.fetchCampaigns();
      if (dbCampaigns.isNotEmpty) {
        for (final c in dbCampaigns) {
          if (!_campaigns.any((existing) => existing.id == c.id)) {
            _campaigns.add(c);
          }
        }
      }
    } catch (_) {
      // Keep fallbacks
    } finally {
      _isSyncingWithDb = false;
      notifyListeners();
    }
  }

  /// Fetches page 0 for the active city & category default filters (limits egress per session).
  Future<void> refreshCreatorFeed({
    bool fallbackToMockOnEmpty = false,
    bool notifyOnStart = true,
  }) async {
    final generation = ++_feedRequestGeneration;
    _isSyncingWithDb = true;
    _isLoadingMoreCreators = false;
    if (notifyOnStart) notifyListeners();

    try {
      final page = await SupabaseService.fetchInfluencersPage(
        city: _selectedCity,
        category: _selectedCategory,
        limit: SupabaseService.defaultPageSize,
        offset: 0,
      );
      if (generation != _feedRequestGeneration) return;

      if (page.fromNetwork) {
        if (page.items.isNotEmpty || !fallbackToMockOnEmpty) {
          _influencers = List<Influencer>.from(page.items);
          if (_hasCustomCreatorProfile && !_influencers.any((e) => e.id == _activeInfluencer.id)) {
            _influencers.insert(0, _activeInfluencer);
          }
          _feedPageOffset = page.items.length;
          _hasMoreCreators = page.hasMore;
        }
      } else if (fallbackToMockOnEmpty && _influencers.isEmpty) {
        _influencers = List<Influencer>.from(MockData.initialInfluencers);
        _feedPageOffset = _influencers.length;
        _hasMoreCreators = false;
      }

      if (_influencers.isNotEmpty) {
        if (!_hasCustomCreatorProfile && !_isAuthenticated) {
          _activeInfluencer = _influencers.firstWhere(
            (inf) => inf.membershipTier == 'gold',
            orElse: () => _influencers[0],
          );
        }
        if (_selectedInspectorInfluencer == null) {
          _selectedInspectorInfluencer = _influencers[0];
          _activePlayingMedia = _influencers[0].topInstagramReel ??
              (_influencers[0].mediaFeed.isNotEmpty ? _influencers[0].mediaFeed[0] : null);
        } else {
          final updatedSelected = _influencers.where((i) => i.id == _selectedInspectorInfluencer!.id);
          if (updatedSelected.isNotEmpty) {
            _selectedInspectorInfluencer = updatedSelected.first;
          }
        }
      } else {
        _selectedInspectorInfluencer = null;
        _activePlayingMedia = null;
      }
    } catch (_) {
      // Preserve existing list on transient error
    } finally {
      if (generation == _feedRequestGeneration) {
        _isSyncingWithDb = false;
        notifyListeners();
      }
    }
  }

  /// Appends the next server page (`defaultPageSize`) for Spotlight auto-paging & Grid Load More.
  Future<void> loadMoreCreators() async {
    if (_isLoadingMoreCreators || _isSyncingWithDb || !_hasMoreCreators) return;
    final generation = _feedRequestGeneration;
    _isLoadingMoreCreators = true;
    notifyListeners();

    try {
      final page = await SupabaseService.fetchInfluencersPage(
        city: _selectedCity,
        category: _selectedCategory,
        limit: SupabaseService.defaultPageSize,
        offset: _feedPageOffset,
      );
      if (generation != _feedRequestGeneration) return;

      if (page.fromNetwork) {
        final existingIds = _influencers.map((e) => e.id).toSet();
        for (final item in page.items) {
          if (!existingIds.contains(item.id)) {
            _influencers.add(item);
          }
        }
        _feedPageOffset += page.items.length;
        _hasMoreCreators = page.hasMore;
      } else {
        _hasMoreCreators = false;
      }
    } catch (_) {
      // Ignore transient error
    } finally {
      if (generation == _feedRequestGeneration) {
        _isLoadingMoreCreators = false;
        notifyListeners();
      }
    }
  }

  // Filtered and Sorted Creators
  List<Influencer> get filteredInfluencers {
    return _influencers.where((inf) {
      final matchesCategory = _selectedCategory == "All Categories" || inf.category == _selectedCategory;
      final matchesCity = _selectedCity == "All Locations" || inf.city.toLowerCase() == _selectedCity.toLowerCase();
      final matchesPrice = inf.pricePerReel >= _priceRange.start && inf.pricePerReel <= _priceRange.end;
      final matchesSearch = _searchQuery.isEmpty ||
          inf.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          inf.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          inf.city.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          inf.collabs.any((c) => c.toLowerCase().contains(_searchQuery.toLowerCase()));

      return matchesCategory && matchesCity && matchesPrice && matchesSearch;
    }).toList()
      ..sort((a, b) {
        // Gate top Paid/Gold/Burgundy showcase on verified channel ownership
        final aVerifiedTier = a.isChannelVerified ? (a.isBurgundy ? 3 : (a.isGold ? 2 : 1)) : 0;
        final bVerifiedTier = b.isChannelVerified ? (b.isBurgundy ? 3 : (b.isGold ? 2 : 1)) : 0;
        if (aVerifiedTier != bVerifiedTier) {
          return bVerifiedTier.compareTo(aVerifiedTier);
        }
        if (a.isBurgundy && !b.isBurgundy) return -1;
        if (!a.isBurgundy && b.isBurgundy) return 1;
        if (a.isGold && !b.isGold) return -1;
        if (!a.isGold && b.isGold) return 1;
        return b.rating.compareTo(a.rating);
      });
  }

  // Brand's saved/unlocked creators
  List<Influencer> get unlockedInfluencers {
    return _influencers.where((inf) => _unlockedCreatorIds.contains(inf.id)).toList();
  }

  // Real Geolocation update
  void setCoordinates(double lat, double lng, {String? city}) {
    final previousCity = _selectedCity;
    _latitude = lat;
    _longitude = lng;
    if (city != null && city.isNotEmpty) {
      _detectedCity = city;
      _selectedCity = city;
    } else {
      // Estimate region from coordinates
      if ((lat - 18.52).abs() < 1.0 && (lng - 73.85).abs() < 1.0) {
        _detectedCity = "Pune";
        _selectedCity = "Pune";
      } else if ((lat - 19.07).abs() < 1.0 && (lng - 72.87).abs() < 1.0) {
        _detectedCity = "Mumbai";
        _selectedCity = "Mumbai";
      } else if ((lat - 12.97).abs() < 1.5 && (lng - 77.59).abs() < 1.5) {
        _detectedCity = "Bengaluru";
        _selectedCity = "Bengaluru";
      } else if ((lat - 28.61).abs() < 1.5 && (lng - 77.20).abs() < 1.5) {
        _detectedCity = "Delhi NCR";
        _selectedCity = "Delhi NCR";
      }
    }

    if (_isAuthenticated && _userEmail.isNotEmpty && _userEmail != 'guest@gmail.com') {
      if (isBrand) {
        SupabaseService.upsertBrand(_brandUser, authEmail: _userEmail, lat: lat, lng: lng);
      } else {
        SupabaseService.saveInfluencer(_activeInfluencer, lat: lat, lng: lng);
      }
    }

    if (_selectedCity != previousCity) {
      refreshCreatorFeed();
    } else {
      notifyListeners();
    }
  }

  // Sign In / Authentication via Google SSO
  void signInWithGoogle({
    required String email,
    required String name,
    required String role,
    String photoUrl = "",
    bool isOnboarded = false,
    String? brandId,
    String? companyName,
    String? contactPerson,
    String? phone,
    String? address,
    String? city,
    String? industry,
    Influencer? existingInfluencer,
  }) {
    _isAuthenticated = true;
    _isInApp = true;
    _userEmail = email.isNotEmpty ? email : "user@gmail.com";
    _userName = name.isNotEmpty ? name : _userEmail.split('@')[0];
    _userPhotoUrl = photoUrl;
    _currentRole = role;

    if (city != null && city.isNotEmpty) {
      _selectedCity = city;
    }
    if (address != null && address.isNotEmpty) {
      _brandArea = address;
    }
    if (phone != null && phone.isNotEmpty) {
      _userPhone = phone;
    }

    if (role == 'brand') {
      _isBrandOnboarded = isOnboarded;
      _brandUser = _brandUser.copyWith(
        id: brandId ?? "",
        email: _userEmail,
        contactEmail: _userEmail,
        name: (contactPerson != null && contactPerson.isNotEmpty) ? contactPerson : _userName,
        companyName: companyName ?? "",
        address: address ?? "",
        area: address ?? "",
        city: city ?? _selectedCity,
        phone: phone ?? "",
        industry: industry ?? "Food & Beverage / Hospitality",
      );
      if (isOnboarded) {
        SupabaseService.upsertBrand(
          _brandUser,
          authEmail: _userEmail,
          isOnboarded: true,
        );
      }
    } else {
      _isCreatorOnboarded = isOnboarded;
      if (existingInfluencer != null) {
        _hasCustomCreatorProfile = true;
        _activeInfluencer = existingInfluencer;
      } else {
        // Create a fresh profile draft so we never overwrite an existing creator in the database
        _hasCustomCreatorProfile = true;
        _activeInfluencer = Influencer(
          id: _generateUuidV4(),
          name: _userName,
          age: 24,
          address: "",
          city: _selectedCity,
          state: "Maharashtra",
          contactPrimary: _userPhone,
          contactSecondary: "",
          emailPersonal: _userEmail,
          emailWork: _userEmail,
          socialLinks: const {},
          collabs: const [],
          category: "Food Blogger",
          pricePerReel: 2000,
          portfolioImages: const [
            "https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=800&q=80",
          ],
          membershipTier: "gold",
        );
      }
    }

    _statusBanner = "Signed in as $_userName ($_userEmail)";
    notifyListeners();
  }

  void completeBrandOnboarding({
    required String companyName,
    required String address,
    required String contactPerson,
    required String phone,
    String contactEmail = "",
    required String industry,
    required String city,
  }) {
    _isBrandOnboarded = true;
    _selectedCity = city;
    _brandArea = address.trim();
    _userPhone = phone.trim();
    _userName = contactPerson.trim();

    final effectiveContactEmail = contactEmail.trim();

    _brandUser = _brandUser.copyWith(
      companyName: companyName.trim(),
      address: address.trim(),
      area: address.trim(),
      name: contactPerson.trim(),
      phone: phone.trim(),
      contactEmail: effectiveContactEmail,
      email: effectiveContactEmail.isNotEmpty ? effectiveContactEmail : _userEmail,
      city: city,
      industry: industry,
    );

    SupabaseService.upsertBrand(
      _brandUser,
      authEmail: _userEmail,
      contactPerson: contactPerson.trim(),
      phone: phone.trim(),
      address: address.trim(),
      industry: industry,
      isOnboarded: true,
      lat: _latitude,
      lng: _longitude,
    );
    SupabaseService.markUserOnboarded(_userEmail);

    _statusBanner = "Brand onboarding completed! Welcome to influencer.io.";
    notifyListeners();

    // Dispatch real WhatsApp welcome message via Supabase Edge Function
    SupabaseService.sendWhatsAppWelcome(
      recipientPhone: phone.trim(),
      recipientName: contactPerson.trim(),
      role: 'brand',
      businessName: companyName.trim(),
    ).then((waRes) {
      if (waRes['ok'] == true) {
        _statusBanner = "Brand onboarding completed! Welcome WhatsApp sent to ${phone.trim()}.";
        notifyListeners();
      }
    });
  }

  void completeCreatorOnboarding(Influencer updated) {
    _isCreatorOnboarded = true;
    _hasCustomCreatorProfile = true;
    _activeInfluencer = updated;
    final idx = _influencers.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      _influencers[idx] = updated;
    } else {
      _influencers.insert(0, updated);
    }

    SupabaseService.saveInfluencer(updated, lat: _latitude, lng: _longitude, isOnboarded: true);
    SupabaseService.markUserOnboarded(_userEmail);

    _statusBanner = "Creator profile published on influencer.io!";
    notifyListeners();

    if (updated.contactPrimary.trim().isNotEmpty) {
      SupabaseService.sendWhatsAppWelcome(
        recipientPhone: updated.contactPrimary.trim(),
        recipientName: updated.name,
        role: 'influencer',
        influencerTier: updated.membershipTier,
      ).then((waRes) {
        if (waRes['ok'] == true) {
          _statusBanner = "Creator profile published! Welcome WhatsApp sent to ${updated.contactPrimary.trim()}.";
          notifyListeners();
        }
      });
    }
  }

  void enterAppWithRole(String role) {
    if (!_isAuthenticated) {
      _userEmail = "guest@gmail.com";
      _userName = "Guest User";
      _isAuthenticated = true;
      _isBrandOnboarded = true;
      _isCreatorOnboarded = true;
    }
    _currentRole = role;
    _isInApp = true;
    notifyListeners();
  }

  void goToHome() {
    _isInApp = false;
    notifyListeners();
  }

  void switchRole(String role) {
    _currentRole = role;
    _statusBanner = role == 'brand' ? "Switched to Brand / Business view" : "Switched to Creator / Influencer view";
    notifyListeners();
  }

  void signOut() {
    WebAuthBridge.signOutGoogle();
    _isAuthenticated = false;
    _isInApp = false;
    _userEmail = "";
    _userName = "";
    _userPhone = "";
    _userPhotoUrl = "";
    _brandArea = "Koregaon Park";
    _isBrandOnboarded = true;
    _isCreatorOnboarded = true;
    _hasCustomCreatorProfile = false;
    _unlockedCreatorIds.clear();
    _shortlistedCreatorIds.clear();
    _inquiryDealRefs.clear();
    _campaigns.clear();
    _campaignCheckIns.clear();
    if (_influencers.isNotEmpty) {
      _activeInfluencer = _influencers.first;
    }
    _brandUser = const BrandUser(
      id: "",
      email: "",
      name: "Brand Partner",
      companyName: "",
      address: "",
      city: "Pune",
      phone: "",
      subscriptionStatus: false,
      subscriptionExpiry: null,
    );
    _statusBanner = "Signed out successfully.";
    notifyListeners();
  }

  void setTheme(String theme) {
    _selectedTheme = theme;
    notifyListeners();
  }

  void updateUserProfile({
    String? name,
    String? email,
    String? photoUrl,
    String? companyName,
  }) {
    if (name != null && name.isNotEmpty) _userName = name;
    if (email != null && email.isNotEmpty) _userEmail = email;
    if (photoUrl != null) _userPhotoUrl = photoUrl;

    if (isBrand) {
      _brandUser = _brandUser.copyWith(
        name: _userName,
        email: _userEmail,
        companyName: companyName ?? _brandUser.companyName,
      );
      if (_isAuthenticated && _userEmail.isNotEmpty && _userEmail != 'guest@gmail.com') {
        SupabaseService.upsertBrand(_brandUser, authEmail: _userEmail);
      }
    } else {
      _activeInfluencer = _activeInfluencer.copyWith(
        name: _userName,
        emailWork: _userEmail,
      );
      if (_isAuthenticated && _userEmail.isNotEmpty && _userEmail != 'guest@gmail.com') {
        SupabaseService.saveInfluencer(_activeInfluencer);
      }
    }

    _statusBanner = "Profile settings updated.";
    notifyListeners();
  }

  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    refreshCreatorFeed();
  }

  void setCity(String city) {
    if (_selectedCity == city) return;
    _selectedCity = city;
    refreshCreatorFeed();
  }

  void setPriceRange(RangeValues range) {
    _priceRange = range;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void enableGeoLocation(String city) {
    _isGeoLocationEnabled = true;
    _detectedCity = city;
    if (_selectedCity != city) {
      _selectedCity = city;
      refreshCreatorFeed();
    } else {
      notifyListeners();
    }
  }

  /// Resets all discovery filters and fetches page 0 in a single server call.
  void resetDiscoveryFilters({String city = "All Locations"}) {
    _selectedCategory = "All Categories";
    _selectedCity = city;
    _priceRange = const RangeValues(500, 20000);
    _searchQuery = "";
    refreshCreatorFeed();
  }

  // Record profile click
  void recordProfileClick(Influencer clicked, List<Influencer> currentFeed) {
    for (int i = 0; i < currentFeed.length; i++) {
      if (currentFeed[i].id != clicked.id) {
        final index = _influencers.indexWhere((e) => e.id == currentFeed[i].id);
        if (index != -1) {
          _influencers[index] = _influencers[index].copyWith(
            impressionsCount: _influencers[index].impressionsCount + 1,
          );
        }
      }
    }

    final clickedIdx = _influencers.indexWhere((e) => e.id == clicked.id);
    if (clickedIdx != -1) {
      _influencers[clickedIdx] = _influencers[clickedIdx].copyWith(
        viewsCount: _influencers[clickedIdx].viewsCount + 1,
      );
    }

    final area = _brandUser.area.isNotEmpty ? _brandUser.area : _brandArea;
    final city = _brandUser.city.isNotEmpty ? _brandUser.city : _selectedCity;
    final phone = _brandUser.phone.isNotEmpty ? _brandUser.phone : (_userPhone.isNotEmpty ? _userPhone : "+91 98220 81132");

    final newView = ProfileView(
      id: "view_${DateTime.now().millisecondsSinceEpoch}",
      influencerId: clicked.id,
      brandId: _brandUser.id,
      brandName: _brandUser.companyName.isNotEmpty ? _brandUser.companyName : "Regional Enterprise Brand",
      brandEmail: _brandUser.email.isNotEmpty ? _brandUser.email : "campaigns@brand.in",
      brandCategory: clicked.category,
      brandLocation: "$area, $city",
      brandArea: area,
      brandPhone: phone,
      createdAt: DateTime.now(),
      notifiedViaEmail: true,
      isDirectConnect: false,
      isUnlockedByCreator: false,
    );
    _profileViews.insert(0, newView);

    SupabaseService.recordProfileView(newView);
    final realBrandPhone = _brandUser.phone.trim().isNotEmpty ? _brandUser.phone.trim() : _userPhone.trim();
    if (_isAuthenticated &&
        _userEmail.isNotEmpty &&
        _userEmail != 'guest@gmail.com' &&
        clicked.contactPrimary.trim().isNotEmpty &&
        realBrandPhone.isNotEmpty) {
      final tier = clicked.membershipTier.toLowerCase();
      final isPremiumTier = tier == 'gold' || tier == 'burgundy';
      SupabaseService.sendWhatsAppProfileViewAlert(
        influencerPhone: clicked.contactPrimary.trim(),
        recipientName: clicked.name,
        influencerTier: clicked.membershipTier,
        brandName: newView.brandName,
        brandPerson: _brandUser.name,
        brandPhone: realBrandPhone,
        brandLocation: "$area, $city",
        brandCategory: clicked.category,
      ).then((waRes) {
        if (waRes['ok'] == true) {
          _statusBanner = isPremiumTier
              ? "WhatsApp alert sent to ${clicked.name} (${tier.toUpperCase()}): brand details shared."
              : "WhatsApp alert sent to ${clicked.name}: anonymous view notice (upgrade prompt).";
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void selectInspectorInfluencer(Influencer influencer, {PlatformMedia? initialMedia}) {
    _selectedInspectorInfluencer = influencer;
    _activePlayingMedia = initialMedia ??
        influencer.topInstagramReel ??
        (influencer.mediaFeed.isNotEmpty ? influencer.mediaFeed.first : null);
    notifyListeners();
  }

  void setActivePlayingMedia(PlatformMedia media) {
    _activePlayingMedia = media;
    notifyListeners();
  }

  void closeInspector() {
    _selectedInspectorInfluencer = null;
    _activePlayingMedia = null;
    notifyListeners();
  }

  Future<void> syncInfluencerFeeds(String influencerId) async {
    final idx = _influencers.indexWhere((e) => e.id == influencerId);
    if (idx == -1) return;

    _isSyncingFeeds = true;
    notifyListeners();

    try {
      final updated = await SocialSyncService.syncFeedsForCreator(_influencers[idx]);
      _influencers[idx] = updated;
      if (_selectedInspectorInfluencer?.id == influencerId) {
        _selectedInspectorInfluencer = updated;
      }
      _statusBanner = "✨ Live feeds synced for ${updated.name}! Latest reels and shorts refreshed.";
    } catch (_) {
    } finally {
      _isSyncingFeeds = false;
      notifyListeners();
    }
  }

  // Unlock single creator contact details & trigger automated WhatsApp inquiry alert
  String unlockDirectContact(
    String influencerId, {
    String offerType = 'Paid Reel',
    String? reelTitle,
    String? customNote,
  }) {
    final dealRef = getDealRefFor(influencerId);
    sendAutomatedDirectInquiry(
      influencerId,
      offerType: offerType,
      reelTitle: reelTitle,
      customNote: customNote,
    );
    return dealRef;
  }

  // Unlock creator contact & await the automated WhatsApp dispatch from our designated business number
  Future<Map<String, dynamic>> sendAutomatedDirectInquiry(
    String influencerId, {
    String offerType = 'Paid Reel',
    String? reelTitle,
    String? customNote,
  }) async {
    _unlockedCreatorIds.add(influencerId);
    final dealRef = getDealRefFor(influencerId);

    final inf = _influencers.firstWhere((e) => e.id == influencerId, orElse: () => _activeInfluencer);
    final area = _brandUser.area.isNotEmpty ? _brandUser.area : _brandArea;
    final city = _brandUser.city.isNotEmpty ? _brandUser.city : _selectedCity;
    final realBrandPhone = _brandUser.phone.trim().isNotEmpty ? _brandUser.phone.trim() : _userPhone.trim();
    final brandName = _brandUser.companyName.isNotEmpty
        ? _brandUser.companyName
        : (_userName.isNotEmpty ? _userName : "Verified Brand Partner");

    final connectView = ProfileView(
      id: "view_connect_${DateTime.now().millisecondsSinceEpoch}",
      influencerId: influencerId,
      brandId: _brandUser.id,
      brandName: brandName,
      brandEmail: _userEmail.isNotEmpty ? _userEmail : "brand.connect@pulse.in",
      brandCategory: "$offerType • Ref #$dealRef",
      brandLocation: "$area, $city",
      brandArea: area,
      brandPhone: realBrandPhone,
      createdAt: DateTime.now(),
      notifiedViaEmail: true,
      isDirectConnect: true,
      isUnlockedByCreator: true,
    );
    _profileViews.insert(0, connectView);

    _statusBanner = "Sending automated WhatsApp inquiry to ${inf.name} (Ref #$dealRef)...";
    notifyListeners();

    // Ping 1: Server-side privacy-enforced unlock + official WhatsApp alert (`unlock-inquiry`)
    final unlockRes = await SupabaseService.unlockCreatorInquiry(
      influencerId: influencerId,
      dealRef: dealRef,
      offerType: offerType,
      brandName: brandName,
      brandPerson: _brandUser.name,
      brandEmail: _userEmail.isNotEmpty ? _userEmail : "brand.connect@pulse.in",
      brandPhone: realBrandPhone,
      brandLocation: "$area, $city",
      brandCategory: inf.category,
      brandBudget: inf.pricePerReel.toInt().toString(),
      reelTitle: reelTitle ?? (inf.topInstagramReel?.title ?? ''),
      inquiryNote: customNote ?? '',
    );

    if (unlockRes['ok'] == true) {
      final revealed = unlockRes['contact_revealed'] == true;
      if (revealed) {
        final idx = _influencers.indexWhere((e) => e.id == influencerId);
        if (idx != -1) {
          _influencers[idx] = _influencers[idx].copyWith(
            contactPrimary: unlockRes['contact_primary']?.toString() ?? _influencers[idx].contactPrimary,
            contactSecondary: unlockRes['contact_secondary']?.toString() ?? _influencers[idx].contactSecondary,
            emailPersonal: unlockRes['email_personal']?.toString() ?? _influencers[idx].emailPersonal,
            emailWork: (unlockRes['email_work']?.toString() ?? '').isNotEmpty
                ? unlockRes['email_work'].toString()
                : _influencers[idx].emailWork,
          );
          if (_selectedInspectorInfluencer?.id == influencerId) {
            _selectedInspectorInfluencer = _influencers[idx];
          }
        }
      }
      final waSent = unlockRes['whatsapp_alert_sent'] == true;
      final waErr = unlockRes['whatsapp_error']?.toString();
      _statusBanner = revealed
          ? (waSent
              ? "Automated WhatsApp inquiry sent to ${inf.name} (Ref #$dealRef)! Contact unlocked."
              : "Contact unlocked (Ref #$dealRef). WhatsApp alert: ${waErr ?? unlockRes['whatsapp_status']}.")
          : (waSent
              ? "Private WhatsApp inquiry sent to ${inf.name} (Ref #$dealRef)! Connect via IG DM or Work Email."
              : "Inquiry logged (Ref #$dealRef). WhatsApp alert: ${waErr ?? unlockRes['whatsapp_status']}.");
      notifyListeners();
      return {
        ...unlockRes,
        'deal_ref': dealRef,
        'ok': waSent,
        if (!waSent && waErr != null) 'message': waErr,
      };
    }

    // Fallback when unlock-inquiry Edge Function is not deployed yet (or offline/mock mode)
    SupabaseService.recordProfileView(connectView);
    if (inf.contactPrimary.trim().isEmpty) {
      _statusBanner = inf.isPhonePrivate
          ? "Inquiry logged (Ref #$dealRef)! ${inf.name}'s phone is private — reach out via IG DM or Work Email."
          : "Contact unlocked (Ref #$dealRef). No WhatsApp number listed for ${inf.name}.";
      notifyListeners();
      return {'ok': false, 'deal_ref': dealRef, 'message': 'No WhatsApp number listed for creator.'};
    }

    final waRes = await SupabaseService.sendWhatsAppDirectInquiryAlert(
      influencerPhone: inf.contactPrimary.trim(),
      recipientName: inf.name,
      influencerTier: inf.membershipTier,
      dealRef: dealRef,
      offerType: offerType,
      brandName: brandName,
      brandPerson: _brandUser.name,
      brandPhone: realBrandPhone,
      brandLocation: "$area, $city",
      brandCategory: inf.category,
      brandBudget: inf.pricePerReel.toInt().toString(),
      reelTitle: reelTitle ?? (inf.topInstagramReel?.title ?? ''),
      inquiryNote: customNote ?? '',
    );

    if (waRes['ok'] == true) {
      _statusBanner = inf.isPhonePrivate
          ? "Private WhatsApp inquiry sent to ${inf.name} (Ref #$dealRef)! Reach out via IG DM or Work Email."
          : "Automated WhatsApp inquiry sent to ${inf.name} (Ref #$dealRef)! Contact unlocked.";
    } else {
      _statusBanner = "Contact unlocked (Ref #$dealRef). Automated WhatsApp alert failed: ${waRes['message'] ?? 'delivery error'}.";
    }
    notifyListeners();
    return {'deal_ref': dealRef, ...waRes};
  }

  // Influencer reveals who viewed their profile (~₹149~ ₹0 Free Promo)
  void unlockProfileViewDetails(String viewId) {
    final idx = _profileViews.indexWhere((v) => v.id == viewId);
    if (idx != -1) {
      _profileViews[idx] = _profileViews[idx].copyWith(isUnlockedByCreator: true);
      // Upgrade tier to Gold for 90 days for free
      _activeInfluencer = _activeInfluencer.copyWith(membershipTier: 'gold');
      _statusBanner = "Brand details unlocked! Phone number is now visible.";
      notifyListeners();
    }
  }

  // Razorpay Brand Subscription Unlock (₹49/month)
  void unlockBrandSubscription() {
    _brandUser = _brandUser.copyWith(
      subscriptionStatus: true,
      subscriptionExpiry: DateTime.now().add(const Duration(days: 30)),
    );
    if (_isAuthenticated && _userEmail.isNotEmpty && _userEmail != 'guest@gmail.com') {
      SupabaseService.upsertBrand(_brandUser, authEmail: _userEmail);
    }
    _statusBanner = "Creator contacts unlocked across India.";
    notifyListeners();
  }

  // Influencer Membership Upgrade via Razorpay (Gold ₹149 / Burgundy ₹399)
  void upgradeInfluencerTier(String tier, {int days = 90}) {
    _activeInfluencer = _activeInfluencer.copyWith(
      membershipTier: tier,
      membershipExpiry: DateTime.now().add(Duration(days: days)),
    );

    final idx = _influencers.indexWhere((e) => e.id == _activeInfluencer.id);
    if (idx != -1) {
      _influencers[idx] = _activeInfluencer;
    }

    SupabaseService.saveInfluencer(_activeInfluencer);
    _statusBanner = "Membership updated: You are now on the ${tier.toUpperCase()} plan!";
    notifyListeners();
  }

  // Update Influencer Portfolio
  Future<bool> updateActiveInfluencer(Influencer updated) async {
    _activeInfluencer = updated;
    final idx = _influencers.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      _influencers[idx] = updated;
    } else {
      _influencers.insert(0, updated);
    }

    if (_selectedInspectorInfluencer?.id == updated.id) {
      _selectedInspectorInfluencer = updated;
      _activePlayingMedia = updated.topInstagramReel ??
          (updated.mediaFeed.isNotEmpty ? updated.mediaFeed.first : _activePlayingMedia);
    }

    _statusBanner = "Publishing your creator portfolio...";
    notifyListeners();

    final success = await SupabaseService.saveInfluencer(updated, lat: _latitude, lng: _longitude, isOnboarded: true);
    if (success) {
      _statusBanner = "Creator profile published live!";
    } else {
      _statusBanner = "Saved locally — couldn't sync with the server right now. Please try again.";
    }
    notifyListeners();
    return success;
  }

  void clearStatusBanner() {
    _statusBanner = null;
    notifyListeners();
  }

  // -------------------------------------------------------------
  // BRAND CAMPAIGNS: Creation, QR Generation, Check-In Verification, & Summary
  // -------------------------------------------------------------
  String _generateCampaignQrToken(String campaignName) {
    final alpha = campaignName.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final prefix = alpha.isEmpty
        ? 'CMP'
        : alpha.substring(0, alpha.length >= 4 ? 4 : alpha.length);
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random();
    final suffix = List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
    return 'INF-$prefix-$suffix';
  }

  Future<BrandCampaign> createCampaign({
    required String name,
    required String eventType,
    required String description,
    required Influencer influencer,
    required String associatedPhones,
    required String venue,
    required DateTime startDate,
    required DateTime endDate,
    int expectedGuests = 50,
  }) async {
    final now = DateTime.now();
    final qrToken = _generateCampaignQrToken(name);
    final resolvedBrandName = _brandUser.companyName.isNotEmpty
        ? _brandUser.companyName
        : (_userName.isNotEmpty ? _userName : 'Brand Partner');
    final cleanBrandEmail = _userEmail.trim().toLowerCase();
    final initialStatus = now.isAfter(endDate)
        ? 'completed'
        : (now.isBefore(startDate) ? 'upcoming' : 'active');

    final campaign = BrandCampaign(
      id: 'camp_${now.millisecondsSinceEpoch}',
      brandId: _brandUser.id,
      brandEmail: cleanBrandEmail,
      brandName: resolvedBrandName,
      name: name.trim(),
      eventType: eventType.trim(),
      description: description.trim(),
      influencerId: influencer.id,
      influencerName: influencer.name,
      influencerPhone: influencer.canShareDirectPhone ? influencer.contactPrimary : '',
      influencerFollowers: influencer.followersCount,
      associatedPhones: associatedPhones.trim(),
      venue: venue.trim(),
      qrCodeToken: qrToken,
      expectedGuests: expectedGuests > 0 ? expectedGuests : 50,
      actualCheckIns: 0,
      startDate: startDate,
      endDate: endDate,
      status: initialStatus,
      creatorNotified: true,
      handoffNotes:
          'Hand over this common QR Code ($qrToken) physically or digitally to ${influencer.name} (${influencer.canShareDirectPhone ? influencer.contactPrimary : 'IG DM / Work Email'}). Customers arriving at $venue present this code from ${influencer.name} so your team can verify matching entries.',
      createdAt: now,
    );

    _campaigns.insert(0, campaign);
    _statusBanner =
        "Campaign '${campaign.name}' created! Common QR Code ($qrToken) ready for ${influencer.name}.";
    notifyListeners();

    // Persist campaign & convey invitation/QR details to linked creator
    SupabaseService.upsertCampaign(campaign);

    final inviteView = ProfileView(
      id: 'view_camp_${now.millisecondsSinceEpoch}',
      influencerId: influencer.id,
      brandId: _brandUser.id,
      brandName: resolvedBrandName,
      brandEmail: cleanBrandEmail.isNotEmpty ? cleanBrandEmail : 'brand@influencer.io',
      brandCategory: '$eventType • QR: $qrToken',
      brandLocation: venue.trim().isNotEmpty ? venue.trim() : '$_brandArea, $_selectedCity',
      brandArea: _brandArea,
      brandPhone: associatedPhones.trim(),
      createdAt: now,
      notifiedViaEmail: true,
      isDirectConnect: true,
      isUnlockedByCreator: true,
    );
    _profileViews.insert(0, inviteView);
    SupabaseService.recordProfileView(inviteView);

    if (influencer.contactPrimary.trim().isNotEmpty) {
      SupabaseService.sendWhatsAppProfileViewAlert(
        influencerPhone: influencer.contactPrimary.trim(),
        recipientName: influencer.name,
        influencerTier: influencer.membershipTier,
        brandName: resolvedBrandName,
        brandPerson: _brandUser.name,
        brandPhone: associatedPhones.trim(),
        brandLocation: venue.trim(),
        brandCategory: '$eventType QR: $qrToken',
      );
    } else {
      SupabaseService.sendCampaignWhatsAppAlert(
        influencerId: influencer.id,
        brandName: resolvedBrandName,
        brandPerson: _brandUser.name,
        brandPhone: associatedPhones.trim(),
        brandLocation: venue.trim(),
        brandCategory: '$eventType QR: $qrToken',
      );
    }

    SupabaseService.notifyCampaignSummary(
      event: 'campaign_created',
      campaign: campaign,
      campaignsHosted: campaignsHostedCount,
      successfulCampaigns: successfulCampaignsCount,
      influencerEmail: influencer.emailWork,
    );

    return campaign;
  }

  /// Verifies a customer's presented QR code against the campaign's common QR code.
  QrVerificationResult verifyCampaignQrCode(
    String rawInput, {
    String? campaignId,
    String guestLabel = 'Event Guest',
  }) {
    final scanned = rawInput.trim().toUpperCase();
    if (scanned.isEmpty) {
      return const QrVerificationResult(
        isValid: false,
        message: 'Please scan or enter a QR code to verify.',
      );
    }

    BrandCampaign? target;
    if (campaignId != null) {
      final idx = _campaigns.indexWhere((c) => c.id == campaignId);
      if (idx == -1) {
        return const QrVerificationResult(
          isValid: false,
          message: 'Campaign not found.',
        );
      }
      final candidate = _campaigns[idx];
      if (candidate.qrCodeToken.toUpperCase() != scanned) {
        return QrVerificationResult(
          isValid: false,
          campaign: candidate,
          message:
              'QR Code mismatch! Expected code for "${candidate.name}" does not match "$scanned".',
        );
      }
      target = candidate;
    } else {
      final idx = _campaigns.indexWhere(
        (c) => c.qrCodeToken.toUpperCase() == scanned,
      );
      if (idx == -1) {
        return QrVerificationResult(
          isValid: false,
          message: 'Invalid QR Code "$scanned". No matching campaign found.',
        );
      }
      target = _campaigns[idx];
    }

    if (target.isCompleted) {
      return QrVerificationResult(
        isValid: false,
        campaign: target,
        message: 'Campaign "${target.name}" has already ended.',
      );
    }

    final checkIn = CampaignCheckIn(
      id: 'chk_${DateTime.now().millisecondsSinceEpoch}_${target.actualCheckIns + 1}',
      campaignId: target.id,
      scannedCode: scanned,
      guestLabel: guestLabel.trim().isEmpty ? 'Event Guest' : guestLabel.trim(),
      verifiedAt: DateTime.now(),
    );

    final updated = target.copyWith(
      actualCheckIns: target.actualCheckIns + 1,
      status: 'active',
    );
    final idx = _campaigns.indexWhere((c) => c.id == target!.id);
    if (idx != -1) {
      _campaigns[idx] = updated;
    }
    _campaignCheckIns.putIfAbsent(updated.id, () => []).insert(0, checkIn);

    _statusBanner =
        'Verified QR! Guest #${updated.actualCheckIns} checked in for ${updated.name} (${updated.turnaroundRatioFormatted} turnaround).';
    notifyListeners();

    SupabaseService.upsertCampaign(updated);
    SupabaseService.recordCampaignCheckIn(checkIn);

    return QrVerificationResult(
      isValid: true,
      message:
          'QR Code Matched! Customer #${updated.actualCheckIns} checked in for ${updated.name}.',
      campaign: updated,
      checkIn: checkIn,
    );
  }

  /// Ends a campaign and sends the end-of-campaign turnout & turnaround summary email to the brand.
  Future<BrandCampaign?> completeCampaign(String campaignId) async {
    final idx = _campaigns.indexWhere((c) => c.id == campaignId);
    if (idx == -1) return null;

    var updated = _campaigns[idx].copyWith(status: 'completed');
    _campaigns[idx] = updated;
    notifyListeners();

    final mailRes = await SupabaseService.notifyCampaignSummary(
      event: 'campaign_completed',
      campaign: updated,
      campaignsHosted: campaignsHostedCount,
      successfulCampaigns: successfulCampaignsCount,
    );

    if (mailRes['ok'] == true) {
      updated = updated.copyWith(summaryMailSent: true);
      _campaigns[idx] = updated;
      _statusBanner =
          'Campaign "${updated.name}" completed! Summary mailed to ${updated.brandEmail}.';
    } else {
      _statusBanner =
          'Campaign "${updated.name}" completed! Final turnaround: ${updated.actualCheckIns}/${updated.expectedGuests} guests (${updated.turnaroundRatioFormatted}).';
    }
    notifyListeners();

    SupabaseService.upsertCampaign(updated);
    return updated;
  }
}
