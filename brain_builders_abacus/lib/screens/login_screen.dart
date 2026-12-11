import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/google_auth_section.dart';
import 'signup_screen.dart';
import 'home_container.dart';
import 'admin/admin_dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.login(
      _emailController.text.trim(),
      _passwordController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      if (auth.isAdmin) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AdminDashboardScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeContainer()),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Authentication failed'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: const Color(0xFF007AFF),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SizedBox(
            height: constraints.maxHeight,
            width: constraints.maxWidth,
            child: Stack(
                  children: [
                    // Background Decorative Sketches (Doodles)
                    Positioned(
                      left: 20,
                      top: 60,
                      child: CustomPaint(
                        painter: PlusSignPainter(),
                        size: const Size(50, 50),
                      ),
                    ),
                    Positioned(
                      left: 80,
                      top: 70,
                      child: CustomPaint(
                        painter: PencilPainter(),
                        size: const Size(45, 45),
                      ),
                    ),
                    Positioned(
                      left: screenWidth * 0.38,
                      top: 50,
                      child: CustomPaint(
                        painter: MathDoodlePainter(),
                        size: const Size(120, 50),
                      ),
                    ),
                    Positioned(
                      right: 20,
                      top: 60,
                      child: CustomPaint(
                        painter: BlocksPainter(),
                        size: const Size(65, 65),
                      ),
                    ),
                    Positioned(
                      right: 24,
                      top: 200,
                      width: 60,
                      height: 60,
                      child: Image.asset(
                        'assets/images/rubiks_cube.png',
                        color: Colors.white.withValues(alpha: 0.18),
                        colorBlendMode: BlendMode.srcIn,
                      ),
                    ),

                    // Main Content
                    Column(
                      children: [
                        // Top Space + Logo Area
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 50, bottom: 20),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Circular Logo Icon with Gold Ring
                                Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFFFCC00),
                                      width: 4,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.15),
                                        blurRadius: 6,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/images/logo.png',
                                      width: 60,
                                      height: 60,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Text Column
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
                                              fontSize: 28,
                                              fontWeight: FontWeight.w900,
                                              fontFamily: 'Georgia',
                                            ),
                                          ),
                                          TextSpan(
                                            text: 'Builders',
                                            style: TextStyle(
                                              color: Color(0xFFFF4D00),
                                              fontSize: 28,
                                              fontWeight: FontWeight.w900,
                                              fontFamily: 'Georgia',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Container(
                                          width: 100,
                                          height: 2,
                                          color: Colors.black,
                                        ),
                                        const Text(
                                          '—ABACUS',
                                          style: TextStyle(
                                            color: Colors.black,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Expanded Bottom Sheet area with kids image overlapping
                        Expanded(
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              // The White Sheet
                              Container(
                                margin: const EdgeInsets.only(top: 100),
                                width: double.infinity,
                                child: ClipPath(
                                  clipper: WaveClipper(),
                                  child: Container(
                                    color: Colors.white,
                                    padding: const EdgeInsets.only(
                                      left: 24,
                                      right: 24,
                                      top: 195, // pushes form below the wave curve and overlap
                                      bottom: 0,
                                    ),
                                    child: Form(
                                      key: _formKey,
                                      child: SingleChildScrollView(
                                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                          const Text(
                                            'Welcome Back!',
                                            style: TextStyle(
                                              fontSize: 30,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'Login to continue your learning journey',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                          const SizedBox(height: 32),

                                          // Email field
                                          TextFormField(
                                            controller: _emailController,
                                            keyboardType: TextInputType.emailAddress,
                                            decoration: InputDecoration(
                                              hintText: 'Email or phone number',
                                              hintStyle: TextStyle(
                                                color: Colors.grey.shade400,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              filled: true,
                                              fillColor: const Color(0xFFF1F5F9),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                                              border: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(12),
                                                borderSide: BorderSide.none,
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(12),
                                                borderSide: BorderSide.none,
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(12),
                                                borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                                              ),
                                            ),
                                            validator: (value) {
                                              if (value == null || value.trim().isEmpty) {
                                                return 'Please enter your email or phone number';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 16),

                                          // Password field
                                          TextFormField(
                                            controller: _passwordController,
                                            obscureText: _obscurePassword,
                                            decoration: InputDecoration(
                                              hintText: 'Enter password',
                                              hintStyle: TextStyle(
                                                color: Colors.grey.shade400,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              filled: true,
                                              fillColor: const Color(0xFFF1F5F9),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                                              suffixIcon: Padding(
                                                padding: const EdgeInsets.only(right: 8.0),
                                                child: IconButton(
                                                  icon: Icon(
                                                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                                    color: Colors.grey.shade600,
                                                    size: 22,
                                                  ),
                                                  onPressed: () {
                                                    setState(() {
                                                      _obscurePassword = !_obscurePassword;
                                                    });
                                                  },
                                                ),
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(12),
                                                borderSide: BorderSide.none,
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(12),
                                                borderSide: BorderSide.none,
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(12),
                                                borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                                              ),
                                            ),
                                            validator: (value) {
                                              if (value == null || value.isEmpty) {
                                                return 'Please enter your password';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 24),

                                          // Sign In Button
                                          SizedBox(
                                            width: double.infinity,
                                            height: 52,
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(0xFF007AFF),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                elevation: 0,
                                              ),
                                              onPressed: auth.isLoading ? null : _submit,
                                              child: auth.isLoading
                                                  ? const CircularProgressIndicator(color: Colors.white)
                                                  : const Text(
                                                      'Sign in',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 16,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                          const GoogleAuthSection(),
                                          const SizedBox(height: 24),

                                          // Sign Up Link
                                          Center(
                                            child: GestureDetector(
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(builder: (context) => const SignUpScreen()),
                                                );
                                              },
                                              child: RichText(
                                                text: const TextSpan(
                                                  text: 'Dont have an account? ',
                                                  style: TextStyle(
                                                    color: Color(0xFF64748B),
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  children: [
                                                    TextSpan(
                                                      text: 'Sign up now',
                                                      style: TextStyle(
                                                        color: Color(0xFF007AFF),
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // Kids image overlapping
                              Positioned(
                                top: -15, // Sit overlapping the wave boundary
                                child: Image.asset(
                                  'assets/images/15.png',
                                  width: 290,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                  ],
                ),
              );
            },
          ),
        );
  }
}

// Custom wave clipper for the white bottom sheet container
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 50);
    path.cubicTo(
      size.width * 0.35, 95,
      size.width * 0.75, 10,
      size.width, 35,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// Bottom rising wave painter
class BottomWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF007AFF)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, size.height * 0.7);
    path.cubicTo(
      size.width * 0.3, size.height * 0.9,
      size.width * 0.65, size.height * 0.1,
      size.width, size.height * 0.15,
    );
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Background Sketches (Doodles)
class PlusSignPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    // horizontal line
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), paint);
    // vertical line
    canvas.drawLine(Offset(size.width / 2, 0), Offset(size.width / 2, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MathDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double w = size.width;
    final double h = size.height;

    // Draw "1"
    final path1 = Path()
      ..moveTo(0.08 * w, 0.35 * h)
      ..lineTo(0.12 * w, 0.25 * h)
      ..lineTo(0.12 * w, 0.75 * h)
      ..moveTo(0.08 * w, 0.75 * h)
      ..lineTo(0.16 * w, 0.75 * h);
    canvas.drawPath(path1, paint);

    // Draw "+"
    final pathPlus = Path()
      ..moveTo(0.22 * w, 0.5 * h)
      ..lineTo(0.32 * w, 0.5 * h)
      ..moveTo(0.27 * w, 0.4 * h)
      ..lineTo(0.27 * w, 0.6 * h);
    canvas.drawPath(pathPlus, paint);

    // Draw "2"
    final path2 = Path()
      ..moveTo(0.38 * w, 0.35 * h)
      ..cubicTo(0.38 * w, 0.22 * h, 0.48 * w, 0.22 * h, 0.48 * w, 0.4 * h)
      ..quadraticBezierTo(0.48 * w, 0.6 * h, 0.38 * w, 0.75 * h)
      ..lineTo(0.5 * w, 0.75 * h);
    canvas.drawPath(path2, paint);

    // Draw "="
    final pathEquals = Path()
      ..moveTo(0.54 * w, 0.45 * h)
      ..lineTo(0.64 * w, 0.45 * h)
      ..moveTo(0.54 * w, 0.55 * h)
      ..lineTo(0.64 * w, 0.55 * h);
    canvas.drawPath(pathEquals, paint);

    // Draw "3"
    final path3 = Path()
      ..moveTo(0.7 * w, 0.35 * h)
      ..cubicTo(0.78 * w, 0.25 * h, 0.82 * w, 0.42 * h, 0.76 * w, 0.5 * h)
      ..cubicTo(0.84 * w, 0.58 * h, 0.8 * w, 0.75 * h, 0.7 * w, 0.75 * h);
    canvas.drawPath(path3, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BlocksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double w = size.width;
    final double h = size.height;

    // Block size
    final double side = w * 0.44;

    // Cube C (top)
    final double cx = w * 0.28;
    final double cy = h * 0.05;
    canvas.drawRect(Rect.fromLTWH(cx, cy, side, side), paint);
    _drawLetter(canvas, 'C', cx, cy, side);

    // Cube A (bottom left)
    final double ax = w * 0.02;
    final double ay = h * 0.5;
    canvas.drawRect(Rect.fromLTWH(ax, ay, side, side), paint);
    _drawLetter(canvas, 'A', ax, ay, side);

    // Cube B (bottom right)
    final double bx = w * 0.54;
    final double by = h * 0.5;
    canvas.drawRect(Rect.fromLTWH(bx, by, side, side), paint);
    _drawLetter(canvas, 'B', bx, by, side);
  }

  void _drawLetter(Canvas canvas, String letter, double x, double y, double side) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: letter,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.35),
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(x + side / 2 - textPainter.width / 2, y + side / 2 - textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class TrophyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double w = size.width;
    final double h = size.height;

    // Draw cup
    final path = Path()
      ..moveTo(w * 0.25, h * 0.2)
      ..lineTo(w * 0.75, h * 0.2)
      ..cubicTo(w * 0.75, h * 0.55, w * 0.65, h * 0.65, w * 0.5, h * 0.65)
      ..cubicTo(w * 0.35, h * 0.65, w * 0.25, h * 0.55, w * 0.25, h * 0.2)
      ..moveTo(w * 0.5, h * 0.65)
      ..lineTo(w * 0.5, h * 0.8)
      ..moveTo(w * 0.35, h * 0.8)
      ..lineTo(w * 0.65, h * 0.8)
      ..quadraticBezierTo(w * 0.65, h * 0.9, w * 0.7, h * 0.9)
      ..lineTo(w * 0.3, h * 0.9)
      ..quadraticBezierTo(w * 0.35, h * 0.9, w * 0.35, h * 0.8);
    canvas.drawPath(path, paint);

    // Left handle
    final leftHandle = Path()
      ..moveTo(w * 0.25, h * 0.28)
      ..cubicTo(w * 0.1, h * 0.28, w * 0.1, h * 0.48, w * 0.25, h * 0.48);
    canvas.drawPath(leftHandle, paint);

    // Right handle
    final rightHandle = Path()
      ..moveTo(w * 0.75, h * 0.28)
      ..cubicTo(w * 0.9, h * 0.28, w * 0.9, h * 0.48, w * 0.75, h * 0.48);
    canvas.drawPath(rightHandle, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PencilPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double w = size.width;
    final double h = size.height;

    final path = Path()
      ..moveTo(w * 0.15, h * 0.75)
      ..lineTo(w * 0.75, h * 0.15)
      ..lineTo(w * 0.85, h * 0.25)
      ..lineTo(w * 0.25, h * 0.85)
      ..close()
      ..moveTo(w * 0.15, h * 0.75)
      ..lineTo(w * 0.05, h * 0.85)
      ..lineTo(w * 0.25, h * 0.85)
      ..moveTo(w * 0.10, h * 0.80)
      ..lineTo(w * 0.15, h * 0.85)
      ..moveTo(w * 0.70, h * 0.20)
      ..lineTo(w * 0.80, h * 0.30);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

