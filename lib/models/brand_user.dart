class BrandUser {
  final String id;
  final String email;
  final String contactEmail;
  final String name;
  final String companyName;
  final String address;
  final String city;
  final String area;
  final String phone;
  final String industry;
  final bool subscriptionStatus;
  final DateTime? subscriptionExpiry;

  const BrandUser({
    required this.id,
    required this.email,
    this.contactEmail = "",
    required this.name,
    required this.companyName,
    this.address = "",
    required this.city,
    this.area = "",
    this.phone = "",
    this.industry = "Food & Beverage / Hospitality",
    this.subscriptionStatus = false,
    this.subscriptionExpiry,
  });

  bool get isSubscribed => subscriptionStatus && (subscriptionExpiry == null || subscriptionExpiry!.isAfter(DateTime.now()));

  BrandUser copyWith({
    String? id,
    String? email,
    String? contactEmail,
    String? name,
    String? companyName,
    String? address,
    String? city,
    String? area,
    String? phone,
    String? industry,
    bool? subscriptionStatus,
    DateTime? subscriptionExpiry,
  }) {
    return BrandUser(
      id: id ?? this.id,
      email: email ?? this.email,
      contactEmail: contactEmail ?? this.contactEmail,
      name: name ?? this.name,
      companyName: companyName ?? this.companyName,
      address: address ?? this.address,
      city: city ?? this.city,
      area: area ?? this.area,
      phone: phone ?? this.phone,
      industry: industry ?? this.industry,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      subscriptionExpiry: subscriptionExpiry ?? this.subscriptionExpiry,
    );
  }

  Map<String, dynamic> toSupabaseMap() {
    final locationValue = address.trim().isNotEmpty ? "${address.trim()} • $city" : city;
    return {
      if (id.length >= 36 && id != "b1000000-0000-0000-0000-000000000001") 'id': id,
      'email': email,
      'company_name': companyName,
      'city': locationValue,
      'phone': phone,
      'contact_person': name,
      'industry': industry,
      'subscription_status': subscriptionStatus,
      'subscription_expiry': subscriptionExpiry?.toIso8601String(),
    };
  }
}
