import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/home_container.dart';
import '../services/api_service.dart';

/// Renders an OR divider + "Continue with Google" button and handles
/// both instant Google login and completing registration (phone + level) for new users.
class GoogleAuthSection extends StatelessWidget {
  final List<String>? availableLevels;

  const GoogleAuthSection({super.key, this.availableLevels});

  Future<void> _handleGoogleSignIn(BuildContext context) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final outcome = await auth.signInWithGoogle();
    if (!context.mounted) return;

    await _handleOutcome(context, auth, outcome);
  }

  Future<void> _handleOutcome(
    BuildContext context,
    AuthProvider auth,
    GoogleAuthOutcome outcome,
  ) async {
    switch (outcome) {
      case GoogleAuthOutcome.success:
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) =>
                auth.isAdmin ? const AdminDashboardScreen() : const HomeContainer(),
          ),
          (route) => false,
        );
      case GoogleAuthOutcome.needsRegistration:
        await _showCompleteRegistrationSheet(context, auth);
      case GoogleAuthOutcome.pendingApproval:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              auth.errorMessage ??
                  'Account registered with Google. Pending administrator approval.',
            ),
            backgroundColor: Colors.orange.shade700,
            duration: const Duration(seconds: 5),
          ),
        );
      case GoogleAuthOutcome.canceled:
        break;
      case GoogleAuthOutcome.error:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(auth.errorMessage ?? 'Google Sign-In failed'),
            backgroundColor: Colors.red.shade700,
          ),
        );
    }
  }

  Future<void> _showCompleteRegistrationSheet(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final profile = auth.pendingGoogleProfile;
    final phoneController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    List<String> levels = availableLevels ??
        [
          'Level 1 (Junior)',
          'Level 2 (Basic)',
          'Level 3 (Intermediate)',
          'Level 4 (Advanced)',
        ];

    if (availableLevels == null) {
      try {
        final fetched = await ApiService().getStudentLevels();
        if (fetched.isNotEmpty) {
          levels = fetched.map((l) => l.name).toList();
        }
      } catch (_) {}
    }

    if (!context.mounted) return;
    String? selectedLevel = levels.isNotEmpty ? levels.first : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final isSubmitting = Provider.of<AuthProvider>(sheetContext).isLoading;
          return Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Complete Your Profile',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Signed in as ${profile?['full_name'] ?? ''} (${profile?['email'] ?? ''})',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      hintText: 'Enter your phone number',
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your phone number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedLevel,
                    decoration: InputDecoration(
                      labelText: 'Abacus Level',
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: levels
                        .map((lvl) => DropdownMenuItem(value: lvl, child: Text(lvl)))
                        .toList(),
                    onChanged: (val) => setSheetState(() => selectedLevel = val),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select your level';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF007AFF),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              final outcome = await auth.completeGoogleRegistration(
                                phone: phoneController.text.trim(),
                                level: selectedLevel!,
                              );
                              if (!sheetContext.mounted) return;
                              Navigator.pop(sheetContext);
                              if (!context.mounted) return;
                              await _handleOutcome(context, auth, outcome);
                            },
                      child: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Complete Sign Up',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = Provider.of<AuthProvider>(context).isLoading;

    return Column(
      children: [
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: Divider(color: Colors.grey.shade300)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'OR',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
            Expanded(child: Divider(color: Colors.grey.shade300)),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: isLoading ? null : () => _handleGoogleSignIn(context),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: const Text(
                    'G',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4285F4),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Continue with Google',
                  style: TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
