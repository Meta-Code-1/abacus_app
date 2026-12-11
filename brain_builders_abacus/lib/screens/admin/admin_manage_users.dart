import 'package:material_ui/material_ui.dart';
import '../../services/api_service.dart';
import '../../models/user_model.dart';
import '../../models/student_level.dart';

class AdminManageUsers extends StatefulWidget {
  const AdminManageUsers({super.key});

  @override
  State<AdminManageUsers> createState() => _AdminManageUsersState();
}

class _AdminManageUsersState extends State<AdminManageUsers> {
  final ApiService _apiService = ApiService();
  List<UserAdminModel> _users = [];
  List<StudentLevelModel> _levels = [];
  bool _isLoading = true;
  String _selectedFilter = 'all'; // 'all', 'pending', 'approved', 'denied', 'student', 'admin'
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchUsersAndLevels();
  }

  Future<void> _fetchUsersAndLevels() async {
    setState(() => _isLoading = true);
    try {
      final usersFuture = _apiService.getAdminUsers();
      final levelsFuture = _apiService.getStudentLevels();

      final results = await Future.wait([usersFuture, levelsFuture]);
      if (mounted) {
        setState(() {
          _users = results[0] as List<UserAdminModel>;
          _levels = results[1] as List<StudentLevelModel>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updateStatus(UserAdminModel user, String newStatus) async {
    setState(() => _isLoading = true);

    final success = await _apiService.updateUserStatus(user.id, newStatus);
    if (!mounted) return;
    _fetchUsersAndLevels();

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Student "${user.fullName}" set to ${newStatus.toUpperCase()}'),
          backgroundColor: newStatus == 'approved' ? Colors.green : (newStatus == 'denied' ? Colors.red : Colors.orange),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update student approval status'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showUserDialog({UserAdminModel? user}) {
    final nameController = TextEditingController(text: user?.fullName ?? '');
    final emailController = TextEditingController(text: user?.email ?? '');
    final phoneController = TextEditingController(text: user?.phone ?? '');
    final passwordController = TextEditingController();

    String selectedRole = user?.role ?? 'student';
    String selectedStatus = user?.status ?? 'approved';
    
    // Determine level value
    List<String> levelOptions = _levels.map((l) => l.name).toList();
    if (levelOptions.isEmpty) {
      levelOptions = ['Level 1 (Junior)', 'Level 2 (Basic)', 'Level 3 (Intermediate)', 'Level 4 (Advanced)', 'All Levels'];
    }
    String selectedLevel = user?.level ?? levelOptions.first;
    if (!levelOptions.contains(selectedLevel)) {
      selectedLevel = levelOptions.first;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(user == null ? 'Create New User' : 'Edit User Account', style: const TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),

                // Role Dropdown
                const Text('User Role', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'student', child: Text('Student')),
                    DropdownMenuItem(value: 'admin', child: Text('Administrator')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedRole = val);
                  },
                ),
                const SizedBox(height: 12),

                // Approval Status Dropdown
                const Text('Account Approval Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'approved', child: Text('Approved (Active)')),
                    DropdownMenuItem(value: 'pending', child: Text('Pending Approval')),
                    DropdownMenuItem(value: 'denied', child: Text('Denied (Blocked)')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedStatus = val);
                  },
                ),
                const SizedBox(height: 12),

                // Level Dropdown
                const Text('Student Level Tier', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: selectedLevel,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: levelOptions.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedLevel = val);
                  },
                ),
                const SizedBox(height: 12),

                // Password field
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: user == null ? 'Password' : 'Password (leave blank to keep current)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007AFF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                if (nameController.text.trim().isEmpty || emailController.text.trim().isEmpty) return;
                if (user == null && passwordController.text.trim().isEmpty) return;

                Navigator.pop(dialogContext);
                setState(() => _isLoading = true);

                bool success;
                if (user == null) {
                  success = await _apiService.createAdminUser(
                    fullName: nameController.text.trim(),
                    email: emailController.text.trim(),
                    phone: phoneController.text.trim(),
                    level: selectedLevel,
                    password: passwordController.text.trim(),
                    role: selectedRole,
                    status: selectedStatus,
                  );
                } else {
                  success = await _apiService.updateAdminUser(
                    id: user.id,
                    fullName: nameController.text.trim(),
                    email: emailController.text.trim(),
                    phone: phoneController.text.trim(),
                    level: selectedLevel,
                    role: selectedRole,
                    status: selectedStatus,
                    password: passwordController.text.trim().isNotEmpty ? passwordController.text.trim() : null,
                  );
                }

                if (!mounted) return;
                _fetchUsersAndLevels();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'User account saved' : 'Failed to save user'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              },
              child: const Text('Save User', style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  void _deleteUser(UserAdminModel user) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete User Account?'),
        content: Text('Are you sure you want to delete user "${user.fullName}" (${user.email})? Proceed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _isLoading = true);

              final success = await _apiService.deleteUser(user.id);
              if (!mounted) return;
              _fetchUsersAndLevels();

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(success ? 'User deleted' : 'Failed to delete user'),
                  backgroundColor: success ? Colors.green : Colors.red,
                ),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _users.where((u) => u.status == 'pending').length;

    final filteredUsers = _users.where((u) {
      bool matchesFilter = true;
      if (_selectedFilter == 'pending') {
        matchesFilter = u.status == 'pending';
      } else if (_selectedFilter == 'approved') {
        matchesFilter = u.status == 'approved';
      } else if (_selectedFilter == 'denied') {
        matchesFilter = u.status == 'denied';
      } else if (_selectedFilter == 'student') {
        matchesFilter = u.role == 'student';
      } else if (_selectedFilter == 'admin') {
        matchesFilter = u.role == 'admin';
      }

      final matchesSearch = _searchQuery.isEmpty ||
          u.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.email.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesFilter && matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF007AFF),
        title: const Text('User & Approval Management', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Search & Filter Header
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Search by student name or email...',
                        prefixIcon: const Icon(Icons.search, color: Color(0xFF007AFF)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('all', 'All (${_users.length})'),
                          const SizedBox(width: 8),
                          _buildFilterChip('pending', 'Pending Approval ($pendingCount)', isBadge: pendingCount > 0),
                          const SizedBox(width: 8),
                          _buildFilterChip('approved', 'Approved'),
                          const SizedBox(width: 8),
                          _buildFilterChip('denied', 'Denied'),
                          const SizedBox(width: 8),
                          _buildFilterChip('student', 'Students'),
                          const SizedBox(width: 8),
                          _buildFilterChip('admin', 'Admins'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Users List
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _fetchUsersAndLevels,
                  child: filteredUsers.isEmpty
                      ? const Center(child: Text('No users match selected filter.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredUsers.length,
                          itemBuilder: (context, index) {
                            final user = filteredUsers[index];
                            final isAdmin = user.role == 'admin';
                            final isPending = user.status == 'pending';
                            final isDenied = user.status == 'denied';

                            return Card(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        CircleAvatar(
                                          radius: 22,
                                          backgroundColor: isAdmin ? Colors.purple.shade50 : (isPending ? Colors.orange.shade50 : Colors.blue.shade50),
                                          child: Icon(
                                            isAdmin ? Icons.admin_panel_settings : Icons.person_outline,
                                            color: isAdmin ? Colors.purple : (isPending ? Colors.orange.shade800 : const Color(0xFF007AFF)),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 4,
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                children: [
                                                  Text(
                                                    user.fullName,
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                                  ),
                                                  _buildStatusBadge(user.status),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: isAdmin ? Colors.purple.shade100 : Colors.blue.shade100,
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      isAdmin ? 'ADMIN' : 'STUDENT',
                                                      style: TextStyle(
                                                        fontSize: 9,
                                                        fontWeight: FontWeight.bold,
                                                        color: isAdmin ? Colors.purple.shade800 : Colors.blue.shade800,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                user.email,
                                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 4),
                                              Wrap(
                                                spacing: 12,
                                                runSpacing: 4,
                                                children: [
                                                  Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.stars_outlined, size: 12, color: Colors.amber.shade700),
                                                      const SizedBox(width: 4),
                                                      Flexible(
                                                        child: Text(
                                                          user.level,
                                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  if (user.phone.isNotEmpty)
                                                    Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(Icons.phone_outlined, size: 12, color: Colors.grey.shade500),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          user.phone,
                                                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                                        ),
                                                      ],
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.edit_outlined, color: Colors.green, size: 20),
                                              onPressed: () => _showUserDialog(user: user),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                            ),
                                            const SizedBox(width: 12),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                              onPressed: () => _deleteUser(user),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),

                                    // Quick Approve / Deny Action Buttons Bar for non-admin students
                                    if (!isAdmin) ...[
                                      const SizedBox(height: 12),
                                      const Divider(height: 1),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          if (isPending || isDenied)
                                            Expanded(
                                              child: ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: const Color(0xFF4CD964),
                                                  elevation: 0,
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                ),
                                                icon: const Icon(Icons.check_circle_outline, size: 18, color: Colors.white),
                                                label: const Text('Approve Student', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                                onPressed: () => _updateStatus(user, 'approved'),
                                              ),
                                            ),
                                          if (isPending || isDenied) const SizedBox(width: 8),
                                          if (!isDenied)
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                style: OutlinedButton.styleFrom(
                                                  side: const BorderSide(color: Colors.red),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                ),
                                                icon: const Icon(Icons.cancel_outlined, size: 18, color: Colors.red),
                                                label: const Text('Deny Registration', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                                                onPressed: () => _updateStatus(user, 'denied'),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
          if (_isLoading)
            Positioned(
              bottom: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF007AFF),
        child: const Icon(Icons.person_add_alt_1, color: Colors.white),
        onPressed: () => _showUserDialog(),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    Color bg;
    String label;

    if (status == 'pending') {
      color = Colors.orange.shade900;
      bg = Colors.orange.shade100;
      label = 'PENDING';
    } else if (status == 'denied') {
      color = Colors.red.shade900;
      bg = Colors.red.shade100;
      label = 'DENIED';
    } else {
      color = const Color(0xFF2E7D32);
      bg = const Color(0xFFE8F5E9);
      label = 'APPROVED';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label, {bool isBadge = false}) {
    final isSelected = _selectedFilter == key;
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (isBadge) ...[
            const SizedBox(width: 4),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _selectedFilter = key);
      },
      selectedColor: const Color(0xFF007AFF),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    );
  }
}
