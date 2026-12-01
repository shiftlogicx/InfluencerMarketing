import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/pulse_logo.dart';

class BrandOnboardingModal extends StatelessWidget {
  final AppState appState;
  final VoidCallback onCompleted;

  const BrandOnboardingModal({
    super.key,
    required this.appState,
    required this.onCompleted,
  });

  static void show(BuildContext context, AppState appState, {required VoidCallback onCompleted}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 740),
          child: SingleChildScrollView(
            child: BrandOnboardingForm(
              appState: appState,
              onCompleted: () {
                Navigator.of(ctx).pop();
                onCompleted();
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BrandOnboardingForm(appState: appState, onCompleted: onCompleted);
  }
}

class BrandOnboardingForm extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onCompleted;

  const BrandOnboardingForm({
    super.key,
    required this.appState,
    this.onCompleted,
  });

  @override
  State<BrandOnboardingForm> createState() => _BrandOnboardingFormState();
}

class _BrandOnboardingFormState extends State<BrandOnboardingForm> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _businessNameController;
  late TextEditingController _addressController;
  late TextEditingController _ownerNameController;
  late TextEditingController _mobileController;
  late TextEditingController _emailController;
  late String _selectedIndustry;
  late String _selectedCity;

  final List<String> _industries = const [
    "Food & Beverage / Hospitality",
    "Fashion, Apparel & Lifestyle",
    "Tech, Gadgets & Electronics",
    "Health, Fitness & Nutrition",
    "Beauty & Personal Care",
    "Travel & Hospitality",
    "Marketing / Creative Agency",
    "Retail & Local Business",
  ];

  final List<String> _cities = const [
    "Pune",
    "Mumbai",
    "Bengaluru",
    "Delhi NCR",
  ];

  @override
  void initState() {
    super.initState();
    final state = widget.appState;
    final user = state.brandUser;

    final initialCompany = (user.companyName.isNotEmpty && user.companyName != "Brand Enterprise")
        ? user.companyName
        : "";
    final initialAddress = user.address.isNotEmpty ? user.address : "";
    final initialOwner = user.name.isNotEmpty && user.name != "Brand Partner"
        ? user.name
        : (state.userName != "Brand Partner" ? state.userName : "");
    final initialPhone = user.phone.isNotEmpty
        ? user.phone
        : (state.userPhone.isNotEmpty ? state.userPhone : "");
    final initialEmail = user.contactEmail.isNotEmpty
        ? user.contactEmail
        : (state.userEmail.isNotEmpty && state.userEmail != "guest@gmail.com" ? state.userEmail : "");

    _businessNameController = TextEditingController(text: initialCompany);
    _addressController = TextEditingController(text: initialAddress);
    _ownerNameController = TextEditingController(text: initialOwner);
    _mobileController = TextEditingController(text: initialPhone);
    _emailController = TextEditingController(text: initialEmail);

    _selectedIndustry = _industries.contains(user.industry) ? user.industry : _industries[0];
    _selectedCity = _cities.contains(state.selectedCity) ? state.selectedCity : "Pune";
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _addressController.dispose();
    _ownerNameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _submitOnboarding() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    widget.appState.completeBrandOnboarding(
      companyName: _businessNameController.text.trim(),
      address: _addressController.text.trim(),
      contactPerson: _ownerNameController.text.trim(),
      phone: _mobileController.text.trim(),
      contactEmail: _emailController.text.trim(),
      industry: _selectedIndustry,
      city: _selectedCity,
    );

    widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;

    return Container(
      constraints: const BoxConstraints(maxWidth: 580),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xFF13131A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.appleBlue.withValues(alpha: 0.4), width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: Colors.black87,
            blurRadius: 40,
            spreadRadius: 8,
          )
        ],
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const PulseLogoMark(size: 40, isBrand: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Complete Your Brand Profile",
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        state.userEmail.isNotEmpty
                            ? "Signed in via Google SSO (${state.userEmail}). Please complete these mandatory details to continue."
                            : "Please complete these mandatory business details to discover regional creators.",
                        style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93), height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Divider(color: AppTheme.borderSubtle, height: 1),
            const SizedBox(height: 18),

            // GPS Location Banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1B1B26),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.appleBlue.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.my_location, color: AppTheme.appleBlue, size: 16),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Location Detected: ${state.detectedCity} (${state.coordinatesText})",
                      style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 1. Name of the Business (Mandatory)
            TextFormField(
              controller: _businessNameController,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: const InputDecoration(
                labelText: "Name of the Business *",
                hintText: "e.g. Blue Tokai Coffee Roasters",
                prefixIcon: Icon(Icons.business_outlined, size: 18),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return "Business name is mandatory";
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // 2. Address (Mandatory)
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              minLines: 1,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: const InputDecoration(
                labelText: "Business Address *",
                hintText: "e.g. Lane 7, Koregaon Park, Near German Bakery",
                prefixIcon: Icon(Icons.place_outlined, size: 18),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return "Business address is mandatory";
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // 3. Their Own Name (Mandatory)
            TextFormField(
              controller: _ownerNameController,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: const InputDecoration(
                labelText: "Your Full Name *",
                hintText: "e.g. Vikram Sharma",
                prefixIcon: Icon(Icons.person_outline, size: 18),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return "Your full name is mandatory";
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // 4. Mobile Number (Mandatory)
            TextFormField(
              controller: _mobileController,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                LengthLimitingTextInputFormatter(16),
              ],
              decoration: const InputDecoration(
                labelText: "Mobile Number *",
                hintText: "e.g. +91 98220 81132",
                prefixIcon: Icon(Icons.phone_android, size: 18),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return "Mobile number is mandatory";
                }
                final digits = v.replaceAll(RegExp(r'\D'), '');
                if (digits.length < 10) {
                  return "Please enter a valid 10-digit mobile number";
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // 5. Email ID (Optional)
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: const InputDecoration(
                labelText: "Email ID (Optional)",
                hintText: "e.g. campaigns@yourbrand.com (Optional)",
                prefixIcon: Icon(Icons.email_outlined, size: 18),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return null; // Optional
                }
                final clean = v.trim();
                if (!clean.contains('@') || !clean.contains('.')) {
                  return "Please enter a valid email ID or leave blank";
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Industry & Primary City row
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedIndustry,
                    isExpanded: true,
                    dropdownColor: const Color(0xFF1D1D28),
                    style: const TextStyle(color: Colors.white, fontSize: 12.5),
                    decoration: const InputDecoration(
                      labelText: "Brand Industry",
                      prefixIcon: Icon(Icons.category_outlined, size: 18),
                    ),
                    items: _industries.map((ind) {
                      return DropdownMenuItem(value: ind, child: Text(ind, overflow: TextOverflow.ellipsis));
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedIndustry = v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedCity,
                    isExpanded: true,
                    dropdownColor: const Color(0xFF1D1D28),
                    style: const TextStyle(color: Colors.white, fontSize: 12.5),
                    decoration: const InputDecoration(
                      labelText: "Primary City",
                      prefixIcon: Icon(Icons.location_city, size: 18),
                    ),
                    items: _cities.map((c) {
                      return DropdownMenuItem(value: c, child: Text(c));
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCity = v);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _submitOnboarding,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.appleBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text(
                  "Save & Continue to Creator Feed",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
