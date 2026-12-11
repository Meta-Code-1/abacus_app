import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final ApiService _apiService = ApiService();
  String _selectedTab = 'Today';
  List<Map<String, dynamic>> _rankings = [];
  bool _isLoading = true;
  int _currentUserRank = 0;
  int _currentUserScore = 0;

  @override
  void initState() {
    super.initState();
    _fetchLeaderboard();
  }

  Future<void> _fetchLeaderboard() async {
    setState(() => _isLoading = true);
    try {
      String timeframe = 'all';
      if (_selectedTab == 'Today') {
        timeframe = 'today';
      } else if (_selectedTab == 'Month') {
        timeframe = 'month';
      }

      final rankingsList = await _apiService.getLeaderboard(timeframe);
      if (!mounted) return;
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final currentUserId = auth.currentUser?.id;

      final List<Map<String, dynamic>> processedRankings = [];
      int tempRank = 1;
      int userRank = 0;
      int userScore = 0;

      for (int i = 0; i < rankingsList.length; i++) {
        final item = rankingsList[i];
        final score = int.tryParse(item['total_score'].toString()) ?? 0;
        final name = item['full_name'] ?? 'Student';
        final id = item['id'];

        processedRankings.add({
          'rank': tempRank.toString().padLeft(2, '0'),
          'name': name,
          'score': '${score}pt',
          'id': id,
          'avatarColor': _getColorForIndex(i),
        });

        if (id == currentUserId) {
          userRank = tempRank;
          userScore = score;
        }

        tempRank++;
      }

      setState(() {
        _rankings = processedRankings;
        _currentUserRank = userRank;
        _currentUserScore = userScore;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Color _getColorForIndex(int index) {
    final colors = [
      Colors.orange,
      Colors.pink,
      Colors.teal,
      Colors.amber,
      Colors.indigo,
      Colors.green,
      Colors.blue,
      Colors.purple,
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final currentUserName = auth.currentUser?.fullName ?? 'Arjun';

    // Prepare display rankings list with placeholders if less than 3
    final displayRankings = List<Map<String, dynamic>>.from(_rankings);
    while (displayRankings.length < 3) {
      displayRankings.add({
        'rank': (displayRankings.length + 1).toString().padLeft(2, '0'),
        'name': '-',
        'score': '0pt',
        'id': -1,
        'avatarColor': Colors.grey.shade400,
      });
    }

    final firstPlace = displayRankings[0];
    final secondPlace = displayRankings[1];
    final thirdPlace = displayRankings[2];

    // Rest of rankings (04 onwards, excluding placeholders)
    final otherRankings = displayRankings.length > 3
        ? displayRankings.sublist(3).where((item) => item['id'] != -1).toList()
        : <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: const Color(0xFF007AFF),
      body: Stack(
        children: [
          // Background Bubbles
          Positioned(
            left: -40,
            top: 100,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: -20,
            top: 200,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),

          // Core Column Layout
          Column(
            children: [
              // 1. Header Section (Back Button + Avatar + Tabs Toggle)
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    children: [
                      // Navigation Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const CircleAvatar(
                            backgroundColor: Colors.white,
                            radius: 18,
                            child: Icon(Icons.person, color: Color(0xFF007AFF), size: 22),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Tabs toggle (Today, Month, All Times)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            _buildTabItem('Today'),
                            _buildTabItem('Month'),
                            _buildTabItem('All Times'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 25),

              _isLoading
                  ? const Expanded(
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    )
                  : Expanded(
                      child: Column(
                        children: [
                          // 2. Podiums Display (Center 1st place, Left 2nd, Right 3rd)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24.0),
                            child: SizedBox(
                              height: 185,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  // 2nd Place Column
                                  _buildPodiumColumn(
                                    rank: '2',
                                    name: secondPlace['name'],
                                    podiumHeight: 70,
                                    avatarColor: secondPlace['avatarColor'],
                                  ),
                                  const SizedBox(width: 8),

                                  // 1st Place Column
                                  _buildPodiumColumn(
                                    rank: '1',
                                    name: firstPlace['name'],
                                    podiumHeight: 95,
                                    avatarColor: firstPlace['avatarColor'],
                                    isFirst: true,
                                  ),
                                  const SizedBox(width: 8),

                                  // 3rd Place Column
                                  _buildPodiumColumn(
                                    rank: '3',
                                    name: thirdPlace['name'],
                                    podiumHeight: 58,
                                    avatarColor: thirdPlace['avatarColor'],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // 3. Rankings White Sheet Container
                          Expanded(
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(30),
                                  topRight: Radius.circular(30),
                                ),
                              ),
                              child: Stack(
                                children: [
                                  // Scrollable Ranking List (excluding rank 18)
                                  otherRankings.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'No other rankings yet.',
                                            style: TextStyle(color: Colors.grey, fontSize: 13),
                                          ),
                                        )
                                      : ListView.separated(
                                          padding: const EdgeInsets.only(top: 20, left: 20, right: 20, bottom: 90),
                                          itemCount: otherRankings.length,
                                          separatorBuilder: (context, index) => Container(
                                            height: 1,
                                            color: Colors.grey.shade100,
                                          ),
                                          itemBuilder: (context, index) {
                                            final item = otherRankings[index];
                                            return _buildRankingListTile(
                                              rank: item['rank'],
                                              name: item['name'],
                                              score: item['score'],
                                              avatarColor: item['avatarColor'],
                                            );
                                          },
                                        ),

                                  // Sticky Bottom rank card showing current user
                                  Positioned(
                                    bottom: 0,
                                    left: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(18),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(24),
                                          topRight: Radius.circular(24),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.08),
                                            blurRadius: 12,
                                            offset: const Offset(0, -3),
                                          ),
                                        ],
                                      ),
                                      child: SafeArea(
                                        top: false,
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  _currentUserRank > 0 ? _currentUserRank.toString() : '-',
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w900,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                                const SizedBox(width: 14),
                                                const CircleAvatar(
                                                  backgroundColor: Color(0xFF007AFF),
                                                  radius: 18,
                                                  child: Icon(Icons.person, color: Colors.white, size: 20),
                                                ),
                                                const SizedBox(width: 12),
                                                Text(
                                                  currentUserName,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w900,
                                                    color: Color(0xFF0F172A),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFECE6FD), // purple badge
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                '${_currentUserScore}pt',
                                                style: const TextStyle(
                                                  color: Color(0xFF5856D6),
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w900,
                                                ),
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
                        ],
                      ),
                    ),
            ],
          ),
        ],
      ),
    );
  }

  // Toggle Tab Item Builder
  Widget _buildTabItem(String title) {
    final isActive = _selectedTab == title;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_selectedTab != title) {
            setState(() {
              _selectedTab = title;
            });
            _fetchLeaderboard();
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: isActive ? const Color(0xFF007AFF) : Colors.white.withValues(alpha: 0.8),
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  // Stylized Podium Column Builder
  Widget _buildPodiumColumn({
    required String rank,
    required String name,
    required double podiumHeight,
    required Color avatarColor,
    bool isFirst = false,
  }) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Avatar photo bubble
          CircleAvatar(
            backgroundColor: isFirst ? const Color(0xFFFFCC00) : Colors.white,
            radius: isFirst ? 28 : 22,
            child: CircleAvatar(
              backgroundColor: avatarColor,
              radius: isFirst ? 25 : 20,
              child: const Icon(Icons.person, color: Colors.white, size: 24),
            ),
          ),
          const SizedBox(height: 6),

          // Name label
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),

          // Podium column rectangular container
          Container(
            height: podiumHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              rank,
              style: TextStyle(
                color: Colors.white,
                fontSize: isFirst ? 42 : 36,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Scrollable Rankings Item Builder
  Widget _buildRankingListTile({
    required String rank,
    required String name,
    required String score,
    required Color avatarColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                rank,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 14),
              CircleAvatar(
                backgroundColor: avatarColor,
                radius: 18,
                child: const Icon(Icons.person, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFECE6FD), // purple badge background
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              score,
              style: const TextStyle(
                color: Color(0xFF5856D6),
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
