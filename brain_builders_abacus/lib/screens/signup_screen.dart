import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/google_auth_section.dart';
import 'home_container.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  String? _selectedLevel;
  List<String> _levels = [
    'Level 1 (Junior)',
    'Level 2 (Basic)',
    'Level 3 (Intermediate)',
    'Level 4 (Advanced)',
  ];

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _loadDynamicLevels();
  }

  Future<void> _loadDynamicLevels() async {
    try {
      final fetched = await ApiService().getStudentLevels();
      if (fetched.isNotEmpty && mounted) {
        setState(() {
          _levels = fetched.map((l) => l.name).toList();
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Passwords do not match'),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.register(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      level: _selectedLevel!,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeContainer()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Registration failed'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  InputDecoration _getInputDecoration({
    required String hintText,
    required Widget prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      isDense: true,
      hintText: hintText,
      hintStyle: TextStyle(
        color: Colors.grey.shade400,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.red.shade700, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.red.shade700, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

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
                    // Background Floating Doodles
                    // 1. ABC Blocks (Top Left)
                    Positioned(
                      left: 15,
                      top: 50,
                      child: CustomPaint(
                        painter: BlocksPainter(),
                        size: const Size(45, 45),
                      ),
                    ),
                    // 2. Trophy Outline Image (Top Right)
                    Positioned(
                      right: 20,
                      top: 40,
                      width: 45,
                      height: 45,
                      child: Image.asset(
                        'assets/images/trophy.png',
                        color: Colors.white.withValues(alpha: 0.18),
                        colorBlendMode: BlendMode.srcIn,
                      ),
                    ),
                    // 3. Math formula 1+2=3 (Middle Right)
                    Positioned(
                      right: 15,
                      top: 120,
                      child: CustomPaint(
                        painter: MathDoodlePainter(),
                        size: const Size(70, 35),
                      ),
                    ),

                    // Foreground Main Content
                    Column(
                      children: [
                        // Header Section: Logo + Titles (More compact)
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 25, bottom: 8),
                            child: Column(
                              children: [
                                // Logo Row (Slightly smaller for compactness)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFFFFCC00),
                                          width: 3.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.15),
                                            blurRadius: 5,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      alignment: Alignment.center,
                                      child: ClipOval(
                                        child: Image.asset(
                                          'assets/images/logo.png',
                                          width: 46,
                                          height: 46,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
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
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w900,
                                                  fontFamily: 'Georgia',
                                                ),
                                              ),
                                              TextSpan(
                                                text: 'Builders',
                                                style: TextStyle(
                                                  color: Color(0xFFFF4D00),
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w900,
                                                  fontFamily: 'Georgia',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Row(
                                          children: [
                                            Container(
                                              width: 75,
                                              height: 1.5,
                                              color: Colors.black,
                                            ),
                                            const Text(
                                              '—ABACUS',
                                              style: TextStyle(
                                                color: Colors.black,
                                                fontSize: 11,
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
                                const SizedBox(height: 10),
                                const Text(
                                  'BRAIN BUILDERS',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const Text(
                                  'ABACUS',
                                  style: TextStyle(
                                    color: Color(0xFFFFCC00),
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Enhancing Skills / Empowering Futures',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Curved White Container holding the Form (Flatter curve and smaller margin)
                        Expanded(
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 15),
                                width: double.infinity,
                                child: ClipPath(
                                  clipper: WaveClipper(),
                                  child: Container(
                                    color: Colors.white,
                                    padding: const EdgeInsets.only(
                                      left: 24,
                                      right: 24,
                                      top: 55, // reduced spacing for flatter curve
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
                                            'Create Your Account',
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'Join thousands of learners and start your learning journey today!',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                          const SizedBox(height: 12),

                                          // Full Name
                                          TextFormField(
                                            controller: _nameController,
                                            style: const TextStyle(color: Color(0xFF0F172A), fontSize: 15, fontWeight: FontWeight.w500),
                                            decoration: _getInputDecoration(
                                              hintText: 'Full Name',
                                              prefixIcon: const Icon(Icons.person, color: Colors.black87, size: 20),
                                            ),
                                            validator: (value) {
                                              if (value == null || value.trim().isEmpty) {
                                                return 'Please enter your name';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 10),

                                          // Dropdown for Level selection
                                          DropdownButtonFormField<String>(
                                            initialValue: _selectedLevel,
                                            hint: Text(
                                              'Select Level',
                                              style: TextStyle(
                                                color: Colors.grey.shade400,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            style: const TextStyle(color: Color(0xFF0F172A), fontSize: 15, fontWeight: FontWeight.w500),
                                            decoration: _getInputDecoration(
                                              hintText: 'Select Level',
                                              prefixIcon: const Icon(Icons.school, color: Colors.black87, size: 20),
                                            ),
                                            dropdownColor: Colors.white,
                                            items: _levels.map((String level) {
                                              return DropdownMenuItem<String>(
                                                value: level,
                                                child: Text(level),
                                              );
                                            }).toList(),
                                            onChanged: (String? newValue) {
                                              if (newValue != null) {
                                                setState(() {
                                                  _selectedLevel = newValue;
                                                });
                                              }
                                            },
                                            validator: (value) {
                                              if (value == null || value.isEmpty) {
                                                return 'Please select your level';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 10),

                                          // Phone Number
                                          TextFormField(
                                            controller: _phoneController,
                                            keyboardType: TextInputType.phone,
                                            style: const TextStyle(color: Color(0xFF0F172A), fontSize: 15, fontWeight: FontWeight.w500),
                                            decoration: _getInputDecoration(
                                              hintText: 'Phone Number',
                                              prefixIcon: const Icon(Icons.phone, color: Colors.black87, size: 20),
                                            ),
                                            validator: (value) {
                                              if (value == null || value.trim().isEmpty) {
                                                return 'Please enter your phone number';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 10),

                                          // Email Address
                                          TextFormField(
                                            controller: _emailController,
                                            keyboardType: TextInputType.emailAddress,
                                            style: const TextStyle(color: Color(0xFF0F172A), fontSize: 15, fontWeight: FontWeight.w500),
                                            decoration: _getInputDecoration(
                                              hintText: 'Email Addresses',
                                              prefixIcon: const Icon(Icons.email, color: Colors.black87, size: 20),
                                            ),
                                            validator: (value) {
                                              if (value == null || value.trim().isEmpty) {
                                                return 'Please enter your email';
                                              }
                                              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                                                return 'Please enter a valid email';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 10),

                                          // Password
                                          TextFormField(
                                            controller: _passwordController,
                                            obscureText: _obscurePassword,
                                            style: const TextStyle(color: Color(0xFF0F172A), fontSize: 15, fontWeight: FontWeight.w500),
                                            decoration: _getInputDecoration(
                                              hintText: 'Password',
                                              prefixIcon: const Icon(Icons.lock, color: Colors.black87, size: 20),
                                              suffixIcon: Padding(
                                                padding: const EdgeInsets.only(right: 4.0),
                                                child: IconButton(
                                                  icon: Icon(
                                                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                                    color: Colors.grey.shade600,
                                                    size: 20,
                                                  ),
                                                  onPressed: () {
                                                    setState(() {
                                                      _obscurePassword = !_obscurePassword;
                                                    });
                                                  },
                                                ),
                                              ),
                                            ),
                                            validator: (value) {
                                              if (value == null || value.length < 6) {
                                                return 'Password must be at least 6 characters long';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 10),

                                          // Confirm Password
                                          TextFormField(
                                            controller: _confirmPasswordController,
                                            obscureText: _obscureConfirmPassword,
                                            style: const TextStyle(color: Color(0xFF0F172A), fontSize: 15, fontWeight: FontWeight.w500),
                                            decoration: _getInputDecoration(
                                              hintText: 'Confirm Password',
                                              prefixIcon: const Icon(Icons.lock, color: Colors.black87, size: 20),
                                              suffixIcon: Padding(
                                                padding: const EdgeInsets.only(right: 4.0),
                                                child: IconButton(
                                                  icon: Icon(
                                                    _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                                    color: Colors.grey.shade600,
                                                    size: 20,
                                                  ),
                                                  onPressed: () {
                                                    setState(() {
                                                      _obscureConfirmPassword = !_obscureConfirmPassword;
                                                    });
                                                  },
                                                ),
                                              ),
                                            ),
                                            validator: (value) {
                                              if (value == null || value.isEmpty) {
                                                return 'Please confirm your password';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 15),

                                          // Sign Up Button
                                          SizedBox(
                                            width: double.infinity,
                                            height: 45,
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(0xFF007AFF),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                elevation: 0,
                                              ),
                                              onPressed: auth.isLoading ? null : _submit,
                                              child: auth.isLoading
                                                  ? const CircularProgressIndicator(color: Colors.white)
                                                  : const Text(
                                                      'Sign up',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 15,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                          GoogleAuthSection(availableLevels: _levels),
                                          const SizedBox(height: 12),

                                          // Already have an account? Login Link
                                          Center(
                                            child: GestureDetector(
                                              onTap: () => Navigator.pop(context),
                                              child: RichText(
                                                text: const TextSpan(
                                                  text: 'Already have an account? ',
                                                  style: TextStyle(
                                                    color: Color(0xFF64748B),
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  children: [
                                                    TextSpan(
                                                      text: 'Login',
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

// Flatter WaveClipper for Signup screen white sheet top boundary
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 30);
    path.cubicTo(
      size.width * 0.35, 55,
      size.width * 0.75, 10,
      size.width, 25,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// Bottom wave painter for rising blue wave at the bottom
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

// Background doodles
class BlocksPainter extends CustomPainter {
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
          color: Colors.white.withValues(alpha: 0.18),
          fontSize: 11,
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

class MathDoodlePainter extends CustomPainter {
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
