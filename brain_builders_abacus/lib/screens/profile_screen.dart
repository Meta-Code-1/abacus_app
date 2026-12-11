import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'my_information_screen.dart';
import 'my_class_screen.dart';
import 'exam_results_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Widget _buildAvatarWidget(String? profileImage) {
    if (profileImage != null && profileImage.isNotEmpty) {
      try {
        if (profileImage.startsWith('http://') || profileImage.startsWith('https://')) {
          return Image.network(profileImage, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => _fallbackAvatar());
        }
        final cleanBase64 = profileImage.contains(',') ? profileImage.split(',')[1] : profileImage;
        final bytes = base64Decode(cleanBase64);
        return Image.memory(bytes, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => _fallbackAvatar());
      } catch (_) {}
    }
    return _fallbackAvatar();
  }

  Widget _fallbackAvatar() {
    return Image.asset(
      'assets/images/48.png',
      cacheWidth: 150,
      cacheHeight: 150,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => const Icon(
        Icons.person,
        size: 40,
        color: Color(0xFF007AFF),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    final String fullName = user?.fullName ?? 'Arjun Sharma';
    final String userLevel = user?.level ?? 'Abacus Level 3';

    // Extract short level display (e.g. Level 1, Level 3)
    String displayLevel = 'Level 3';
    if (userLevel.toLowerCase().contains('level')) {
      final parts = userLevel.split(' ');
      if (parts.length >= 2) {
        displayLevel = '${parts[parts.length - 2]} ${parts[parts.length - 1]}';
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF007AFF),
        elevation: 0,
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.white, size: 26),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. Blue Wave Profile Header with Avatar and Overlapping Boy Abacus Image
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: double.infinity,
                  height: 180,
                  decoration: const BoxDecoration(
                    color: Color(0xFF007AFF),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Avatar & User Info column
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Circular Boy Avatar
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFFFFCC00), width: 3),
                              ),
                              child: ClipOval(
                                child: _buildAvatarWidget(user?.profileImage),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            // Level Badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star, color: Color(0xFFFFCC00), size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    displayLevel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Mockup character boy with abacus (right side)
                      Image.asset(
                        'assets/images/49.png',
                        width: 130,
                        height: 130,
                        cacheWidth: 300,
                        cacheHeight: 300,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => const SizedBox(width: 130, height: 130),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 2. Navigation Menu List
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                children: [
                  _buildMenuCard(
                    icon: Icons.person_outline,
                    iconBg: const Color(0xFFEFF6FF),
                    iconColor: const Color(0xFF007AFF),
                    title: 'My Information',
                    subtitle: 'View and modify your personal details',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MyInformationScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(
                    icon: Icons.school_outlined,
                    iconBg: const Color(0xFFECFDF5),
                    iconColor: const Color(0xFF4CD964),
                    title: 'My Class',
                    subtitle: 'Check your current class details',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MyClassScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(
                    icon: Icons.emoji_events_outlined,
                    iconBg: const Color(0xFFFFFBEB),
                    iconColor: const Color(0xFFFF9500),
                    title: 'Exam Result',
                    subtitle: 'Check your previous exam score and marksheet',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ExamResultsScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(
                    icon: Icons.settings_outlined,
                    iconBg: const Color(0xFFFDF4FF),
                    iconColor: const Color(0xFF8E24AA),
                    title: 'Settings & Privacy',
                    subtitle: 'Privacy policy, account deletion, and legal info',
                    onTap: () => _showSettingsSheet(context, auth),
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(
                    icon: Icons.delete_forever_outlined,
                    iconBg: const Color(0xFFFEF2F2),
                    iconColor: const Color(0xFFD32F2F),
                    title: 'Delete Account',
                    subtitle: 'Permanently delete your account and personal data',
                    onTap: () => _confirmDeleteAccount(context, auth),
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(
                    icon: Icons.logout_outlined,
                    iconBg: const Color(0xFFFEF2F2),
                    iconColor: const Color(0xFFFF3B30),
                    title: 'Log Out',
                    subtitle: 'Sign out of your account',
                    onTap: () async {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Log Out'),
                          content: const Text('Are you sure you want to log out of your account?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () async {
                                Navigator.pop(context); // close dialog
                                await auth.logout();
                                if (!context.mounted) return;
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                                  (route) => false,
                                );
                              },
                              child: const Text('Log Out', style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSettingsSheet(BuildContext context, AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Settings & Privacy',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.privacy_tip_outlined, color: Color(0xFF007AFF)),
                title: const Text('Privacy Policy', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('View how your data is collected and protected'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () {
                  Navigator.pop(sheetContext);
                  ApiService.openExternalUrl(context, ApiService.privacyPolicyUrl);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.public_outlined, color: Color(0xFF007AFF)),
                title: const Text('Web Account Deletion Page', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Request or complete account deletion online'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () {
                  Navigator.pop(sheetContext);
                  ApiService.openExternalUrl(context, ApiService.accountDeletionUrl);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_forever_outlined, color: Color(0xFFD32F2F)),
                title: const Text(
                  'Delete My Account',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFD32F2F)),
                ),
                subtitle: const Text('Permanently erase your account and quiz records'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _confirmDeleteAccount(context, auth);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context, AuthProvider auth) {
    bool isDeleting = false;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Delete Account'),
          content: const Text(
            'This action is permanent and cannot be undone. Your profile information, '
            'profile photo, and quiz/exam history will be permanently deleted.\n\n'
            'Are you sure you want to delete your account?',
          ),
          actions: [
            TextButton(
              onPressed: isDeleting ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: isDeleting
                  ? null
                  : () async {
                      setDialogState(() => isDeleting = true);
                      final success = await auth.deleteAccount();
                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);

                      if (!context.mounted) return;
                      if (success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Your account has been permanently deleted.'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (route) => false,
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(auth.errorMessage ?? 'Failed to delete account'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
              child: isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red),
                    )
                  : const Text('Delete Permanently', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
            child: Row(
              children: [
                // Icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 14),
                // Text Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade400,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: Colors.grey.shade300, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
