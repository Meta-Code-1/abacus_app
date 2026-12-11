import 'package:material_ui/material_ui.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../models/gallery_item.dart';
import '../../providers/realtime_sync_provider.dart';

class AdminManageGallery extends StatefulWidget {
  const AdminManageGallery({super.key});

  @override
  State<AdminManageGallery> createState() => _AdminManageGalleryState();
}

class _AdminManageGalleryState extends State<AdminManageGallery> {
  final ApiService _apiService = ApiService();
  List<GalleryItemModel> _items = [];
  bool _isLoading = true;
  int _localGalleryVersion = 0;
  RealtimeSyncProvider? _syncProvider;

  @override
  void initState() {
    super.initState();
    _fetchGallery();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncProvider = Provider.of<RealtimeSyncProvider>(context, listen: false);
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
    if (_syncProvider != null && _syncProvider!.galleryVersion > _localGalleryVersion) {
      _localGalleryVersion = _syncProvider!.galleryVersion;
      _fetchGallery();
    }
  }

  Future<void> _fetchGallery() async {
    setState(() => _isLoading = true);
    try {
      final list = await _apiService.getGallery();
      if (!mounted) return;
      setState(() {
        _items = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _showAddDialog() {
    final urlController = TextEditingController();
    final captionController = TextEditingController();
    XFile? pickedFile;
    String? pickedFileName;
    List<int>? fileBytes;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return AlertDialog(
            title: const Text('Add Gallery Photo'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (pickedFile == null) ...[
                    TextField(
                      controller: urlController,
                      decoration: const InputDecoration(
                        labelText: 'Image Web URL',
                        hintText: 'https://images.unsplash.com/...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('OR', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 12),
                  ],
                  if (pickedFile != null) ...[
                    Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: fileBytes != null
                            ? Image.memory(
                                Uint8List.fromList(fileBytes!),
                                fit: BoxFit.cover,
                              )
                            : const Icon(Icons.image, size: 50, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            pickedFileName ?? 'Selected Image',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () {
                            setDialogState(() {
                              pickedFile = null;
                              pickedFileName = null;
                              fileBytes = null;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    ElevatedButton.icon(
                      onPressed: () async {
                        final picker = ImagePicker();
                        final file = await picker.pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 800,
                          maxHeight: 800,
                          imageQuality: 70,
                        );
                        if (file != null) {
                          final bytes = await file.readAsBytes();
                          setDialogState(() {
                            pickedFile = file;
                            pickedFileName = file.name;
                            fileBytes = bytes;
                          });
                        }
                      },
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Choose Device Image'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF007AFF),
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: captionController,
                    decoration: const InputDecoration(labelText: 'Photo Caption'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  if (captionController.text.trim().isEmpty) return;
                  if (pickedFile == null && urlController.text.trim().isEmpty) return;

                  Navigator.pop(dialogContext); // Close dialog

                  // Insert an optimistic placeholder at the top of the grid
                  final tempItem = GalleryItemModel(
                    id: -999,
                    imageUrl: '',
                    caption: '${captionController.text.trim()} (Uploading...)',
                  );
                  if (mounted) {
                    setState(() {
                      _items.insert(0, tempItem);
                    });
                  }

                  // Perform API upload in the background
                  bool success;
                  final syncProvider = Provider.of<RealtimeSyncProvider>(context, listen: false);
                  try {
                    if (pickedFile != null && fileBytes != null) {
                      final base64Image = base64Encode(fileBytes!);
                      final mimeType = pickedFile!.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
                      
                      syncProvider.startUpload("Uploading gallery photo...");
                      success = await _apiService.createGalleryItem(
                        '',
                        captionController.text.trim(),
                        imageBase64: base64Image,
                        mimeType: mimeType,
                        onProgress: (progress) {
                          syncProvider.updateUploadProgress(progress);
                        },
                      );
                      syncProvider.endUpload();
                    } else {
                      success = await _apiService.createGalleryItem(
                        urlController.text.trim(),
                        captionController.text.trim(),
                      );
                    }
                  } catch (_) {
                    syncProvider.endUpload();
                    success = false;
                  }

                  // Remove the placeholder
                  if (mounted) {
                    setState(() {
                      _items.removeWhere((item) => item.id == -999);
                    });
                  }

                  // Refresh gallery
                  _fetchGallery();

                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Photo added to gallery' : 'Failed to add'),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                },
                child: const Text('Add'),
              )
            ],
          );
        },
      ),
    );
  }

  void _deleteItem(int id) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Photo?'),
        content: const Text('Are you sure you want to remove this photo from the gallery?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Close confirmation dialog
              
              // Optimistic UI Update: Remove item from local list instantly
              final deletedItemIndex = _items.indexWhere((item) => item.id == id);
              if (deletedItemIndex == -1) return;
              final deletedItem = _items[deletedItemIndex];
              
              if (mounted) {
                setState(() {
                  _items.removeAt(deletedItemIndex);
                });
              }

              // Perform API delete request in background without showing loader dialog
              final success = await _apiService.deleteGalleryItem(id);
              
              if (!success) {
                // Revert on failure
                if (mounted) {
                  setState(() {
                    _items.insert(deletedItemIndex, deletedItem);
                  });
                }
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Failed to remove photo'),
                    backgroundColor: Colors.red,
                  ),
                );
              } else {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Photo removed'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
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
        title: const Text('Manage Gallery Slider', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _fetchGallery,
                  child: _items.isEmpty
                      ? const Center(child: Text('No gallery images uploaded yet.'))
                      : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            final isTemp = item.id == -999;
                            return Card(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              clipBehavior: Clip.antiAlias,
                              elevation: 0,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: item.imageUrl.startsWith('data:image/')
                                        ? Image.memory(
                                            base64Decode(item.imageUrl.split(',').last),
                                            fit: BoxFit.cover,
                                            errorBuilder: (ctx, err, stack) => Container(
                                              color: Colors.grey.shade200,
                                              child: const Icon(Icons.broken_image, color: Colors.grey),
                                            ),
                                          )
                                        : (item.imageUrl.isNotEmpty
                                            ? Image.network(
                                                item.imageUrl,
                                                fit: BoxFit.cover,
                                                errorBuilder: (ctx, err, stack) => Container(
                                                  color: Colors.grey.shade200,
                                                  child: const Icon(Icons.broken_image, color: Colors.grey),
                                                ),
                                              )
                                            : Container(
                                                color: Colors.grey.shade200,
                                                child: const Icon(Icons.image, color: Colors.grey),
                                              )),
                                  ),
                                  if (isTemp)
                                    Positioned.fill(
                                      child: Container(
                                        color: Colors.black.withValues(alpha: 0.4),
                                        child: const Center(
                                          child: CircularProgressIndicator(color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    bottom: 0,
                                    left: 0,
                                    right: 0,
                                    child: Container(
                                      color: Colors.black.withValues(alpha: 0.6),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                      child: Text(
                                        item.caption,
                                        style: const TextStyle(color: Colors.white, fontSize: 11),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  if (!isTemp)
                                    Positioned(
                                      top: 6,
                                      right: 6,
                                      child: CircleAvatar(
                                        radius: 16,
                                        backgroundColor: Colors.white.withValues(alpha: 0.8),
                                        child: IconButton(
                                          icon: const Icon(Icons.delete, color: Colors.red, size: 16),
                                          onPressed: () => _deleteItem(item.id),
                                        ),
                                      ),
                                    )
                                ],
                              ),
                            );
                          },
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
                                  syncProvider.statusText ?? 'Uploading image...',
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
        child: const Icon(Icons.add_a_photo, color: Colors.white),
        onPressed: () => _showAddDialog(),
      ),
    );
  }
}
