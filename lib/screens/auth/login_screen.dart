import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:provider/provider.dart';

import '../../theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/session_provider.dart';
import '../../services/session_storage_service.dart';

class LoginScreen extends StatefulWidget {
  final Function(UserRole)? onLoginSuccess;
  final VoidCallback? onNavigateToRegister;
  final VoidCallback? onNavigateToForgotPassword;
  final VoidCallback? onPendingApproval;

  const LoginScreen({
    super.key,
    this.onLoginSuccess,
    this.onNavigateToRegister,
    this.onNavigateToForgotPassword,
    this.onPendingApproval,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _busy = false;
  bool _obscurePassword = true;
  bool _rememberMe = true;
  String? _errorMessage;

  static const Color _background = AppTheme.background;
  static const Color _fieldBorder = AppTheme.border;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final sessionStorage = SessionStorageService();
    final remember = await sessionStorage.isRememberMeEnabled();
    final email = await sessionStorage.getSavedEmail();

    if (mounted) {
      setState(() {
        _rememberMe = remember;
        if (email != null && email.isNotEmpty) {
          _emailController.text = email;
        }
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ==========================================
  // EMAIL AND PASSWORD LOGIN
  // ==========================================

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter both email and password.';
      });
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      setState(() {
        _errorMessage = 'Please enter a valid email address.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      final session = context.read<SessionProvider>();

      await session.signIn(email, password);

      // Save persistent login details & session
      await SessionStorageService().saveLoginSession(
        email: email,
        rememberMe: _rememberMe,
        role: session.profile?.role,
      );

      if (!mounted) return;

      final profile = session.profile;

      if (profile != null) {
        // CHECK ACCOUNT APPROVAL
        if (profile.role.toLowerCase() != 'admin' &&
            profile.approvalStatus.toLowerCase() == 'pending') {
          if (widget.onPendingApproval != null) {
            widget.onPendingApproval!();
          } else {
            setState(() {
              _errorMessage = 'Your account is pending administrator approval.';
            });
          }
          return;
        }

        // CHECK REJECTED ACCOUNT
        if (profile.role.toLowerCase() != 'admin' &&
            profile.approvalStatus.toLowerCase() == 'rejected') {
          setState(() {
            _errorMessage =
                'Your account registration was rejected by administration.';
          });
          return;
        }

        // CHECK BANNED / SUSPENDED ACCOUNT
        if (profile.role.toLowerCase() != 'admin' &&
            (profile.approvalStatus.toLowerCase() == 'banned' ||
                profile.approvalStatus.toLowerCase() == 'blocked')) {
          setState(() {
            _errorMessage =
                'Your business account is suspended due to policy violations / excess demerit points (${profile.demeritPoints}/5). Please contact StockLink Support.';
          });
          return;
        }

        // ROLE-BASED NAVIGATION
        final role = switch (profile.role.toLowerCase()) {
          'wholesaler' => UserRole.wholesaler,
          'company' => UserRole.company,
          'transporter' => UserRole.transporter,
          'admin' => UserRole.admin,
          _ => UserRole.shopkeeper,
        };

        widget.onLoginSuccess?.call(role);
      } else {
        widget.onLoginSuccess?.call(UserRole.shopkeeper);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _parseFirebaseError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  // ==========================================
  // FIREBASE ERROR HANDLING
  // ==========================================

  String _parseFirebaseError(Object e) {
    final text = e.toString().toLowerCase();

    if (text.contains('invalid-credential') ||
        text.contains('wrong-password') ||
        text.contains('user-not-found')) {
      return 'Invalid email or password. Please check your credentials.';
    }

    if (text.contains('invalid-email')) {
      return 'The email address is invalid.';
    }

    if (text.contains('user-disabled')) {
      return 'This account has been disabled. Please contact support.';
    }

    if (text.contains('too-many-requests')) {
      return 'Too many failed login attempts. Please try again later.';
    }

    if (text.contains('network-request-failed')) {
      return 'Network error. Please check your internet connection.';
    }

    return e
        .toString()
        .replaceAll('Exception: ', '')
        .replaceAll('FirebaseException: ', '');
  }

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 580;
          final inset = (constraints.maxWidth * 0.06).clamp(14.0, 25.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              // WAVE FOOTER
              if (!compact)
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 115,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _LoginWavePainter(),
                    ),
                  ),
                ),

              // LOGIN CONTENT
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding:
                          EdgeInsets.symmetric(horizontal: inset, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // BACK BUTTON
                          if (Navigator.canPop(context))
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Color(0xFF8A9BB7),
                                  size: 19,
                                ),
                              ),
                            )
                          else
                            SizedBox(height: compact ? 4 : 35),

                          const SizedBox(height: 8),

                          // STOCKLINK BRANDING
                          _buildBranding(),

                          SizedBox(height: compact ? 14 : 27),

                          // EMAIL FIELD
                          _buildEmailField(),

                          const SizedBox(height: 13),

                          // PASSWORD FIELD
                          _buildPasswordField(),

                          const SizedBox(height: 5),

                          // REMEMBER ME AND FORGOT PASSWORD
                          OverflowBar(
                            alignment: MainAxisAlignment.spaceBetween,
                            spacing: 8,
                            overflowSpacing: 6,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _rememberMe = !_rememberMe;
                                  });
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: Checkbox(
                                        value: _rememberMe,
                                        activeColor: AppTheme.blue,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        onChanged: (val) {
                                          setState(() {
                                            _rememberMe = val ?? true;
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Flexible(
                                        child: Text(
                                      'Remember Me',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    )),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: widget.onNavigateToForgotPassword,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppTheme.blue,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 7,
                                  ),
                                ),
                                child: const Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // ERROR MESSAGE
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 7),
                            _buildErrorBanner(),
                            const SizedBox(height: 12),
                          ],

                          const SizedBox(height: 7),

                          // SIGN IN BUTTON
                          _buildSignInButton(),

                          const SizedBox(height: 20),

                          // REGISTER LINK
                          _buildRegisterLink(),

                          SizedBox(height: compact ? 24 : 112),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ==========================================
  // STOCKLINK LOGO AND BRANDING
  // ==========================================

  Widget _buildBranding() {
    return const Column(
      children: [
        StockLinkIconTile(size: 76, iconSize: 57),
        SizedBox(height: 9),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: 'Stock'),
            TextSpan(text: 'Link', style: TextStyle(color: AppTheme.teal)),
          ]),
          style: TextStyle(
            fontSize: 29,
            fontWeight: FontWeight.w900,
            color: AppTheme.navy,
            letterSpacing: -1.2,
          ),
        ),
        SizedBox(height: 1),

