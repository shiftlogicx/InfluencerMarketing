import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/influencer.dart';
import '../models/brand_user.dart';
import '../models/campaign.dart';
import '../models/profile_view.dart';
import '../models/platform_media.dart';
import 'mock_data.dart';
import 'social_sync_service.dart';

class SupabaseService {
  // NOTE: Uses the public anon key (safe for frontend bundles). Never commit or ship service_role keys in client code.
  static const String url = "https://zmbutpslrmbrqncuiowr.supabase.co";
  static const String apiKey =
      "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InptYnV0cHNscm1icnFuY3Vpb3dyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTMxMjM1MDUsImV4cCI6MjEwODY5OTUwNX0.lViAWCu7qNUdpgWa-3vjguZ0KS32IfB0TyLKJeFsIc8";
  static const Duration _timeout = Duration(seconds: 12);
  static const int defaultPageSize = 12;
  static const int maxPortfolioImageBytes = 350 * 1024;
  static const String _publicInfluencerColumns =
      "id,name,age,city,state,email_work,social_links,collabs,category,price_per_reel,"
      "portfolio_images,membership_tier,membership_expiry,bio,followers_count,rating,"
      "impressions_count,views_count,created_at,updated_at";

  static Map<String, String> get _headers => {
        "apikey": apiKey,
        "Authorization": "Bearer $apiKey",
        "Content-Type": "application/json",
        "Prefer": "return=representation",
      };

  // -------------------------------------------------------------
  // SUPABASE STORAGE: Creator Portfolio Images
  // -------------------------------------------------------------
  static Future<String?> uploadPortfolioImageBytes({
    required List<int> bytes,
    required String filename,
    String contentType = "image/jpeg",
  }) async {
    if (bytes.isEmpty || bytes.length > maxPortfolioImageBytes) {
      return null;
    }
    try {
      final uploadUrl = "$url/storage/v1/object/creator-portfolio/$filename";
      final res = await http.post(
        Uri.parse(uploadUrl),
        headers: {
          "apikey": apiKey,
          "Authorization": "Bearer $apiKey",
          "Content-Type": contentType,
          "cache-control": "public, max-age=2592000",
          "x-upsert": "true",
        },
        body: bytes,
      ).timeout(_timeout);

      if (res.statusCode == 200 || res.statusCode == 201) {
        return "$url/storage/v1/object/public/creator-portfolio/$filename";
      }
    } catch (_) {}
    return null;
  }

  // -------------------------------------------------------------
  // AUTH & CREDENTIALS: app_credentials table
  // -------------------------------------------------------------
  static Future<Map<String, dynamic>> signUpWithCredentials({
    required String email,
    required String password,
    required String name,
    required String role,
  }) async {
    try {
      final cleanEmail = email.toLowerCase().trim();
      final payload = {
        "email": cleanEmail,
        "password_hash": password,
        "name": name.trim().isNotEmpty ? name.trim() : cleanEmail.split('@')[0],
        "role": role,
        "auth_provider": "email",
        "is_onboarded": false,
        "updated_at": DateTime.now().toIso8601String(),
      };

      final res = await http.post(
        Uri.parse("$url/rest/v1/app_credentials"),
        headers: {
          ..._headers,
          "Prefer": "return=representation",
        },
        body: jsonEncode(payload),
      );

      if (res.statusCode == 201 || res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        return {"success": true, "user": data.isNotEmpty ? data[0] : payload};
      } else {
        return {"success": false, "error": "An account already exists with this email. Please Sign In."};
      }
    } catch (e) {
      return {"success": false, "error": e.toString()};
    }
  }

