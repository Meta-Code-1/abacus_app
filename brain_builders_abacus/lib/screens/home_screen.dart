import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/realtime_sync_provider.dart';
import '../services/api_service.dart';
import '../models/announcement.dart';
import '../models/gallery_item.dart';
import '../models/course.dart';
import '../widgets/course_icon_widget.dart';
import 'courses_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Widget _buildAvatarWidget(String? profileImage, {double size = 48, double iconSize = 30}) {
    if (profileImage != null && profileImage.isNotEmpty) {
      try {
        if (profileImage.startsWith('http://') || profileImage.startsWith('https://')) {
          return Image.network(
            profileImage,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _fallbackAvatarIcon(iconSize),
          );
        }
        final cleanBase64 = profileImage.contains(',') ? profileImage.split(',')[1] : profileImage;
        final bytes = base64Decode(cleanBase64);
        return Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallbackAvatarIcon(iconSize),
        );
      } catch (_) {}
    }
    return _fallbackAvatarIcon(iconSize);
  }

  Widget _fallbackAvatarIcon(double iconSize) {
    return Image.asset(
      'assets/images/48.png',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.person,
        color: const Color(0xFF007AFF),
        size: iconSize,
      ),
    );
  }
  final ApiService _apiService = ApiService();

  List<CourseModel> _courses = [];
  List<AnnouncementModel> _announcements = [];
  List<GalleryItemModel> _galleryItems = [];
  bool _isLoading = true;
  int _localAnnouncementsVersion = 0;
  int _localGalleryVersion = 0;
  RealtimeSyncProvider? _syncProvider;

  @override
  void initState() {
    super.initState();
    _fetchHomeData();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncProvider = Provider.of<RealtimeSyncProvider>(context, listen: false);
      _localAnnouncementsVersion = _syncProvider!.announcementsVersion;
      _localGalleryVersion = _syncProvider!.galleryVersion;
      _syncProvider!.addListener(_handleSyncUpdate);
    });
  }

  @override
  void dispose() {
    _syncProvider?.removeListener(_handleSyncUpdate);
    super.dispose();
  }

  void _handleSyncUpdate() {
    if (_syncProvider != null) {
      bool needFetch = false;
      if (_syncProvider!.announcementsVersion > _localAnnouncementsVersion) {
        _localAnnouncementsVersion = _syncProvider!.announcementsVersion;
        needFetch = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('🔔 New Announcement added in real-time!'),
                backgroundColor: Colors.blueAccent,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        });
      }
      if (_syncProvider!.galleryVersion > _localGalleryVersion) {
        _localGalleryVersion = _syncProvider!.galleryVersion;
        needFetch = true;
      }
      if (needFetch) _fetchHomeData();
    }
  }

  Future<void> _fetchHomeData() async {
    final syncProvider =
        Provider.of<RealtimeSyncProvider>(context, listen: false);
    try {
      syncProvider.startDownload("Syncing classroom updates...");
      syncProvider.updateDownloadProgress(0.2);

      final results = await Future.wait([
        _apiService.getCourses(),
        _apiService.getAnnouncements(),
        _apiService.getGallery(),
      ]);

      syncProvider.updateDownloadProgress(0.8);
      setState(() {
        _courses = results[0] as List<CourseModel>;
        _announcements = results[1] as List<AnnouncementModel>;
        _galleryItems = results[2] as List<GalleryItemModel>;
        _isLoading = false;
      });
      syncProvider.updateDownloadProgress(1.0);
      Future.delayed(const Duration(milliseconds: 500), () {
        syncProvider.endDownload();
      });
    } catch (e) {
      syncProvider.endDownload();
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final userName = auth.currentUser?.fullName ?? 'Arjun';
    final syncProvider = Provider.of<RealtimeSyncProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFF007AFF), // Top status blue
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : RefreshIndicator(
                  onRefresh: _fetchHomeData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ─────────────────────────────────────────
                        // 1. BLUE HEADER AREA (Profile, Doodles, Kids 19.png)
                        // ─────────────────────────────────────────
                        _buildHeader(context, userName, syncProvider),

                        // ─────────────────────────────────────────
                        // 2. WHITE BOX CONTAINER (Rounded top corners)
                        // ─────────────────────────────────────────
                        Container(
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(30),
                            ),
                          ),
                          padding: const EdgeInsets.only(top: 20, bottom: 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Banner Card with 20.png
                              _buildBannerCard(),

                              const SizedBox(height: 20),

                              // Categories
                              _buildCategories(),

                              const SizedBox(height: 22),

                              // Latest Announcements
                              _buildSectionTitle('Latest Announcements'),
                              const SizedBox(height: 10),
                              _buildAnnouncements(),

                              const SizedBox(height: 22),

                              // Gallery
                              _buildSectionTitle('Gallery'),
                              const SizedBox(height: 10),
                              _buildGallery(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

          // Realtime sync progress floating status pill
          Positioned(
            bottom: 20,
            right: 20,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: (syncProvider.uploadProgress != null ||
                      syncProvider.downloadProgress != null)
                  ? Card(
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 12.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                value: syncProvider.uploadProgress ??
                                    syncProvider.downloadProgress,
                                strokeWidth: 3,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  syncProvider.statusText ?? 'Processing...',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${(((syncProvider.uploadProgress ?? syncProvider.downloadProgress ?? 0) * 100).toInt())}% completed',
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.grey),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 1. TOP BLUE HEADER (Profile, Doodles, Kids 19.png)
  // ─────────────────────────────────────────────────────────────
  Widget _buildHeader(
      BuildContext context, String userName, RealtimeSyncProvider syncProvider) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    return Container(
      width: double.infinity,
      height: 240,
      color: const Color(0xFF007AFF),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Main profile padding area
          Padding(
            padding: const EdgeInsets.only(top: 62, left: 18, right: 18,bottom: 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Circular Profile Image Avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: ClipOval(
                    child: _buildAvatarWidget(user?.profileImage),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Hello, $userName 👋',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Let\'s continue your learning journey',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Notification Bell icon
                Badge(
                  label: Text('${syncProvider.unreadCount}'),
                  isLabelVisible: syncProvider.unreadCount > 0,
                  child: IconButton(
                    icon: const Icon(Icons.notifications_none,
                        color: Colors.white, size: 26),
                    onPressed: () =>
                        _showNotificationsDialog(context, syncProvider),
                  ),
                ),
              ],
            ),
          ),

          // Ghost doodle ABC Blocks on left (13.png)
          Positioned(
            left: 18,
            top: 115,
            child: Opacity(
              opacity: 0.22,
              child: ColorFiltered(
                colorFilter:
                    const ColorFilter.mode(Colors.white, BlendMode.srcATop),
                child: Image.asset(
                  'assets/images/13.png',
                  width: 52,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),

          // Ghost doodle Trophy on top-right (6.png)
          Positioned(
            right: 28,
            top: 60,
            child: Opacity(
              opacity: 0.22,
              child: ColorFiltered(
                colorFilter:
                    const ColorFilter.mode(Colors.white, BlendMode.srcATop),
                child: Image.asset(
                  'assets/images/6.png',
                  width: 48,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),

          // Child image (19.png) sitting right on bottom boundary above white box
          Positioned(
            right: 4,
            bottom: -50,
            child: Image.asset(
              'assets/images/19.png',
              width: 210,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 2. BANNER CARD (Using 20.png graphic on right)
  // ─────────────────────────────────────────────────────────────
  Widget _buildBannerCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0066FF), Color(0xFF007AFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF007AFF).withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              // Content Left
              Padding(
                padding: const EdgeInsets.only(
                    left: 18, top: 18, bottom: 18, right: 145),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sharpen Skills.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                      ),
                    ),
                    const Text(
                      'Build Confidence.',
                      style: TextStyle(
                        color: Color(0xFFFFCC00),
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Abacus, Vedic Maths, Chess\nand more for a brighter future.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFCC00),
                        foregroundColor: const Color(0xFF0F172A),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const CoursesScreen()),
                        );
                      },
                      child: const Text(
                        'Explore Courses',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),

              // Abacus Graphic Composition (20.png)
              Positioned(
                right: 4,
                top: 8,
                bottom: 8,
                child: SizedBox(
                  width: 145,
                  child: Image.asset(
                    'assets/images/20.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 3. CATEGORIES
  // ─────────────────────────────────────────────────────────────
  String _getFallbackAssetForCourse(CourseModel course) {
    final nameLower = course.name.toLowerCase();
    final iconLower = course.iconName.toLowerCase();
    if (nameLower.contains('abacus') || iconLower.contains('abacus')) {
      return 'assets/images/abacus.png';
    } else if (nameLower.contains('vedic') || iconLower.contains('vedic')) {
      return 'assets/images/22.png';
    } else if (nameLower.contains('chess') || iconLower.contains('chess')) {
      return 'assets/images/30.png';
    } else if (nameLower.contains('rubik') || iconLower.contains('rubik')) {
      return 'assets/images/32.png';
    }
    return 'assets/images/37.png';
  }

  Color _getBgColorForIndex(int index) {
    final colors = [
      const Color(0xFFE8F4FF),
      const Color(0xFFEAFFEA),
      const Color(0xFFFFFBE6),
      const Color(0xFFF5EEFF),
      const Color(0xFFFFECEC),
    ];
    return colors[index % colors.length];
  }

  // ─────────────────────────────────────────────────────────────
  // 3. CATEGORIES (Display courses from Database with Database Icons)
  // ─────────────────────────────────────────────────────────────
  Widget _buildCategories() {
    if (_courses.isNotEmpty) {
      return SizedBox(
        height: 128,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: _courses.length,
          itemBuilder: (context, index) => _buildDatabaseCourseCard(_courses[index], index),
        ),
      );
    }

    final categories = [
      _CategoryData(
        'Abacus',
        'assets/images/abacus.png',
        const Color(0xFFE8F4FF),
      ),
      _CategoryData(
        'Vedic\nMaths',
        'assets/images/22.png',
        const Color(0xFFEAFFEA),
      ),
      _CategoryData(
        'Chess',
        'assets/images/30.png',
        const Color(0xFFFFFBE6),
      ),
      _CategoryData(
        'Rubik\'s\nCube',
        'assets/images/32.png',
        const Color(0xFFF5EEFF),
      ),
    ];

    return SizedBox(
      height: 128,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: categories.length,
        itemBuilder: (context, index) =>
            _buildCategoryCard(categories[index]),
      ),
    );
  }

  Widget _buildDatabaseCourseCard(CourseModel course, int index) {
    final fallbackAsset = _getFallbackAssetForCourse(course);
    final bgColor = _getBgColorForIndex(index);

    return Container(
      width: 90,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const CoursesScreen()),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Square colored icon background rendering DB icon or fallback
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: CourseIconWidget(
                    course: course,
                    fallbackAsset: fallbackAsset,
                    size: 40,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  course.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(_CategoryData cat) {
    return Container(
      width: 90,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const CoursesScreen()),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Square colored icon background
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: cat.bgColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Image.asset(
                    cat.assetPath,
                    width: 40,
                    height: 40,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  cat.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // SECTION TITLE
  // ─────────────────────────────────────────────────────────────
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w900,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 4. ANNOUNCEMENTS
  // ─────────────────────────────────────────────────────────────
  Widget _buildAnnouncements() {
    if (_announcements.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 18.0),
        child: Text('No announcements at the moment.',
            style: TextStyle(fontSize: 13, color: Colors.grey)),
      );
    }
    return SizedBox(
      height: 125,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _announcements.length,
        itemBuilder: (context, index) =>
            _buildAnnouncementCard(_announcements[index]),
      ),
    );
  }

  Widget _buildAnnouncementCard(AnnouncementModel item) {
    final parts = item.dateStr.split(' ');
    final day = parts.isNotEmpty ? parts[0] : '30';
    final month =
        parts.length > 1 ? parts[1].toUpperCase().substring(0, 3) : 'JUN';

    return Container(
      width: 250,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: item.isAppUpdate ? Border.all(color: Colors.blue.shade300, width: 1.5) : null,
        boxShadow: [
          BoxShadow(
            color: item.isAppUpdate ? Colors.blue.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Calendar or Update style date box
            Container(
              width: 52,
              height: 68,
              decoration: BoxDecoration(
                color: item.isAppUpdate ? const Color(0xFFEBF5FF) : const Color(0xFFFFECEC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: item.isAppUpdate ? const Color(0xFFB9E0FF) : const Color(0xFFFFCCCC)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    height: 18,
                    decoration: BoxDecoration(
                      color: item.isAppUpdate ? const Color(0xFF007AFF) : const Color(0xFFE53935),
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(9)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      item.isAppUpdate ? 'UPDATE' : month,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: item.isAppUpdate
                          ? const Icon(Icons.rocket_launch_rounded, color: Color(0xFF007AFF), size: 24)
                          : Text(
                              day,
                              style: const TextStyle(
                                color: Color(0xFFE53935),
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.content,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.isAppUpdate && item.versionName != null && item.versionName!.isNotEmpty
                        ? 'Version ${item.versionName} • ${item.dateStr}'
                        : item.dateStr,
                    style: TextStyle(
                      fontSize: 10,
                      color: item.isAppUpdate ? const Color(0xFF007AFF) : Colors.grey.shade400,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 5. GALLERY
  // ─────────────────────────────────────────────────────────────
  Widget _buildGallery() {
    if (_galleryItems.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 18.0),
        child: Text('No photos yet.',
            style: TextStyle(fontSize: 13, color: Colors.grey)),
      );
    }
    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _galleryItems.length,
        itemBuilder: (context, index) =>
            _buildGalleryTile(_galleryItems[index]),
      ),
    );
  }

  Widget _buildGalleryTile(GalleryItemModel photo) {
    return Container(
      width: 130,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          photo.imageUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              color: Colors.grey.shade100,
              child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2)),
            );
          },
          errorBuilder: (context, error, stackTrace) => Container(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // NOTIFICATIONS DIALOG
  // ─────────────────────────────────────────────────────────────
  void _showNotificationsDialog(
      BuildContext context, RealtimeSyncProvider syncProvider) {
    syncProvider.clearUnread();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return Consumer<RealtimeSyncProvider>(
          builder: (context, provider, child) {
            return AlertDialog(
              title: const Text('Notifications'),
              content: SizedBox(
                width: double.maxFinite,
                child: provider.notifications.isEmpty &&
                        provider.uploadProgress == null &&
                        provider.downloadProgress == null
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24.0),
                        child: Text('No new notifications.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey)),
                      )
                    : ListView(
                        shrinkWrap: true,
                        children: [
                          if (provider.uploadProgress != null ||
                              provider.downloadProgress != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: Colors.blue.shade200),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.sync,
                                          color: Colors.blue, size: 18),
                                      const SizedBox(width: 8),
                                      Text(
                                        provider.statusText ?? 'Syncing...',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue,
                                            fontSize: 12),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  LinearProgressIndicator(
                                    value: provider.uploadProgress ??
                                        provider.downloadProgress,
                                    backgroundColor: Colors.blue.shade100,
                                    color: Colors.blue,
                                  ),
                                  const SizedBox(height: 4),
                                  Align(
                                    alignment: Alignment.bottomRight,
                                    child: Text(
                                      '${(((provider.uploadProgress ?? provider.downloadProgress ?? 0) * 100).toInt())}%',
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.blue.shade800,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          ...provider.notifications.map((n) {
                            final isAppUpdate = n['type'] == 'app_update';
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: isAppUpdate
                                    ? Colors.blue.shade50
                                    : (n['type'] == 'announcement' ? Colors.red.shade50 : Colors.purple.shade50),
                                child: Icon(
                                  isAppUpdate
                                      ? Icons.system_update_rounded
                                      : (n['type'] == 'announcement' ? Icons.campaign : Icons.image),
                                  color: isAppUpdate
                                      ? const Color(0xFF007AFF)
                                      : (n['type'] == 'announcement' ? Colors.red : Colors.purple),
                                ),
                              ),
                              title: Text(n['title'],
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(n['body'],
                                      style: const TextStyle(fontSize: 12)),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatTime(n['timestamp']),
                                    style: const TextStyle(
                                        fontSize: 10, color: Colors.grey),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
              ),
              actions: [
                if (provider.notifications.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      provider.clearAllNotifications();
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Clear All',
                        style: TextStyle(color: Colors.red)),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

// ─────────────────────────────────────────────────────────────
// Category Data structure
// ─────────────────────────────────────────────────────────────
class _CategoryData {
  final String label;
  final String assetPath;
  final Color bgColor;
  const _CategoryData(this.label, this.assetPath, this.bgColor);
}
