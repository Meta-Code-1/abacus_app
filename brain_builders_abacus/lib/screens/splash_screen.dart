import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'home_container.dart';
import 'admin/admin_dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkLoginStatus();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _checkLoginStatus() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoading) {
      _navigate(auth);
    } else {
      late Function() listener;
      listener = () {
        if (!auth.isLoading) {
          auth.removeListener(listener);
          _navigate(auth);
        }
      };
      auth.addListener(listener);
    }
  }

  void _navigate(AuthProvider auth) {
    Timer(const Duration(milliseconds: 2200), () {
      if (!mounted) return;
      if (auth.isAuthenticated) {
        if (auth.isAdmin) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => const AdminDashboardScreen()),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeContainer()),
          );
        }
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    });
  }

  /// Helper: renders an asset as a semi-transparent white ghost icon
  Widget _ghostIcon(String asset, double size) {
    return Opacity(
      opacity: 0.25,
      child: ColorFiltered(
        colorFilter: const ColorFilter.mode(
          Colors.white,
          BlendMode.srcATop,
        ),
        child: Image.asset(
          asset,
          width: size,
          height: size,
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    final double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFF0080FF),
        child: Stack(
          children: [
            // ─────────────────────────────────────────────────────
            // TOP LEFT — Pencil (10.png)
            // ─────────────────────────────────────────────────────
            Positioned(
              left: 14,
              top: screenHeight * 0.08,
              child: _ghostIcon('assets/images/10.png', 56),
            ),

            // ─────────────────────────────────────────────────────
            // TOP RIGHT — Rubik's Cube outline (5.png)
            // ─────────────────────────────────────────────────────
            Positioned(
              right: 12,
              top: screenHeight * 0.09,
              child: _ghostIcon('assets/images/5.png', 68),
            ),

            // ─────────────────────────────────────────────────────
            // MID LEFT — Trophy (6.png)
            // ─────────────────────────────────────────────────────
            Positioned(
              left: 8,
              top: screenHeight * 0.28,
              child: _ghostIcon('assets/images/6.png', 60),
            ),

            // ─────────────────────────────────────────────────────
            // MID LEFT LOWER — School girl waving (8.png)
            // ─────────────────────────────────────────────────────
            Positioned(
              left: 4,
              top: screenHeight * 0.41,
              child: _ghostIcon('assets/images/8.png', 76),
            ),

            // ─────────────────────────────────────────────────────
            // BOTTOM LEFT — Plus sign (12.png)
            // ─────────────────────────────────────────────────────
            Positioned(
              left: 14,
              top: screenHeight * 0.60,
              child: _ghostIcon('assets/images/12.png', 48),
            ),

            // ─────────────────────────────────────────────────────
            // MID RIGHT — Math formula 1+2=3 (9.png)
            // ─────────────────────────────────────────────────────
            Positioned(
              right: 8,
              top: screenHeight * 0.30,
              child: _ghostIcon('assets/images/9.png', 80),
            ),

            // ─────────────────────────────────────────────────────
            // MID RIGHT LOWER — ABC Blocks (13.png)
            // ─────────────────────────────────────────────────────
            Positioned(
              right: 10,
              top: screenHeight * 0.46,
              child: _ghostIcon('assets/images/13.png', 62),
            ),

            // ─────────────────────────────────────────────────────
            // CENTER — Large Graduation Cap (7.png)
            // ─────────────────────────────────────────────────────
            Positioned(
              left: screenWidth * 0.5 - 50,
              top: screenHeight * 0.54,
              child: _ghostIcon('assets/images/7.png', 100),
            ),

            // ─────────────────────────────────────────────────────
            // BOTTOM RIGHT — Boy writing/studying (11.png)
            // ─────────────────────────────────────────────────────
            Positioned(
              right: 6,
              top: screenHeight * 0.60,
              child: _ghostIcon('assets/images/11.png', 72),
            ),

            // ─────────────────────────────────────────────────────
            // WHITE CURVED HILL at bottom
            // ─────────────────────────────────────────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: screenHeight * 0.28,
              child: CustomPaint(
                painter: SplashBottomCurvePainter(),
              ),
            ),

            // ─────────────────────────────────────────────────────
            // ABACUS on the hill (abacus.png — full colour)
            // ─────────────────────────────────────────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Center(
                child: Image.asset(
                  'assets/images/abacus.png',
                  width: screenWidth * 0.72,
                  height: screenHeight * 0.28,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            // ─────────────────────────────────────────────────────
            // FOREGROUND CONTENT (animated fade + slide)
            // ─────────────────────────────────────────────────────
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: screenHeight * 0.06),

                      // ── Logo Row ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Circular logo with yellow border
                          Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFFCC00),
                                width: 3.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                              color: Colors.white,
                            ),
                            alignment: Alignment.center,
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/logo.png',
                                width: 62,
                                height: 62,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // "Brain Builders" + "—ABACUS" text block
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RichText(
                                text: const TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Brain ',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        fontFamily: 'Georgia',
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'Builders',
                                      style: TextStyle(
                                        color: Color(0xFFFF3D00),
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        fontFamily: 'Georgia',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 84,
                                    height: 2,
                                    color: Colors.black,
                                  ),
                                  const Text(
                                    '—ABACUS',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),

                      SizedBox(height: screenHeight * 0.045),

                      // ── BRAIN BUILDERS (large white) ──
                      const Text(
                        'BRAIN BUILDERS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                          shadows: [
                            Shadow(
                              color: Color(0x40000000),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),

                      // ── ABACUS (large yellow) ──
                      const Text(
                        'ABACUS',
                        style: TextStyle(
                          color: Color(0xFFFFCC00),
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3.0,
                          shadows: [
                            Shadow(
                              color: Color(0x40000000),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: screenHeight * 0.022),

                      // ── Tagline ──
                      const Text(
                        'Enhancing Skills\nEmpowering Futures',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// White curved hill painter
// ─────────────────────────────────────────────────────────────
class SplashBottomCurvePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, size.height * 0.35);
    path.quadraticBezierTo(
      size.width * 0.5,
      -size.height * 0.15,
      size.width,
      size.height * 0.35,
    );
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
