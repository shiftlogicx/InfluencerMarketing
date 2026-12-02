/// Represents a verified customer check-in at a brand campaign event.
class CampaignCheckIn {
  final String id;
  final String campaignId;
  final String scannedCode;
  final String guestLabel;
  final DateTime verifiedAt;

  const CampaignCheckIn({
    required this.id,
    required this.campaignId,
    required this.scannedCode,
    this.guestLabel = 'Event Guest',
    required this.verifiedAt,
  });

  factory CampaignCheckIn.fromJson(Map<String, dynamic> json) {
    return CampaignCheckIn(
      id: json['id']?.toString() ?? '',
      campaignId: json['campaign_id']?.toString() ?? '',
      scannedCode: json['scanned_code']?.toString() ?? '',
      guestLabel: json['guest_label']?.toString() ?? 'Event Guest',
      verifiedAt: json['verified_at'] != null
          ? (DateTime.tryParse(json['verified_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      'id': id,
      'campaign_id': campaignId,
      'scanned_code': scannedCode,
      'guest_label': guestLabel,
      'verified_at': verifiedAt.toUtc().toIso8601String(),
    };
  }
}

/// Represents a brand-hosted inauguration or promotional campaign linked to a creator.
class BrandCampaign {
  final String id;
  final String brandId;
  final String brandEmail;
  final String brandName;
  final String name;
  final String eventType;
  final String description;
  final String influencerId;
  final String influencerName;
  final String influencerPhone;
  final String influencerFollowers;
  final String associatedPhones;
  final String venue;
  final String qrCodeToken;
  final int expectedGuests;
  final int actualCheckIns;
  final DateTime startDate;
  final DateTime endDate;
  final String status; // 'upcoming' | 'active' | 'completed'
  final bool summaryMailSent;
  final bool creatorNotified;
  final String handoffNotes;
  final DateTime createdAt;

  const BrandCampaign({
    required this.id,
    required this.brandId,
    required this.brandEmail,
    required this.brandName,
    required this.name,
    required this.eventType,
    required this.description,
    required this.influencerId,
    required this.influencerName,
    required this.influencerPhone,
    this.influencerFollowers = '',
    required this.associatedPhones,
    required this.venue,
    required this.qrCodeToken,
    this.expectedGuests = 50,
    this.actualCheckIns = 0,
    required this.startDate,
    required this.endDate,
    this.status = 'active',
    this.summaryMailSent = false,
    this.creatorNotified = false,
    this.handoffNotes = '',
    required this.createdAt,
  });

  /// Effective lifecycle status combining explicit completion and schedule window.
  String effectiveStatus([DateTime? now]) {
    if (status == 'completed') return 'completed';
    final current = now ?? DateTime.now();
    if (current.isAfter(endDate)) return 'completed';
    if (current.isBefore(startDate)) return 'upcoming';
    return 'active';
  }

  bool get isCompleted => effectiveStatus() == 'completed';
  bool get isLiveNow => effectiveStatus() == 'active';
  bool get isUpcoming => effectiveStatus() == 'upcoming';

  /// Turnaround ratio (%) = actual guests verified / expected guests * 100.
  double get turnaroundRatioPercent {
    if (expectedGuests <= 0) return actualCheckIns > 0 ? 100.0 : 0.0;
    return (actualCheckIns / expectedGuests) * 100.0;
  }

  String get turnaroundRatioFormatted =>
      '${turnaroundRatioPercent.toStringAsFixed(1)}%';

  /// Campaign is counted as successful when at least one verified customer attended.
  bool get isSuccessful => actualCheckIns > 0;

  BrandCampaign copyWith({
    String? id,
    String? brandId,
    String? brandEmail,
    String? brandName,
    String? name,
    String? eventType,
    String? description,
    String? influencerId,
    String? influencerName,
    String? influencerPhone,
    String? influencerFollowers,
    String? associatedPhones,
    String? venue,
    String? qrCodeToken,
    int? expectedGuests,
    int? actualCheckIns,
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    bool? summaryMailSent,
    bool? creatorNotified,
    String? handoffNotes,
    DateTime? createdAt,
  }) {
    return BrandCampaign(
      id: id ?? this.id,
      brandId: brandId ?? this.brandId,
      brandEmail: brandEmail ?? this.brandEmail,
      brandName: brandName ?? this.brandName,
      name: name ?? this.name,
      eventType: eventType ?? this.eventType,
      description: description ?? this.description,
      influencerId: influencerId ?? this.influencerId,
      influencerName: influencerName ?? this.influencerName,
      influencerPhone: influencerPhone ?? this.influencerPhone,
      influencerFollowers: influencerFollowers ?? this.influencerFollowers,
      associatedPhones: associatedPhones ?? this.associatedPhones,
      venue: venue ?? this.venue,
      qrCodeToken: qrCodeToken ?? this.qrCodeToken,
      expectedGuests: expectedGuests ?? this.expectedGuests,
      actualCheckIns: actualCheckIns ?? this.actualCheckIns,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      summaryMailSent: summaryMailSent ?? this.summaryMailSent,
      creatorNotified: creatorNotified ?? this.creatorNotified,
      handoffNotes: handoffNotes ?? this.handoffNotes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory BrandCampaign.fromJson(Map<String, dynamic> json) {
    return BrandCampaign(
      id: json['id']?.toString() ?? '',
      brandId: json['brand_id']?.toString() ?? '',
      brandEmail: json['brand_email']?.toString() ?? '',
      brandName: json['brand_name']?.toString() ?? 'Brand Partner',
      name: json['name']?.toString() ?? 'Inauguration Campaign',
      eventType: json['event_type']?.toString() ?? 'Inauguration',
      description: json['description']?.toString() ?? '',
      influencerId: json['influencer_id']?.toString() ?? '',
      influencerName: json['influencer_name']?.toString() ?? 'Creator',
      influencerPhone: json['influencer_phone']?.toString() ?? '',
      influencerFollowers: json['influencer_followers']?.toString() ?? '',
      associatedPhones: json['associated_phones']?.toString() ?? '',
      venue: json['venue']?.toString() ?? '',
      qrCodeToken: json['qr_code_token']?.toString() ?? '',
      expectedGuests: int.tryParse(json['expected_guests']?.toString() ?? '50') ?? 50,
      actualCheckIns: int.tryParse(json['actual_checkins']?.toString() ?? '0') ?? 0,
      startDate: json['start_date'] != null
          ? (DateTime.tryParse(json['start_date'].toString())?.toLocal() ?? DateTime.now())
          : DateTime.now(),
      endDate: json['end_date'] != null
          ? (DateTime.tryParse(json['end_date'].toString())?.toLocal() ??
              DateTime.now().add(const Duration(days: 2)))
          : DateTime.now().add(const Duration(days: 2)),
      status: json['status']?.toString() ?? 'active',
      summaryMailSent: json['summary_mail_sent'] == true,
      creatorNotified: json['creator_notified'] == true,
      handoffNotes: json['handoff_notes']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString())?.toLocal() ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      'id': id,
      'brand_id': brandId,
      'brand_email': brandEmail,
      'brand_name': brandName,
      'name': name,
      'event_type': eventType,
      'description': description,
      'influencer_id': influencerId,
      'influencer_name': influencerName,
      'influencer_phone': influencerPhone,
      'influencer_followers': influencerFollowers,
      'associated_phones': associatedPhones,
      'venue': venue,
      'qr_code_token': qrCodeToken,
      'expected_guests': expectedGuests,
      'actual_checkins': actualCheckIns,
      'start_date': startDate.toUtc().toIso8601String(),
      'end_date': endDate.toUtc().toIso8601String(),
      'status': status,
      'summary_mail_sent': summaryMailSent,
      'creator_notified': creatorNotified,
      'handoff_notes': handoffNotes,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}

/// Result returned when verifying a guest QR code against a campaign.
class QrVerificationResult {
  final bool isValid;
  final String message;
  final BrandCampaign? campaign;
  final CampaignCheckIn? checkIn;

  const QrVerificationResult({
    required this.isValid,
    required this.message,
    this.campaign,
    this.checkIn,
  });
}
