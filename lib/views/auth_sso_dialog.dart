import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../services/supabase_service.dart';
import '../services/web_auth_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/pulse_logo.dart';

class AuthSsoDialog extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onCompleted;
  final String? targetRole;

  const AuthSsoDialog({
    super.key,
    required this.appState,
    this.onCompleted,
    this.targetRole,
  });

  static void show(
    BuildContext context,
    AppState appState, {
    VoidCallback? onCompleted,
    String? targetRole,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AuthSsoDialog(
        appState: appState,
        onCompleted: onCompleted,
        targetRole: targetRole,
      ),
    );
  }

  @override
  State<AuthSsoDialog> createState() => _AuthSsoDialogState();
}

class _AuthSsoDialogState extends State<AuthSsoDialog> {
  late String _selectedRole;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.targetRole ?? widget.appState.currentRole;
  }

  Future<void> _handleGoogleSso() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await WebAuthBridge.triggerGoogleSignIn();

      if (!mounted) return;

      if (!res.isSuccess || res.email.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = res.errorMessage ?? "Google SSO sign-in was cancelled. Please try again.";
        });
        return;
      }

      // Sync user identity in Supabase app_credentials
      await SupabaseService.syncGoogleUser(
        email: res.email,
        name: res.displayName,
        role: _selectedRole,
        photoUrl: res.photoUrl,
      );

      if (_selectedRole == 'brand') {
        final existingBrand = await SupabaseService.fetchBrandByEmail(res.email);

        if (!mounted) return;

        final String dbCompany = (existingBrand?['company_name'] ?? '').toString().trim();
        final String dbContact = (existingBrand?['contact_person'] ?? '').toString().trim();
        final String dbPhone = (existingBrand?['phone'] ?? '').toString().trim();
        final String dbCityRaw = (existingBrand?['city'] ?? '').toString().trim();
        final String dbIndustry = (existingBrand?['industry'] ?? '').toString().trim();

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

        final bool hasAllMandatoryFields = dbCompany.isNotEmpty &&
            dbCompany != 'Brand Enterprise' &&
            dbContact.isNotEmpty &&
            dbPhone.isNotEmpty &&
            parsedAddress.isNotEmpty;

        final bool isAlreadyOnboarded = existingBrand != null &&
            existingBrand['is_onboarded'] == true &&
            hasAllMandatoryFields;

        widget.appState.signInWithGoogle(
          email: res.email,
          name: res.displayName,
          role: 'brand',
          photoUrl: res.photoUrl,
          isOnboarded: isAlreadyOnboarded,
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

        if (!mounted) return;

        widget.appState.signInWithGoogle(
          email: res.email,
          name: res.displayName,
          role: 'influencer',
          photoUrl: res.photoUrl,
          isOnboarded: existingCreator != null,
          existingInfluencer: existingCreator,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCompleted?.call();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Authentication failed: $e";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBrand = _selectedRole == 'brand';
    final accentColor = isBrand ? AppTheme.appleBlue : AppTheme.appleGold;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: const Color(0xFF111116),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.45),
            width: 1.2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black87,
              blurRadius: 40,
              spreadRadius: 8,
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: InkWell(
                onTap: _isLoading ? null : () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(20),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close, size: 18, color: Color(0xFF8E8E93)),
                ),
              ),
            ),

            PulseLogoMark(size: 44, isBrand: isBrand),
            const SizedBox(height: 14),

            Text(
              widget.targetRole == null
                  ? "Sign In to Influencer Pulse"
                  : (isBrand ? "Brand Sign In via Google SSO" : "Creator Sign In via Google SSO"),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isBrand
                  ? "Continue securely with your Google account to discover verified creators and manage campaigns."
                  : "Continue securely with your Google account to manage your creator portfolio & inbound brand leads.",
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF8E8E93), height: 1.45),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            // Role Switcher (only shown if direct SSO login without pre-selected role)
            if (widget.targetRole == null) ...[
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C24),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _isLoading ? null : () => setState(() => _selectedRole = 'brand'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: isBrand ? AppTheme.surfaceElevated : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              "I'm a Brand",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isBrand ? FontWeight.w700 : FontWeight.w500,
                                color: isBrand ? AppTheme.appleBlue : const Color(0xFF8E8E93),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: _isLoading ? null : () => setState(() => _selectedRole = 'influencer'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: !isBrand ? AppTheme.surfaceElevated : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              "I'm a Creator",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: !isBrand ? FontWeight.w700 : FontWeight.w500,
                                color: !isBrand ? AppTheme.appleGold : const Color(0xFF8E8E93),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (_errorMessage != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.appleRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.appleRed.withValues(alpha: 0.4)),
                ),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Google SSO Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleGoogleSso,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF111116),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF111116)),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const _GoogleGIcon(size: 18),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              isBrand ? "Continue with Google as Brand" : "Continue with Google as Creator",
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.verified_user_outlined, size: 13, color: accentColor.withValues(alpha: 0.85)),
                const SizedBox(width: 6),
                const Text(
                  "Secured by Google Single Sign-On",
                  style: TextStyle(fontSize: 11, color: Color(0xFF636366)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleGIcon extends StatelessWidget {
  final double size;

  const _GoogleGIcon({this.size = 18});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleGPainter(),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final radius = w * 0.42;
    final stroke = w * 0.18;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.85, false, paint);
    // Yellow left arc
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.38, false, paint);
    // Green bottom arc
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.63, false, paint);
    // Blue right arc
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.05, 0.82, false, paint);

    // Blue crossbar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(w * 0.52, h * 0.5),
      Offset(w * 0.88, h * 0.5),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
