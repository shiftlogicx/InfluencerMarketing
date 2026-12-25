import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../services/supabase_service.dart';
import '../services/web_auth_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/pulse_logo.dart';

class AuthSsoDialog extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onCompleted;
  final String targetRole; // 'brand' or 'influencer' — dedicated sign-in per role

  const AuthSsoDialog({
    super.key,
    required this.appState,
    this.onCompleted,
    required this.targetRole,
  });

  static void showBrandSignIn(
    BuildContext context,
    AppState appState, {
    VoidCallback? onCompleted,
  }) {
    show(context, appState, targetRole: 'brand', onCompleted: onCompleted);
  }

  static void showCreatorSignIn(
    BuildContext context,
    AppState appState, {
    VoidCallback? onCompleted,
  }) {
    show(context, appState, targetRole: 'influencer', onCompleted: onCompleted);
  }

  static void show(
    BuildContext context,
    AppState appState, {
    VoidCallback? onCompleted,
    required String targetRole,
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
  String get _selectedRole => widget.targetRole;
  bool _isLoading = false;
  bool _showEmailForm = !kIsWeb;
  bool _isSignUpMode = false;
  String? _errorMessage;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleEmailAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    if (!email.contains('@') || password.length < 4) {
      setState(() {
        _errorMessage = "Enter a valid email address and password (min 4 characters).";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = _isSignUpMode
          ? await SupabaseService.signUpWithCredentials(
              email: email,
              password: password,
              name: name,
              role: _selectedRole,
            )
          : await SupabaseService.signInWithCredentials(
              email: email,
              password: password,
            );

      if (!mounted) return;
      if (result['success'] != true) {
        setState(() {
          _isLoading = false;
          _errorMessage = result['error']?.toString() ?? "Authentication failed.";
        });
        return;
      }

      final user = (result['user'] is Map) ? (result['user'] as Map) : const {};
      final userRole = user['role']?.toString() ?? _selectedRole;
      if (!_isSignUpMode && userRole != _selectedRole) {
        setState(() {
          _isLoading = false;
          _errorMessage = userRole == 'brand'
              ? "This email belongs to a Brand account. Please use Brand Sign In."
              : "This email belongs to a Creator account. Please use Creator Sign In.";
        });
        return;
      }

      await _completeAuthenticatedUser(
        email: email.toLowerCase(),
        displayName: user['name']?.toString() ?? (name.isNotEmpty ? name : email.split('@').first),
        photoUrl: "",
        allowRoleMismatchBlock: !_isSignUpMode,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Could not complete email sign-in. Check connection and try again.";
        });
      }
    }
  }

  Future<void> _handleGoogleSso() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await WebAuthBridge.triggerGoogleSignIn(preferredRole: _selectedRole);

      if (!mounted) return;

      if (res.isRedirecting) {
        setState(() {
          _errorMessage = res.errorMessage ?? "Redirecting to Google Sign-In...";
        });
        return;
      }

      if (!res.isSuccess || res.email.isEmpty) {
        setState(() {
          _isLoading = false;
          if (!kIsWeb) {
            _showEmailForm = true;
          }
          _errorMessage = res.errorMessage ?? "Google sign-in was cancelled. Please try again.";
        });
        return;
      }

      // Sync user account record (non-blocking if unreachable)
      try {
        await SupabaseService.syncGoogleUser(
          email: res.email,
          name: res.displayName,
          role: _selectedRole,
          photoUrl: res.photoUrl,
        ).timeout(const Duration(seconds: 10));
      } catch (_) {}

      await _completeAuthenticatedUser(
        email: res.email,
        displayName: res.displayName,
        photoUrl: res.photoUrl,
        allowRoleMismatchBlock: true,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Could not complete sign-in. Please try again.";
        });
      }
    }
  }

  Future<void> _completeAuthenticatedUser({
    required String email,
    required String displayName,
    required String photoUrl,
    required bool allowRoleMismatchBlock,
  }) async {
    try {
      if (_selectedRole == 'brand') {
        final existingBrand = await SupabaseService.fetchBrandByEmail(email);
        final existingCreator = existingBrand == null
            ? await SupabaseService.fetchInfluencerByEmail(email)
            : null;

        if (!mounted) return;

        if (allowRoleMismatchBlock && existingBrand == null && existingCreator != null) {
          WebAuthBridge.signOutGoogle();
          setState(() {
            _isLoading = false;
            _errorMessage =
                "This account is already registered as a Creator. Please use Creator Sign In.";
          });
          return;
        }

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
          email: email,
          name: displayName,
          role: 'brand',
          photoUrl: photoUrl,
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
        final existingCreator = await SupabaseService.fetchInfluencerByEmail(email);
        final existingBrand = existingCreator == null
            ? await SupabaseService.fetchBrandByEmail(email)
            : null;

        if (!mounted) return;

        if (allowRoleMismatchBlock && existingCreator == null && existingBrand != null) {
          WebAuthBridge.signOutGoogle();
          setState(() {
            _isLoading = false;
            _errorMessage =
                "This account is already registered as a Brand. Please use Brand Sign In.";
          });
          return;
        }

        widget.appState.signInWithGoogle(
          email: email,
          name: displayName,
          role: 'influencer',
          photoUrl: photoUrl,
          isOnboarded: existingCreator != null,
          existingInfluencer: existingCreator,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCompleted?.call();
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Could not complete sign-in. Please try again.";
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
        child: SingleChildScrollView(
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
              isBrand ? "Brand Sign In" : "Creator Sign In",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isBrand
                  ? "Sign in with your Brand Google account to discover verified creators and manage campaigns."
                  : "Sign in with your Creator Google account to manage your portfolio and brand inquiries.",
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF8E8E93), height: 1.45),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Dedicated portal badge (separate Brand vs Creator sign-in)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: accentColor.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isBrand ? Icons.business_center_outlined : Icons.stars,
                    size: 13,
                    color: accentColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isBrand ? "Dedicated Brand Account" : "Dedicated Creator Account",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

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

            const SizedBox(height: 12),
            TextButton(
              onPressed: _isLoading ? null : () => setState(() => _showEmailForm = !_showEmailForm),
              child: Text(
                _showEmailForm ? "Hide Email Sign In ↑" : "Use Email & Password instead →",
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white70),
              ),
            ),

            if (_showEmailForm) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF171720),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  children: [
                    if (_isSignUpMode) ...[
                      TextField(
                        controller: _nameController,
                        style: const TextStyle(fontSize: 13, color: Colors.white),
                        decoration: InputDecoration(
                          labelText: isBrand ? "Your Name / Brand" : "Creator Name",
                          isDense: true,
                          prefixIcon: const Icon(Icons.person_outline, size: 17),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(fontSize: 13, color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: "Email Address",
                        isDense: true,
                        prefixIcon: Icon(Icons.email_outlined, size: 17),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      style: const TextStyle(fontSize: 13, color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: "Password",
                        isDense: true,
                        prefixIcon: Icon(Icons.lock_outline, size: 17),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleEmailAuth,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: isBrand ? Colors.white : Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          _isSignUpMode ? "Create Account & Continue" : "Sign In with Email",
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _isLoading ? null : () => setState(() => _isSignUpMode = !_isSignUpMode),
                      child: Text(
                        _isSignUpMode ? "Already have an account? Sign In" : "New here? Create Account",
                        style: const TextStyle(fontSize: 11.5, color: Colors.white60),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.verified_user_outlined, size: 13, color: accentColor.withValues(alpha: 0.85)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isBrand ? "Brand account secured by Google" : "Creator account secured by Google",
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF636366)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      final nav = Navigator.of(context);
                      final parentContext = nav.context;
                      final otherRole = isBrand ? 'influencer' : 'brand';
                      nav.pop();
                      AuthSsoDialog.show(parentContext, widget.appState, targetRole: otherRole);
                    },
              child: Text(
                isBrand ? "Are you a Creator? Use Creator Sign In →" : "Are you a Brand? Use Brand Sign In →",
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isBrand ? AppTheme.appleGold : AppTheme.appleBlue,
                ),
              ),
            ),
          ],
        ),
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