        // WELCOME TEXT
        Text(
          'Sign in to your business account',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppTheme.navy,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // EMAIL INPUT FIELD
  // ==========================================

  Widget _buildEmailField() {
    return Container(
      decoration: _fieldDecoration(),
      child: TextField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autocorrect: false,
        onChanged: (_) {
          if (_errorMessage != null) {
            setState(() => _errorMessage = null);
          }
        },
        onSubmitted: (_) {
          FocusScope.of(context).nextFocus();
        },
        decoration: _inputDecoration(
          hint: 'Email Address',
          icon: Icons.mail_outline_rounded,
        ),
      ),
    );
  }

  // ==========================================
  // PASSWORD INPUT FIELD
  // ==========================================

  Widget _buildPasswordField() {
    return Container(
      decoration: _fieldDecoration(),
      child: TextField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        textInputAction: TextInputAction.done,
        onChanged: (_) {
          if (_errorMessage != null) {
            setState(() => _errorMessage = null);
          }
        },
        onSubmitted: (_) {
          if (!_busy) _submit();
        },
        decoration: _inputDecoration(
          hint: 'Password',
          icon: Icons.lock_outline_rounded,
          suffix: IconButton(
            onPressed: () {
              setState(() {
                _obscurePassword = !_obscurePassword;
              });
            },
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: const Color(0xFF63758F),
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // COMMON INPUT DECORATION
  // ==========================================

  BoxDecoration _fieldDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(
        color: _fieldBorder,
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: AppTheme.navy.withValues(alpha: 0.035),
          blurRadius: 9,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF687991),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(
        icon,
        color: const Color(0xFF526781),
        size: 20,
      ),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 17,
      ),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
    );
  }

  // ==========================================
  // ERROR BANNER
  // ==========================================

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFCA5A5),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _errorMessage ?? '',
              style: const TextStyle(
                color: Color(0xFFB91C1C),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SIGN IN BUTTON
  // ==========================================

  Widget _buildSignInButton() {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 51),
      child: ElevatedButton(
        onPressed: _busy ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.blue,
          disabledBackgroundColor: AppTheme.blue.withValues(alpha: 0.6),
          foregroundColor: Colors.white,
          elevation: 3,
          shadowColor: AppTheme.blue.withValues(alpha: 0.25),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: _busy
            ? const SizedBox(
                height: 23,
                width: 23,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : const Text(
                'Sign In',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  // ==========================================
  // REGISTER LINK
  // ==========================================

  Widget _buildRegisterLink() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          "Don't have an account? ",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF526781),
            fontWeight: FontWeight.w500,
          ),
        ),
        GestureDetector(
          onTap: widget.onNavigateToRegister,
          child: const Text(
            'Register',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: AppTheme.blue,
            ),
          ),
        ),
      ],
    );
  }
}

// ==============================================
// BLUE WAVE FOOTER PAINTER
// ==============================================

class _LoginWavePainter extends CustomPainter {
  const _LoginWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final firstWave = Path()
      ..moveTo(0, size.height * 0.60)
      ..cubicTo(
        size.width * 0.20,
        size.height * 0.25,
        size.width * 0.35,
        size.height * 0.35,
        size.width * 0.55,
        size.height * 0.55,
      )
      ..cubicTo(
        size.width * 0.76,
        size.height * 0.77,
        size.width * 0.88,
        size.height * 0.20,
        size.width,
        size.height * 0.25,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final firstPaint = Paint()
      ..color = AppTheme.surfaceElevated
      ..style = PaintingStyle.fill;

    canvas.drawPath(firstWave, firstPaint);

    final secondWave = Path()
      ..moveTo(0, size.height * 0.76)
      ..cubicTo(
        size.width * 0.24,
        size.height * 0.48,
        size.width * 0.40,
        size.height * 0.70,
        size.width * 0.60,
        size.height * 0.72,
      )
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.75,
        size.width * 0.88,
        size.height * 0.35,
        size.width,
        size.height * 0.43,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final secondPaint = Paint()
      ..color = AppTheme.teal
      ..style = PaintingStyle.fill;

    canvas.drawPath(secondWave, secondPaint);

    final thirdWave = Path()
      ..moveTo(0, size.height * 0.91)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.72,
        size.width * 0.42,
        size.height * 0.85,
        size.width * 0.62,
        size.height * 0.88,
      )
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.92,
        size.width * 0.91,
        size.height * 0.65,
        size.width,
        size.height * 0.69,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final thirdPaint = Paint()
      ..color = AppTheme.navy
      ..style = PaintingStyle.fill;

    canvas.drawPath(thirdWave, thirdPaint);
  }

  @override
  bool shouldRepaint(covariant _LoginWavePainter oldDelegate) {
    return false;
  }
}
