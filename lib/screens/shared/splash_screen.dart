import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinish;

  const SplashScreen({
    super.key,
    required this.onFinish,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  Timer? _autoProceedTimer;
  bool _finished = false;

  static const String _warehouseImage =
      'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d'
      '?auto=format&fit=crop&w=1200&q=90';

  @override
  void initState() {
    super.initState();

    // BRANDING ANIMATION
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.85,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward();

    // AUTOMATIC NAVIGATION AFTER 2.4 SECONDS
    _autoProceedTimer = Timer(
      const Duration(milliseconds: 2400),
      _finish,
    );
  }

  @override
  void dispose() {
    _autoProceedTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // ==========================================
  // FINISH SPLASH SCREEN
  // ==========================================

  void _finish() {
    if (_finished || !mounted) return;

    _finished = true;
    _autoProceedTimer?.cancel();

    widget.onFinish();
  }

  void _skip() {
    _finish();
  }

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF102D46),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenHeight = constraints.maxHeight;
          final safeHeight =
              screenHeight - MediaQuery.paddingOf(context).vertical;
          final showLoading =
              safeHeight > 360 + MediaQuery.textScalerOf(context).scale(24);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _skip,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // ==================================
                // FULL SCREEN WAREHOUSE BACKGROUND
                // ==================================

                Positioned.fill(
                  child: Image.network(
                    _warehouseImage,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFF14465A),
                              Color(0xFF006D69),
                              Color(0xFF102D46),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.warehouse_rounded,
                            color: Color(0xFF65D8F0),
                            size: 115,
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // ==================================
                // BLUE DARK GRADIENT OVERLAY
                // ==================================

                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF102D46).withValues(alpha: 0.12),
                          const Color(0xFF006D69).withValues(alpha: 0.25),
                          const Color(0xFF10405B).withValues(alpha: 0.72),
                          const Color(0xFF102D46).withValues(alpha: 0.98),
                        ],
                        stops: const [
                          0.0,
                          0.28,
                          0.60,
                          1.0,
                        ],
                      ),
                    ),
                  ),
                ),

                // ==================================
                // LIGHT SKY GLOW
                // ==================================

                Positioned(
                  top: screenHeight * 0.10,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Container(
                      height: 180,
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF64DED0).withValues(alpha: 0.15),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // ==================================
                // BOTTOM BLUE WAVES
                // ==================================

                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 190,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _SplashWavePainter(),
                    ),
                  ),
                ),

                // ==================================
                // TOP STATUS AREA AND BACK ICON
                // ==================================

                SafeArea(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 18,
                        top: 7,
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white.withValues(alpha: 0.75),
                        size: 19,
                      ),
                    ),
                  ),
                ),

                // ==================================
                // CENTER BRANDING
                // ==================================

                SafeArea(
                  minimum: const EdgeInsets.symmetric(horizontal: 20),
                  child: Padding(
                    padding:
                        EdgeInsets.only(bottom: showLoading ? 96 : 0, top: 32),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return FadeTransition(
                            opacity: _fadeAnimation,
                            child: ScaleTransition(
                              scale: _scaleAnimation,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 12),

                                  // STOCKLINK LOGO
                                  _buildLogo(),

                                  const SizedBox(height: 9),

                                  // BRAND NAME
                                  _buildBrandName(),

                                  const SizedBox(height: 5),

                                  // APP DESCRIPTION
                                  const Text(
                                    'B2B Wholesale Marketplace',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                if (showLoading)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: MediaQuery.of(context).padding.bottom + 28,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 27,
                            width: 27,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF1BB7A9),
                              ),
                            ),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Loading...',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // STOCKLINK LOGO
  // ==========================================

  Widget _buildLogo() => const StockLinkIconTile(size: 88, iconSize: 66);

  // ==========================================
  // STOCKLINK BRAND NAME
  // ==========================================

  Widget _buildBrandName() {
    return RichText(
      textAlign: TextAlign.center,
      text: const TextSpan(
        children: [
          TextSpan(
            text: 'Stock',
            style: TextStyle(
              color: Colors.white,
              fontSize: 35,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
            ),
          ),
          TextSpan(
            text: 'Link',
            style: TextStyle(
              color: Color(0xFF29C9B5),
              fontSize: 35,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ==============================================
// CUSTOM BLUE WAVE PAINTER
// ==============================================

class _SplashWavePainter extends CustomPainter {
  const _SplashWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // FIRST WAVE
    final firstWave = Path()
      ..moveTo(0, size.height * 0.42)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.15,
        size.width * 0.37,
        size.height * 0.35,
        size.width * 0.57,
        size.height * 0.40,
      )
      ..cubicTo(
        size.width * 0.77,
        size.height * 0.48,
        size.width * 0.89,
        size.height * 0.18,
        size.width,
        size.height * 0.28,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      firstWave,
      Paint()
        ..color = const Color(0xFF00766F).withValues(alpha: 0.65)
        ..style = PaintingStyle.fill,
    );

    // SECOND WAVE
    final secondWave = Path()
      ..moveTo(0, size.height * 0.62)
      ..cubicTo(
        size.width * 0.20,
        size.height * 0.35,
        size.width * 0.42,
        size.height * 0.56,
        size.width * 0.62,
        size.height * 0.61,
      )
      ..cubicTo(
        size.width * 0.81,
        size.height * 0.67,
        size.width * 0.90,
        size.height * 0.35,
        size.width,
        size.height * 0.43,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      secondWave,
      Paint()
        ..color = const Color(0xFF0F9488).withValues(alpha: 0.72)
        ..style = PaintingStyle.fill,
    );

    // THIRD WAVE
    final thirdWave = Path()
      ..moveTo(0, size.height * 0.78)
      ..cubicTo(
        size.width * 0.23,
        size.height * 0.60,
        size.width * 0.40,
        size.height * 0.76,
        size.width * 0.62,
        size.height * 0.78,
      )
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.82,
        size.width * 0.91,
        size.height * 0.61,
        size.width,
        size.height * 0.65,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      thirdWave,
      Paint()
        ..color = const Color(0xFF006D69)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _SplashWavePainter oldDelegate) {
    return false;
  }
}