  static Future<Map<String, dynamic>> signInWithCredentials({
    required String email,
    required String password,
  }) async {
    try {
      final cleanEmail = email.toLowerCase().trim();
      final res = await http.get(
        Uri.parse("$url/rest/v1/app_credentials?email=eq.${Uri.encodeComponent(cleanEmail)}&select=*"),
        headers: _headers,
      );

      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        if (data.isNotEmpty) {
          final user = data[0];
          if (user['password_hash'] == password) {
            return {"success": true, "user": user};
          } else {
            return {"success": false, "error": "Incorrect password. Please verify your credentials."};
          }
        } else {
          return {"success": false, "error": "No account found with this email. Please create an account."};
        }
      }
    } catch (e) {
      return {"success": false, "error": e.toString()};
    }
    return {"success": false, "error": "Authentication request failed. Please check network."};
  }

  static Future<Map<String, dynamic>> syncGoogleUser({
    required String email,
    required String name,
    required String role,
    String photoUrl = "",
  }) async {
    try {
      final cleanEmail = email.toLowerCase().trim();
      final checkRes = await http.get(
        Uri.parse("$url/rest/v1/app_credentials?email=eq.${Uri.encodeComponent(cleanEmail)}&select=*"),
        headers: _headers,
      ).timeout(_timeout);

      if (checkRes.statusCode == 200) {
        final List<dynamic> existing = jsonDecode(checkRes.body);
        if (existing.isNotEmpty) {
          return {"success": true, "user": existing[0], "isNew": false};
        }
      }

      final payload = {
        "email": cleanEmail,
        "password_hash": "google_oauth_token",
        "name": name.trim().isNotEmpty ? name.trim() : cleanEmail.split('@')[0],
        "role": role,
        "auth_provider": "google",
        "is_onboarded": false,
        "updated_at": DateTime.now().toIso8601String(),
      };

      final res = await http.post(
        Uri.parse("$url/rest/v1/app_credentials"),
        headers: {
          ..._headers,
          "Prefer": "return=representation,resolution=merge-duplicates",
        },
        body: jsonEncode(payload),
      ).timeout(_timeout);

      if (res.statusCode == 201 || res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        return {"success": true, "user": data.isNotEmpty ? data[0] : payload, "isNew": true};
      }
    } catch (_) {}
    return {
      "success": true,
      "user": {"email": email, "name": name, "role": role, "is_onboarded": false},
      "isNew": true
    };
  }

  static Future<void> markUserOnboarded(String email) async {
    try {
      await http.patch(
        Uri.parse("$url/rest/v1/app_credentials?email=eq.${Uri.encodeComponent(email.toLowerCase().trim())}"),
        headers: _headers,
        body: jsonEncode({"is_onboarded": true, "updated_at": DateTime.now().toIso8601String()}),
      );
    } catch (_) {}
  }

  // -------------------------------------------------------------
  // CREATORS: users_influencer table
  // -------------------------------------------------------------
  static Future<List<Influencer>> fetchInfluencers({
    String? city,
    String? category,
    double? maxPrice,
    int limit = defaultPageSize,
    int offset = 0,
  }) async {
    final page = await fetchInfluencersPage(
      city: city,
      category: category,
      maxPrice: maxPrice,
      limit: limit,
      offset: offset,
    );
    if (page.fromNetwork) {
      return page.items;
    }
    return offset == 0 ? MockData.initialInfluencers : const [];
  }

  /// Fetches a server-filtered, paginated discovery slice (never downloads nationwide PII).
  static Future<({List<Influencer> items, bool hasMore, bool fromNetwork})> fetchInfluencersPage({
    String? city,
    String? category,
    double? maxPrice,
    int limit = defaultPageSize,
    int offset = 0,
  }) async {
    final filters = <String>[
      "order=rating.desc,created_at.desc",
      "limit=$limit",
      "offset=$offset",
    ];
    final cleanCity = (city ?? "").trim();
    if (cleanCity.isNotEmpty && cleanCity != "All Locations") {
      filters.add("city=ilike.${Uri.encodeComponent('*$cleanCity*')}");
    }
    final cleanCategory = (category ?? "").trim();
    if (cleanCategory.isNotEmpty && cleanCategory != "All Categories") {
      filters.add("category=eq.${Uri.encodeComponent(cleanCategory)}");
    }
    if (maxPrice != null && maxPrice > 0 && maxPrice < 20000) {
      filters.add("price_per_reel=lte.${maxPrice.toInt()}");
    }
    final querySuffix = filters.join("&");

    try {
      // 1. Prefer dedicated non-PII discovery view (zero creator phones/emails exposed)
      final viewRes = await http.get(
        Uri.parse("$url/rest/v1/public_influencers?select=*&$querySuffix"),
        headers: _headers,
      ).timeout(_timeout);
      if (viewRes.statusCode == 200) {
        final List<dynamic> data = jsonDecode(viewRes.body);
        final items = data.map((item) => _mapJsonToInfluencer(item)).toList();
        return (items: items, hasMore: items.length >= limit, fromNetwork: true);
      }

      // 2. Fallback to explicit non-PII column projection on users_influencer
      final res = await http.get(
        Uri.parse("$url/rest/v1/users_influencer?select=$_publicInfluencerColumns&$querySuffix"),
        headers: _headers,
      ).timeout(_timeout);

      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        final items = data.map((item) => _mapJsonToInfluencer(item)).toList();
        return (items: items, hasMore: items.length >= limit, fromNetwork: true);
      }
    } catch (_) {
      // Offline / unreachable fallback handled by caller
    }
    return (items: const <Influencer>[], hasMore: false, fromNetwork: false);
  }

  static Future<bool> saveInfluencer(Influencer inf, {double? lat, double? lng, bool isOnboarded = true}) async {
    try {
      final payload = {
        "id": _isValidUuid(inf.id)
            ? inf.id
            : "a1000000-0000-0000-0000-${(inf.id.hashCode.abs() % 0xFFFFFFFFFFFF).toRadixString(16).padLeft(12, '0')}",
        "name": inf.name,
        "age": inf.age,
        "address": inf.address,
        "city": inf.city,
        "state": inf.state,
        "contact_primary": inf.contactPrimary,
        "contact_secondary": inf.contactSecondary,
        "email_personal": inf.emailPersonal,
        "email_work": inf.emailWork,
        "social_links": inf.socialLinks,
        "collabs": inf.collabs,
        "category": inf.category,
        "price_per_reel": inf.pricePerReel,
        "portfolio_images": inf.portfolioImages,
        "membership_tier": inf.membershipTier,
        "bio": inf.bio,
        "followers_count": inf.followersCount,
        "rating": inf.rating,
        "impressions_count": inf.impressionsCount,
        "views_count": inf.viewsCount,
        if (lat != null) "latitude": lat,
        if (lng != null) "longitude": lng,
        "is_onboarded": isOnboarded,
        "updated_at": DateTime.now().toIso8601String(),
      };

      final res = await http.post(
        Uri.parse("$url/rest/v1/users_influencer"),
        headers: {
          ..._headers,
          "Prefer": "resolution=merge-duplicates",
        },
        body: jsonEncode(payload),
      );

      return res.statusCode == 201 || res.statusCode == 200 || res.statusCode == 204;
    } catch (e) {
      return false;
    }
  }

  /// Normalizes a social profile URL or @handle into a lowercase handle key for duplicate checking.
  static String normalizeSocialHandle(String raw) {
    final cleaned = raw.trim().toLowerCase().split('?').first.split('#').first;
    if (cleaned.isEmpty) return '';
    final segments = cleaned.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return '';
    String handle = segments.last;
    if (handle.startsWith('@')) handle = handle.substring(1);
    if (handle == 'creator' || handle == 'yourhandle' || handle == 'feed') return '';
    return handle;
  }

  /// Checks both local list and Supabase `users_influencer` for another creator claiming the same handle.
  static Future<String?> findClaimedSocialHandle({
    required Map<String, String> socialLinks,
    required String currentInfluencerId,
    required List<Influencer> localInfluencers,
  }) async {
    const checkedKeys = {'ig': 'Instagram', 'yt': 'YouTube'};
    final targetHandles = <String, String>{};
    for (final entry in checkedKeys.entries) {
      final norm = normalizeSocialHandle(socialLinks[entry.key] ?? '');
      if (norm.isNotEmpty) targetHandles[entry.key] = norm;
    }
    if (targetHandles.isEmpty) return null;

    // 1. Check in-memory creators
    for (final other in localInfluencers) {
      if (other.id == currentInfluencerId) continue;
      for (final entry in targetHandles.entries) {
        final otherNorm = normalizeSocialHandle(other.socialLinks[entry.key] ?? '');
        if (otherNorm.isNotEmpty && otherNorm == entry.value) {
          return "${checkedKeys[entry.key]} handle '@${entry.value}' is already claimed by ${other.name}.";
        }
      }
    }

    // 2. Check remote Supabase public_influencers view (fallback to users_influencer)
    try {
      var res = await http.get(
        Uri.parse("$url/rest/v1/public_influencers?select=id,name,social_links"),
        headers: _headers,
      ).timeout(_timeout);
      if (res.statusCode != 200) {
        res = await http.get(
          Uri.parse("$url/rest/v1/users_influencer?select=id,name,social_links"),
          headers: _headers,
        ).timeout(_timeout);
      }
      if (res.statusCode == 200) {
        final List<dynamic> rows = jsonDecode(res.body);
        for (final row in rows) {
          final rowId = row['id']?.toString() ?? '';
          if (rowId == currentInfluencerId) continue;
          final rowSocial = row['social_links'];
          if (rowSocial is Map) {
            for (final entry in targetHandles.entries) {
              final otherNorm = normalizeSocialHandle(rowSocial[entry.key]?.toString() ?? '');
              if (otherNorm.isNotEmpty && otherNorm == entry.value) {
                final ownerName = row['name']?.toString() ?? 'another creator';
                return "${checkedKeys[entry.key]} handle '@${entry.value}' is already claimed by $ownerName.";
              }
            }
          }
        }
      }
    } catch (_) {}

    return null;
  }

  /// Dispatches a real 6-digit phone verification OTP via the WhatsApp Edge Function.
  static Future<Map<String, dynamic>> sendPhoneOtpViaWhatsApp({
    required String phone,
    required String otpCode,
  }) async {
    try {
      final res = await http.post(
        Uri.parse("$url/functions/v1/send-whatsapp"),
        headers: _headers,
        body: jsonEncode({
          "event": "otp",
          "recipient_phone": phone,
          "otp_code": otpCode,
        }),
      );
      final Map<String, dynamic> body =
          res.body.isNotEmpty ? (jsonDecode(res.body) as Map<String, dynamic>) : {};
      return {
        "ok": res.statusCode == 200 && body["status"] == "sent",
        "http_status": res.statusCode,
        ...body,
      };
    } catch (e) {
      return {"ok": false, "status": "network_error", "message": e.toString()};
    }
  }

  // -------------------------------------------------------------
  // BRANDS: users_brand table
  // -------------------------------------------------------------
  static Future<Map<String, dynamic>?> fetchBrandByEmail(String email) async {
    try {
      final clean = email.toLowerCase().trim();
      if (clean.isEmpty) return null;
      final res = await http.get(
        Uri.parse("$url/rest/v1/users_brand?email=eq.${Uri.encodeComponent(clean)}&limit=1"),
        headers: _headers,
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        if (data.isNotEmpty) return data[0] as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static bool _isValidUuid(String value) {
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value);
  }

  static Future<Influencer?> fetchInfluencerByEmail(String email) async {
    try {
      final clean = email.toLowerCase().trim();
      if (clean.isEmpty) return null;

      // Prefer server-side creator_self hydrate (works even after strict anon SELECT revoke)
      final fnRes = await http.post(
        Uri.parse("$url/functions/v1/unlock-inquiry"),
        headers: _headers,
        body: jsonEncode({"mode": "creator_self", "email": clean}),
      ).timeout(_timeout);
      if (fnRes.statusCode == 200) {
        final Map<String, dynamic> decoded = jsonDecode(fnRes.body);
        if (decoded['ok'] == true && decoded['influencer'] is Map<String, dynamic>) {
          return _mapJsonToInfluencer(decoded['influencer'] as Map<String, dynamic>);
        }
      }

      final res = await http.get(
        Uri.parse("$url/rest/v1/users_influencer?email_work=eq.${Uri.encodeComponent(clean)}&limit=1"),
        headers: _headers,
      ).timeout(_timeout);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        if (data.isNotEmpty) return _mapJsonToInfluencer(data[0] as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> upsertBrand(
    BrandUser brand, {
    String? authEmail,
    double? lat,
    double? lng,
    String? contactPerson,
    String? phone,
    String? address,
    String? industry,
    bool? isOnboarded,
  }) async {
    try {
      final lookupEmail = (authEmail != null && authEmail.trim().isNotEmpty)
          ? authEmail.toLowerCase().trim()
          : (brand.email.trim().isNotEmpty ? brand.email.toLowerCase().trim() : "guest@pulse.in");
      final effectiveAddress = (address != null && address.trim().isNotEmpty)
          ? address.trim()
          : brand.address.trim();
      final locationValue = effectiveAddress.isNotEmpty
          ? "$effectiveAddress • ${brand.city}"
          : brand.city;

      final payload = {
        if (brand.id.length >= 36 && brand.id != "b1000000-0000-0000-0000-000000000001")
          "id": brand.id,
        "email": lookupEmail,
        "company_name": brand.companyName,
        "city": locationValue,
        "subscription_status": brand.subscriptionStatus,
        "subscription_expiry": brand.subscriptionExpiry?.toIso8601String(),
        if (lat != null) "latitude": lat,
        if (lng != null) "longitude": lng,
        if (contactPerson != null || brand.name.isNotEmpty)
          "contact_person": contactPerson ?? brand.name,
        if (phone != null || brand.phone.isNotEmpty) "phone": phone ?? brand.phone,
        if (industry != null || brand.industry.isNotEmpty)
          "industry": industry ?? brand.industry,
        if (isOnboarded != null) "is_onboarded": isOnboarded,
        "updated_at": DateTime.now().toIso8601String(),
      };

      final res = await http.post(
        Uri.parse("$url/rest/v1/users_brand?on_conflict=email"),
        headers: {
          ..._headers,
          "Prefer": "resolution=merge-duplicates,return=representation",
        },
        body: jsonEncode(payload),
      );

      return res.statusCode == 201 || res.statusCode == 200 || res.statusCode == 204;
    } catch (e) {
      return false;
    }
  }

  // -------------------------------------------------------------
  // PROFILE VIEWS: profile_views table
  // -------------------------------------------------------------
  static Future<bool> recordProfileView(ProfileView view) async {
    try {
      final payload = {
        "influencer_id": view.influencerId.length >= 36
            ? view.influencerId
            : "a1000000-0000-0000-0000-000000000001",
        "brand_name": view.brandName,
        "brand_email": view.brandEmail,
        "brand_category": view.brandCategory,
        "brand_location": view.brandLocation,
        "created_at": view.createdAt.toIso8601String(),
        "notified_via_email": view.notifiedViaEmail,
      };

      final res = await http.post(
        Uri.parse("$url/rest/v1/profile_views"),
        headers: _headers,
        body: jsonEncode(payload),
      );

      return res.statusCode == 201 || res.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<List<ProfileView>> fetchProfileViews() async {
    try {
      final res = await http.get(
        Uri.parse("$url/rest/v1/profile_views?select=*&order=created_at.desc&limit=25"),
        headers: _headers,
      );

      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        return data.map((item) {
          return ProfileView(
            id: item['id']?.toString() ?? "view_${DateTime.now().millisecondsSinceEpoch}",
            influencerId: item['influencer_id']?.toString() ?? "",
            brandId: item['brand_id']?.toString() ?? "",
            brandName: item['brand_name']?.toString() ?? "Verified Brand",
            brandEmail: item['brand_email']?.toString() ?? "",
            brandCategory: item['brand_category']?.toString() ?? "Campaign",
            brandLocation: item['brand_location']?.toString() ?? "Pune",
            createdAt: item['created_at'] != null ? DateTime.parse(item['created_at']) : DateTime.now(),
            notifiedViaEmail: item['notified_via_email'] ?? true,
          );
        }).toList();
      }
    } catch (_) {}
    return [];
  }

  // -------------------------------------------------------------
  // REAL WHATSAPP NOTIFICATIONS: send-whatsapp Edge Function
  // -------------------------------------------------------------
  static Future<Map<String, dynamic>> sendWhatsAppWelcome({
    required String recipientPhone,
    required String recipientName,
    required String role,
    String businessName = "",
    String influencerTier = "gold",
  }) async {
    return _invokeSendWhatsApp({
      "event": "welcome",
      "recipient_phone": recipientPhone,
      "recipient_name": recipientName,
      "role": role,
      "business_name": businessName,
      "influencer_tier": influencerTier,
    });
  }

  static Future<Map<String, dynamic>> sendWhatsAppProfileViewAlert({
    required String influencerPhone,
    String recipientName = "",
    required String influencerTier,
    required String brandName,
    required String brandPerson,
    required String brandPhone,
    required String brandLocation,
    required String brandCategory,
  }) async {
    return _invokeSendWhatsApp({
      "event": "profile_view",
      "recipient_phone": influencerPhone,
      if (recipientName.trim().isNotEmpty) "recipient_name": recipientName.trim(),
      "influencer_tier": influencerTier.toLowerCase(),
      "brand_name": brandName,
      "brand_person": brandPerson,
      "brand_phone": brandPhone,
      "brand_location": brandLocation,
      "brand_category": brandCategory,
    });
  }

  static Future<Map<String, dynamic>> sendWhatsAppDirectInquiryAlert({
    required String influencerPhone,
    String recipientName = "",
    required String influencerTier,
    required String dealRef,
    required String offerType,
    required String brandName,
    required String brandPerson,
    required String brandPhone,
    required String brandLocation,
    required String brandCategory,
    String brandBudget = "",
    String reelTitle = "",
    String inquiryNote = "",
  }) async {
    return _invokeSendWhatsApp({
      "event": "direct_inquiry",
      "recipient_phone": influencerPhone,
      if (recipientName.trim().isNotEmpty) "recipient_name": recipientName.trim(),
      "influencer_tier": influencerTier.toLowerCase(),
      "deal_ref": dealRef,
      "offer_type": offerType,
      "brand_name": brandName,
      "brand_person": brandPerson,
      "brand_phone": brandPhone,
      "brand_location": brandLocation,
      "brand_category": brandCategory,
      "brand_budget": brandBudget,
      "reel_title": reelTitle,
      "inquiry_note": inquiryNote,
    });
  }

  static Future<Map<String, dynamic>> unlockCreatorInquiry({
    required String influencerId,
    required String dealRef,
    required String offerType,
    required String brandName,
    required String brandPerson,
    required String brandEmail,
    required String brandPhone,
    required String brandLocation,
    required String brandCategory,
    String brandBudget = "",
    String reelTitle = "",
    String inquiryNote = "",
  }) async {
    try {
      final res = await http.post(
        Uri.parse("$url/functions/v1/unlock-inquiry"),
        headers: _headers,
        body: jsonEncode({
          "mode": "brand_unlock",
          "influencer_id": influencerId,
          "deal_ref": dealRef,
          "offer_type": offerType,
          "brand_name": brandName,
          "brand_person": brandPerson,
          "brand_email": brandEmail,
          "brand_phone": brandPhone,
          "brand_location": brandLocation,
          "brand_category": brandCategory,
          "brand_budget": brandBudget,
          "reel_title": reelTitle,
          "inquiry_note": inquiryNote,
        }),
      ).timeout(_timeout);
      if (res.statusCode == 404) {
        return {"ok": false, "fallback_needed": true, "http_status": 404};
      }
      final Map<String, dynamic> body =
          res.body.isNotEmpty ? (jsonDecode(res.body) as Map<String, dynamic>) : {};
      final isNotFound = body["status"] == "not_found";
      return {
        "ok": res.statusCode == 200 && body["ok"] == true,
        if (isNotFound) "fallback_needed": true,
        "http_status": res.statusCode,
        ...body,
      };
    } catch (e) {
      return {
        "ok": false,
        "fallback_needed": true,
        "status": "network_error",
        "message": e.toString(),
      };
    }
  }

  static Future<void> sendCampaignWhatsAppAlert({
    required String influencerId,
    required String brandName,
    required String brandPerson,
    required String brandPhone,
    required String brandLocation,
    required String brandCategory,
  }) async {
    try {
      await http.post(
        Uri.parse("$url/functions/v1/unlock-inquiry"),
        headers: _headers,
        body: jsonEncode({
          "mode": "campaign_alert",
          "influencer_id": influencerId,
          "brand_name": brandName,
          "brand_person": brandPerson,
          "brand_phone": brandPhone,
          "brand_location": brandLocation,
          "brand_category": brandCategory,
        }),
      ).timeout(_timeout);
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> _invokeSendWhatsApp(
      Map<String, dynamic> payload) async {
    try {
      final res = await http.post(
        Uri.parse("$url/functions/v1/send-whatsapp"),
        headers: _headers,
        body: jsonEncode(payload),
      );
      final Map<String, dynamic> body =
          res.body.isNotEmpty ? (jsonDecode(res.body) as Map<String, dynamic>) : {};
      return {
        "ok": res.statusCode == 200 && body["status"] == "sent",
        "http_status": res.statusCode,
        ...body,
      };
    } catch (e) {
      return {
        "ok": false,
        "status": "network_error",
        "message": e.toString(),
      };
    }
  }

  static Influencer _mapJsonToInfluencer(Map<String, dynamic> json) {
    Map<String, String> social = {};
    if (json['social_links'] is Map) {
      (json['social_links'] as Map).forEach((k, v) {
        social[k.toString()] = v?.toString() ?? "";
      });
    }

    List<String> collabs = [];
    if (json['collabs'] is List) {
      collabs = (json['collabs'] as List).map((e) => e.toString()).toList();
    }

    List<String> images = [];
    if (json['portfolio_images'] is List) {
      images = (json['portfolio_images'] as List).map((e) => e.toString()).toList();
    }

    List<PlatformMedia> mediaFeed = [];
    if (json['media_feed'] is List && (json['media_feed'] as List).isNotEmpty) {
      mediaFeed = (json['media_feed'] as List)
          .map((m) => PlatformMedia.fromMap(m as Map<String, dynamic>))
          .where(SocialSyncService.isEmbeddableMedia)
          .toList();
    } else if (json['social_links'] is Map && (json['social_links'] as Map)['media_feed'] is List) {
      mediaFeed = ((json['social_links'] as Map)['media_feed'] as List)
          .map((m) => PlatformMedia.fromMap(m as Map<String, dynamic>))
          .where(SocialSyncService.isEmbeddableMedia)
          .toList();
    }

    final inf = Influencer(
      id: json['id']?.toString() ?? "inf_${DateTime.now().millisecondsSinceEpoch}",
      name: json['name']?.toString() ?? "Creator",
      age: int.tryParse(json['age']?.toString() ?? "24") ?? 24,
      address: json['address']?.toString() ?? "",
      city: json['city']?.toString() ?? "Pune",
      state: json['state']?.toString() ?? "Maharashtra",
      contactPrimary: json['contact_primary']?.toString() ?? "",
      contactSecondary: json['contact_secondary']?.toString() ?? "",
      emailPersonal: json['email_personal']?.toString() ?? "",
      emailWork: json['email_work']?.toString() ?? "creator.work@gmail.com",
      socialLinks: social,
      collabs: collabs,
      category: json['category']?.toString() ?? "Food Blogger",
      pricePerReel: double.tryParse(json['price_per_reel']?.toString() ?? "2000") ?? 2000.0,
      portfolioImages: images.isNotEmpty ? images : [
        "https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=800&q=80"
      ],
      membershipTier: json['membership_tier']?.toString() ?? "gold",
      membershipExpiry: json['membership_expiry'] != null ? DateTime.tryParse(json['membership_expiry']) : null,
      bio: json['bio']?.toString() ?? "",
      followersCount: json['followers_count']?.toString() ?? "45K",
      rating: double.tryParse(json['rating']?.toString() ?? "4.9") ?? 4.9,
      impressionsCount: int.tryParse(json['impressions_count']?.toString() ?? "0") ?? 0,
      viewsCount: int.tryParse(json['views_count']?.toString() ?? "0") ?? 0,
      youtubeSubs: json['youtube_subs']?.toString() ?? "120K",
      linkedinConnections: json['linkedin_connections']?.toString() ?? "18K",
      facebookFollowers: json['facebook_followers']?.toString() ?? "30K",
      twitterFollowers: json['twitter_followers']?.toString() ?? "25K",
      mediaFeed: mediaFeed,
      lastSyncedAt: json['last_synced_at'] != null ? DateTime.tryParse(json['last_synced_at']) : null,
    );

    // Merge any creator-selected featured URLs (stored in social_links) with DB or default feeds
    final hasCustomFeatured = social.entries.any(
      (e) => e.key.startsWith('featured_') && e.value.trim().isNotEmpty,
    );
    if (inf.mediaFeed.isEmpty || hasCustomFeatured) {
      return inf.copyWith(
        mediaFeed: SocialSyncService.buildMediaFeedForCreator(inf),
        lastSyncedAt: inf.lastSyncedAt ?? DateTime.now().subtract(const Duration(hours: 2)),
      );
    }
    return inf;
  }

  // -------------------------------------------------------------
  // BRAND CAMPAIGNS & QR CHECK-INS: campaigns + campaign_checkins
  // -------------------------------------------------------------
  static Future<List<BrandCampaign>> fetchCampaigns({String? brandEmail}) async {
    try {
      final filter = (brandEmail != null && brandEmail.trim().isNotEmpty)
          ? "&brand_email=eq.${Uri.encodeComponent(brandEmail.toLowerCase().trim())}"
          : "";
      final res = await http.get(
        Uri.parse("$url/rest/v1/campaigns?select=*&order=created_at.desc$filter"),
        headers: _headers,
      );
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        return data
            .map((e) => BrandCampaign.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<bool> upsertCampaign(BrandCampaign campaign) async {
    try {
      final res = await http.post(
        Uri.parse("$url/rest/v1/campaigns?on_conflict=id"),
        headers: {
          ..._headers,
          "Prefer": "return=representation,resolution=merge-duplicates",
        },
        body: jsonEncode(campaign.toSupabaseMap()),
      );
      return res.statusCode == 200 || res.statusCode == 201 || res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> recordCampaignCheckIn(CampaignCheckIn checkIn) async {
    try {
      final res = await http.post(
        Uri.parse("$url/rest/v1/campaign_checkins"),
        headers: _headers,
        body: jsonEncode(checkIn.toSupabaseMap()),
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> notifyCampaignSummary({
    required String event,
    required BrandCampaign campaign,
    required int campaignsHosted,
    required int successfulCampaigns,
    String? influencerEmail,
  }) async {
    try {
      final res = await http.post(
        Uri.parse("$url/functions/v1/notify-campaign-summary"),
        headers: _headers,
        body: jsonEncode({
          "event": event,
          "brand_email": campaign.brandEmail,
          "brand_name": campaign.brandName,
          "campaign_name": campaign.name,
          "event_type": campaign.eventType,
          "venue": campaign.venue,
          "qr_code_token": campaign.qrCodeToken,
          "influencer_name": campaign.influencerName,
          "influencer_phone": campaign.influencerPhone,
          "influencer_email": influencerEmail ?? "",
          "associated_phones": campaign.associatedPhones,
          "start_date": campaign.startDate.toIso8601String(),
          "end_date": campaign.endDate.toIso8601String(),
          "campaigns_hosted": campaignsHosted,
          "successful_campaigns": successfulCampaigns,
          "actual_checkins": campaign.actualCheckIns,
          "expected_guests": campaign.expectedGuests,
          "turnaround_ratio_percent": campaign.turnaroundRatioPercent,
        }),
      );
      final Map<String, dynamic> body =
          res.body.isNotEmpty ? (jsonDecode(res.body) as Map<String, dynamic>) : {};
      return {
        "ok": res.statusCode == 200 && body["status"] == "sent",
        "http_status": res.statusCode,
        ...body,
      };
    } catch (e) {
      return {"ok": false, "status": "network_error", "message": e.toString()};
    }
  }
}
