import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../models/announcement.dart';
import '../../providers/realtime_sync_provider.dart';

class AdminManageAnnouncements extends StatefulWidget {
  const AdminManageAnnouncements({super.key});

  @override
  State<AdminManageAnnouncements> createState() => _AdminManageAnnouncementsState();
}

class _AdminManageAnnouncementsState extends State<AdminManageAnnouncements> {
  final ApiService _apiService = ApiService();
  List<AnnouncementModel> _announcements = [];
  bool _isLoading = true;
  int _localAnnouncementsVersion = 0;
  RealtimeSyncProvider? _syncProvider;

  @override
  void initState() {
    super.initState();
    _fetchAnnouncements();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncProvider = Provider.of<RealtimeSyncProvider>(context, listen: false);
      _localAnnouncementsVersion = _syncProvider!.announcementsVersion;
      _syncProvider!.addListener(_handleSyncUpdate);
    });
  }

  @override
  void dispose() {
    _syncProvider?.removeListener(_handleSyncUpdate);
    super.dispose();
  }

  void _handleSyncUpdate() {
    if (_syncProvider != null && _syncProvider!.announcementsVersion > _localAnnouncementsVersion) {
      _localAnnouncementsVersion = _syncProvider!.announcementsVersion;
      _fetchAnnouncements();
    }
  }

  Future<void> _fetchAnnouncements() async {
    setState(() => _isLoading = true);
    try {
      final list = await _apiService.getAnnouncements();
      if (mounted) {
        setState(() {
          _announcements = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAnnouncementDialog({AnnouncementModel? ann}) {
    final titleController = TextEditingController(text: ann?.title ?? '');
    final contentController = TextEditingController(text: ann?.content ?? '');
    final dateController = TextEditingController(text: ann?.dateStr ?? '');

    // Default to current date if empty
    if (dateController.text.isEmpty) {
      final now = DateTime.now();
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      dateController.text = '${now.day} ${months[now.month - 1]} ${now.year}';
    }

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(ann == null ? 'Add Announcement' : 'Edit Announcement'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      hintText: 'e.g. Upcoming Abacus Competition',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: contentController,
                    decoration: const InputDecoration(
                      labelText: 'Content',
                      hintText: 'Enter announcement details...',
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dateController,
                    decoration: const InputDecoration(labelText: 'Display Date (e.g. 30 May 2026)'),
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
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  if (titleController.text.trim().isEmpty || contentController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(content: Text('Please fill in both title and content.')),
                    );
                    return;
                  }

                  Navigator.pop(dialogContext);
                  setState(() => _isLoading = true);
                  final syncProvider = Provider.of<RealtimeSyncProvider>(context, listen: false);
                  syncProvider.startUpload("Saving announcement...");
                  syncProvider.updateUploadProgress(0.3);

                  bool success;
                  try {
                    if (ann == null) {
                      success = await _apiService.createAnnouncement(
                        titleController.text.trim(),
                        contentController.text.trim(),
                        dateController.text.trim(),
                      );
                    } else {
                      success = await _apiService.updateAnnouncement(
                        ann.id,
                        titleController.text.trim(),
                        contentController.text.trim(),
                        dateController.text.trim(),
                      );
                    }
                    syncProvider.updateUploadProgress(0.8);
                  } catch (_) {
                    success = false;
                  }

                  syncProvider.endUpload();

                  if (!mounted) return;
                  _fetchAnnouncements();

                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Announcement & Push Notification Sent!' : 'Failed to save'),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                },
                child: const Text('Save & Notify'),
              )
            ],
          );
        },
      ),
    );
  }

  void _deleteAnnouncement(int id) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Announcement?'),
        content: const Text('Are you sure you want to delete this announcement?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _isLoading = true);
              
              final syncProvider = Provider.of<RealtimeSyncProvider>(context, listen: false);
              syncProvider.startUpload("Deleting announcement...");
              syncProvider.updateUploadProgress(0.4);

              final success = await _apiService.deleteAnnouncement(id);
              syncProvider.updateUploadProgress(0.9);
              syncProvider.endUpload();

              if (!mounted) return;
              _fetchAnnouncements(); // Refresh

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(success ? 'Deleted' : 'Failed to delete'),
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
    final syncProvider = Provider.of<RealtimeSyncProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF007AFF),
        title: const Text('Manage Announcements', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _fetchAnnouncements,
            child: _announcements.isEmpty
                ? const Center(child: Text('No announcements added yet.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _announcements.length,
                    itemBuilder: (context, index) {
                      final ann = _announcements[index];
                      return Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: ann.isAppUpdate ? Colors.blue.shade50 : Colors.red.shade50,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              ann.isAppUpdate ? Icons.system_update_rounded : Icons.campaign_outlined,
                              color: ann.isAppUpdate ? const Color(0xFF007AFF) : Colors.red,
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  ann.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                              ),
                              if (ann.isAppUpdate)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF007AFF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    ann.versionName != null && ann.versionName!.isNotEmpty
                                        ? ann.versionName!
                                        : 'APK Update',
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(ann.dateStr, style: const TextStyle(fontSize: 11, color: Colors.blue)),
                              const SizedBox(height: 4),
                              Text(ann.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, color: Colors.green),
                                onPressed: () => _showAnnouncementDialog(ann: ann),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => _deleteAnnouncement(ann.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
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

          // Floating progress indicator in bottom right corner
          Positioned(
            bottom: 20,
            right: 20,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: (syncProvider.uploadProgress != null || syncProvider.downloadProgress != null)
                  ? Card(
                      elevation: 8,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                value: syncProvider.uploadProgress ?? syncProvider.downloadProgress,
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
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${(((syncProvider.uploadProgress ?? syncProvider.downloadProgress ?? 0) * 100).toInt())}% completed',
                                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF007AFF),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _showAnnouncementDialog(),
      ),
    );
  }
}
